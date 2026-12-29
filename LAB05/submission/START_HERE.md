# Lab 05 review package
Read documentation/Results_Analysis.md and documentation/Requirements_Checklist.md first. The main figure is results/task4/T4_03_Combined_Average_Episode_Reward.png. Results are from one fixed training case. The 86.81% SAC figure is the fraction of complete exploratory training episodes, not a validation score.

## Report materials
- results/task1 contains the comparison table, parameter records and specifications.
- results/task2 contains four labeled network diagrams.
- results/task3 contains the exploratory trials, robot poses and traces.
- results/task4 contains the 10 main training figures and 10 live monitor exports.
- results/screenshots/Console1–3 are genuine Command Window captures of saved measurements. The other PNGs are MATLAB figure frames.
- results/supplementary contains greedy trials, path comparisons, robot poses and four MP4s. The untrained films use the original first case. The trained films use the half-distance case. Use the separate Paths and Error figures for a same-case before/after comparison.

The review copy includes 233 evidence files, including initial and endpoint agents. The full project root retains all ten measured checkpoint boundaries per algorithm and the disposable smoke files. The full index lists 254 items. Review_Index.csv lists only the included evidence. The academic report itself has not been generated.

## Source
Source is a clean, standalone reproduction tree for a new experiment. Running runLab05("new") there will train both agents. To redraw without training in a separate copy, copy the included results and cases folders into a copy of Source, then run runLab05("figures") from that copy. For checkpoint-by-checkpoint verification, use the complete LAB05 root and runLab05("verify").
