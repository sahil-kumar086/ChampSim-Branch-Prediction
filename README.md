
# ChampSim Branch Predictor Evaluation

## Overview

This project implements and evaluates different branch prediction techniques using the ChampSim simulator as part of a Computer Architecture project.

The primary objective is to compare the performance of five branch predictors and investigate whether integrating Adaptive Loop Prediction with TAGE can improve branch prediction performance.

The project uses a legacy, trace-driven ChampSim environment and evaluates nine DPC3 benchmark traces.

## Branch Predictors Evaluated

The following five branch predictors were implemented and evaluated:

1. **Bimodal** - A basic branch predictor using saturating counters.
2. **Gshare** - Uses global branch history combined with branch address information.
3. **Perceptron** - A neural-network-inspired branch prediction technique.
4. **TAGE** - Tagged Geometric History Length branch predictor.
5. **TAGE-ALP** - TAGE enhanced with Adaptive Loop Prediction.

### TAGE-ALP Implementation

The TAGE-ALP predictor combines:

- A TAGE-style branch predictor
- A loop prediction table
- An adaptive selector

The objective is to improve prediction accuracy for loop-based branch behavior while maintaining competitive performance across different workloads.

TAGE-ALP is an educational implementation and not an exact reproduction of a published research implementation.

## Technologies Used

- C++
- ChampSim Simulator
- Linux
- Shell Scripting
- Computer Architecture
- Branch Prediction

## Experimental Setup

| Parameter | Configuration |
|-----------|---------------|
| Simulator | ChampSim (Legacy Version) |
| Branch Predictors | 5 |
| Benchmark Traces | 9 |
| Total Simulation Runs | 45 |
| Simulated CPUs | 1 |
| Warmup Instructions | 1,000,000 |
| Simulation Instructions | 10,000,000 |
| Prefetchers | Disabled |
| Replacement Policy | LRU |

Each predictor was evaluated independently using nine benchmark traces.

## Performance Metrics

The following metrics were used to compare predictor performance:

- **IPC (Instructions Per Cycle):** Measures processor throughput.
- **Branch Prediction Accuracy:** Percentage of correctly predicted branches.
- **MPKI:** Branch mispredictions per thousand instructions.
- **Execution Cycles:** Total simulated execution cycles.

Additional metrics included:

- Cache miss rates
- Cache miss latency
- Average reorder buffer occupancy
- DRAM row-buffer hit rate

## Experimental Results

TAGE-ALP achieved the best average performance among the five evaluated predictors.

| Metric | TAGE-ALP Result |
|--------|-----------------|
| Average IPC | 0.7984 |
| Branch Prediction Accuracy | 96.95% |
| Average MPKI | 4.4642 |

For detailed results and analysis, see the
[Technical Report](ChampSim_Technical_Report_Updated.pdf).

### Key Observations

- TAGE-ALP achieved the highest average IPC.
- TAGE-ALP achieved the highest average branch prediction accuracy.
- TAGE-ALP achieved the lowest average MPKI.
- Performance varied across individual benchmark workloads.
- The adaptive loop prediction mechanism contributed to the hybrid predictor design.

These results represent arithmetic averages across the nine evaluated benchmarks.

Detailed experimental results, comparisons, and graphs are available in the technical report included in this repository.

## Project Structure

```text
ChampSim-Branch-Prediction/
|
|-- branch/
|   |-- bimodal.bpred
|   |-- gshare.bpred
|   |-- perceptron.bpred
|   |-- tage.bpred
|   |-- tage_alp.bpred
|
|-- inc/
|-- src/
|
|-- Makefile
|-- build_champsim.sh
|-- run_champsim.sh
|-- run_predictors_4core.sh
|
|-- ChampSim_Technical_Report_Updated.pdf
|-- ChampSim_Results_Comparison.pdf
|
|-- README.md
```

The `branch/` directory contains the branch predictor implementations.

The `inc/` and `src/` directories contain the simulator header and source files.

The technical report contains detailed experimental results and analysis.

## Build Instructions

This project uses a legacy version of ChampSim.

A Linux environment with a compatible C++ compiler and build tools is required.

To build an individual branch predictor, run the following command from the project root:

```bash
./build_champsim.sh tage_alp no no no no lru 1
```

Similarly, other predictors can be built using:

```bash
./build_champsim.sh bimodal no no no no lru 1
./build_champsim.sh gshare no no no no lru 1
./build_champsim.sh perceptron no no no no lru 1
./build_champsim.sh tage no no no no lru 1
```

## Running a Simulation

The simulation requires the appropriate DPC3 benchmark trace files.

Example:

```bash
./run_champsim.sh tage_alp-no-no-no-no-lru-1core 1 10 605.mcf_s-1554B.champsimtrace.xz
```

This configuration uses:

- 1 million warmup instructions
- 10 million simulation instructions
- One simulated CPU

The benchmark trace files must be available in the directory expected by the run script.

## Limitations

- The TAGE and TAGE-ALP predictors are simplified educational implementations.
- The simulator uses a legacy trace-driven execution model.
- Results depend on the selected benchmarks and simulation configuration.
- The implementations should not be treated as exact reproductions of published research predictors.
- Raw benchmark traces and separate simulation logs are not included in this repository.

## Acknowledgements

This project uses the ChampSim trace-driven simulator and DPC3 benchmark traces.

Credit belongs to the original ChampSim developers and benchmark providers.

The project was developed for educational purposes to explore branch prediction techniques and processor performance evaluation.

## Author

**Sahil Kumar**

B.Tech - Computer Science and Engineering

Indian Institute of Technology Jodhpur

**Project Area:** Computer Architecture and Branch Prediction
