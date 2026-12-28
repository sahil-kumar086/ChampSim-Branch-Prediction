#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# 5 Branch Predictors x 9 Benchmarks
# 1 Simulated Core per ChampSim Process
# 4 Independent Simulations Running Simultaneously
# ============================================================

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

TRACE_DIR="${TRACE_DIR:-$ROOT_DIR/dpc3_traces}"

WARMUP_MILLIONS=1
SIM_MILLIONS=10

NUM_SIMULATED_CORES=1
MAX_PARALLEL=4
REPLACEMENT="lru"

# Physical CPU cores used for parallel simulations
HOST_CPUS="${HOST_CPUS:-0,1,2,3}"

PREDICTORS=(bimodal gshare perceptron tage tage_alp)

RESULT_ROOT="$ROOT_DIR/project_coa/results"
LOG_ROOT="$ROOT_DIR/project_coa/logs"

mkdir -p "$RESULT_ROOT" "$LOG_ROOT"

# ============================================================
# CHECK REQUIREMENTS
# ============================================================

if [[ ! -x "$ROOT_DIR/build_champsim.sh" ]]; then
    echo "ERROR: build_champsim.sh not found."
    exit 1
fi

if [[ ! -d "$TRACE_DIR" ]]; then
    echo "ERROR: Trace directory not found: $TRACE_DIR"
    exit 1
fi

if ! command -v taskset >/dev/null 2>&1; then
    echo "ERROR: taskset is not installed."
    exit 1
fi

IFS=',' read -r -a CPU_LIST <<< "$HOST_CPUS"

if [[ "${#CPU_LIST[@]}" -lt 4 ]]; then
    echo "ERROR: At least four physical CPU IDs are required."
    exit 1
fi

CPU_LIST=("${CPU_LIST[@]:0:4}")

for cpu in "${CPU_LIST[@]}"; do
    if ! taskset -c "$cpu" true 2>/dev/null; then
        echo "ERROR: Physical CPU $cpu is unavailable."
        echo "Check available CPUs using: taskset -pc \$\$"
        exit 1
    fi
done

for predictor in "${PREDICTORS[@]}"; do
    if [[ ! -f "$ROOT_DIR/branch/${predictor}.bpred" ]]; then
        echo "ERROR: Missing branch/${predictor}.bpred"
        exit 1
    fi
done

# ============================================================
# FIND NINE BENCHMARK TRACES
# ============================================================

mapfile -d '' TRACES < <(
    find "$TRACE_DIR" -type f \
        -name '*.champsimtrace.xz' -print0 | sort -z
)

if [[ "${#TRACES[@]}" -ne 9 ]]; then
    echo "ERROR: Expected exactly 9 benchmark traces."
    echo "Found ${#TRACES[@]} traces in $TRACE_DIR"
    printf '%s\n' "${TRACES[@]}"
    exit 1
fi

# ============================================================
# DISPLAY EXPERIMENT CONFIGURATION
# ============================================================

echo "============================================================"
echo "BRANCH PREDICTOR EXPERIMENT"
echo "============================================================"

echo "Predictors: ${PREDICTORS[*]}"
echo "Benchmarks: 9"
echo "Simulated cores per process: 1"
echo "Parallel simulations: $MAX_PARALLEL"
echo "Physical CPU cores: ${CPU_LIST[*]}"
echo "Warmup: ${WARMUP_MILLIONS}M"
echo "Simulation: ${SIM_MILLIONS}M"
echo "Trace directory: $TRACE_DIR"
echo "Results directory: $RESULT_ROOT"

echo "============================================================"

read -r -p "Start all 45 experiments? [y/N] " answer

if [[ ! "$answer" =~ ^[Yy]$ ]]; then
    echo "Experiment cancelled."
    exit 0
fi

# ============================================================
# BUILD ALL FIVE PREDICTORS FOR ONE SIMULATED CORE
# ============================================================

for predictor in "${PREDICTORS[@]}"; do

    echo
    echo "Building $predictor for 1 simulated core..."

    if ! ./build_champsim.sh \
        "$predictor" no no no no "$REPLACEMENT" "$NUM_SIMULATED_CORES" \
        2>&1 | tee "$LOG_ROOT/build_${predictor}_1core.log"; then

        echo "ERROR: Build failed for $predictor."
        exit 1
    fi

    binary="${predictor}-no-no-no-no-${REPLACEMENT}-1core"

    if [[ ! -x "$ROOT_DIR/bin/$binary" ]]; then
        echo "ERROR: Binary not found: bin/$binary"
        exit 1
    fi

done

# ============================================================
# PREPARE ALL 45 SIMULATIONS
# ============================================================

declare -a JOB_PREDICTORS=()
declare -a JOB_TRACES=()
declare -a JOB_OUTPUTS=()

for predictor in "${PREDICTORS[@]}"; do

    mkdir -p "$RESULT_ROOT/$predictor"

    for trace in "${TRACES[@]}"; do

        trace_file="$(basename "$trace")"
        benchmark="${trace_file%.champsimtrace.xz}"

        JOB_PREDICTORS+=("$predictor")
        JOB_TRACES+=("$trace")

        JOB_OUTPUTS+=(
            "$RESULT_ROOT/$predictor/${benchmark}_1core.txt"
        )

    done
done

# ============================================================
# RUN FOUR INDEPENDENT SIMULATIONS SIMULTANEOUSLY
# ============================================================

TOTAL_JOBS="${#JOB_PREDICTORS[@]}"
JOB_INDEX=0
FAILED=0

while (( JOB_INDEX < TOTAL_JOBS )); do

    declare -a PIDS=()
    declare -a BATCH_LABELS=()

    BATCH_SIZE=0

    while (( BATCH_SIZE < MAX_PARALLEL && JOB_INDEX < TOTAL_JOBS )); do

        predictor="${JOB_PREDICTORS[$JOB_INDEX]}"
        trace="${JOB_TRACES[$JOB_INDEX]}"
        output="${JOB_OUTPUTS[$JOB_INDEX]}"

        binary="${predictor}-no-no-no-no-${REPLACEMENT}-1core"

        host_cpu="${CPU_LIST[$BATCH_SIZE]}"

        benchmark="$(basename "$trace")"
        benchmark="${benchmark%.champsimtrace.xz}"

        echo
        echo "================================================"
        echo "STARTING SIMULATION"
        echo "Predictor: $predictor"
        echo "Benchmark: $benchmark"
        echo "Physical CPU: $host_cpu"
        echo "Simulated cores: 1"
        echo "================================================"

        taskset -c "$host_cpu" "$ROOT_DIR/bin/$binary" \
            -warmup_instructions "$((WARMUP_MILLIONS * 1000000))" \
            -simulation_instructions "$((SIM_MILLIONS * 1000000))" \
            -traces "$trace" \
            > "$output" 2>&1 &

        PIDS+=("$!")
        BATCH_LABELS+=("$predictor | $benchmark")

        ((BATCH_SIZE += 1))
        ((JOB_INDEX += 1))

    done

    # Wait for all four simulations to finish

    for i in "${!PIDS[@]}"; do

        if wait "${PIDS[$i]}"; then
            echo "COMPLETED: ${BATCH_LABELS[$i]}"
        else
            echo "FAILED: ${BATCH_LABELS[$i]}"
            FAILED=1
        fi

    done

done

# ============================================================
# FINAL SUMMARY
# ============================================================

echo
echo "============================================================"

if (( FAILED == 0 )); then
    echo "ALL 45 EXPERIMENTS COMPLETED SUCCESSFULLY."
else
    echo "SOME EXPERIMENTS FAILED."
    echo "Check the corresponding result files."
fi

echo
echo "Results saved in:"
echo "$RESULT_ROOT"

echo
echo "Folder structure:"
echo "  results/bimodal/"
echo "  results/gshare/"
echo "  results/perceptron/"
echo "  results/tage/"
echo "  results/tage_alp/"

echo
echo "Build logs saved in:"
echo "$LOG_ROOT"

echo "============================================================"

exit "$FAILED"
