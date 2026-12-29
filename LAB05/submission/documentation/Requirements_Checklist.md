# Requirements and evidence map
Paths below are relative to the LAB05 root. T1 through T4 identify figures in results/task1 through results/task4. Each full filename and data source is listed in Evidence_Index.csv.

| Requirement | Implementation | Verification | Source | Evidence | Scope |
|---|---|---|---|---|---|
| Build two fresh agents from common specifications | Complete | MATLAB constructor and empty buffer assertions | agents/makeAgent, config/envSpecs | results/matlab_logs/build.txt, results/checkpoints/*_fresh.mat | Shared interface supplied locally |
| Specify input, output, types and exploration | Complete | Direct object inspection | experiments/task1 | T1_01–03, T1_05 | SAC has two 7-value heads |
| Count weights, biases, both critics | Complete | MATLAB tensor sums and theoretical checks | utilities/params | T1_04, results/task1/*layers.csv | Excludes targets |
| Draw both actors and one critic each | Complete | Model connection log and reviewed figures | experiments/task2 | T2_01–04, results/matlab_logs/networks.txt | Diagrams summarize layers |
| Identify observation, critic action, Gaussian branches | Complete | Visual inspection | experiments/task2 | T2_01–04 | Separate mean and SD |
| First training case, identical reset | Complete | Recompute team reset and compare observations | experiments/createCases | cases/shared.mat, T3_01–02 | 15002 from four-target team stage |
| Fresh trials without updates | Complete | Weights and replay unchanged | experiments/task3 | results/task3/TD3.mat and SAC.mat | Exploration enabled |
| Seven actions, position error, time | Complete | Line data and raw records | experiments/plot3Lab | T3_03–04, 07–08, 12–13 | Steps shown in simulated seconds |
| Explain motion and termination | Complete | MATLAB rollouts and traces | experiments/rollout | T3_05–06, 09–11, results/tables/untrained.csv | Single case |
| Fixed half-distance and safe reachability | Complete | Separation, feasibility, FK, continuous safety | experiments/createCases | cases/distances.csv, results/matlab_logs/build.txt | Uniform Cartesian scaling |
| Check learning and recovery | Complete | Disposable reload comparison | validation/smoke | results/matlab_logs/smoke3.txt | Recover at an even update count |
| Exactly 20,000 environment steps each | Complete | Step sequences, replay and checkpoints | experiments/task4, validation/validateRuns | results/raw_data, results/checkpoints, results/matlab_logs/training.txt | Partial records separate |
| Shared episode reward plot | Complete | End steps and trailing window | experiments/plot4Lab, validation/checkPlots | T4_03, results/training_history | No interpolation of extra samples |
| Compare learning, success and duration | Complete | Four intervals and failure categories | experiments/plot4Lab | T4_01–10, results/tables/intervals.csv | One run per agent |
| Explain exploration, critics, off-policy methods | Complete | Compare method settings to recorded outcomes | documentation/Results_Analysis.md | T1_05 and T4_03–10 | No causal isolation |
| Supplementary frozen trials | Complete | Zero change in parameters | experiments/demos | results/supplementary | Same training task only |
| No external project dependencies | Complete | which checks and isolated workspace | setupLab05 | results/matlab_logs/build.txt | Requires MATLAB toolboxes |
| Preserve originals and reserved cases | Complete | Compared copied source hashes and inspected case generation | validation/verifyOriginals.py, experiments/createCases | results/verification/originals.txt | No access to reserved bank |
| Genuine graphics and logs | Complete | MATLAB getframe, diary, savefig and exportgraphics | utilities/publishFig, liveProgress | results/screenshots, matlab_logs, matlab_figures | Figure frames are distinct from desktop captures |
