# Lab 05 · Look inside your two project agents
MCT464 · Franka Panda · MATLAB R2025b Update 7 on Windows. Requires Reinforcement Learning Toolbox, Deep Learning Toolbox, Robotics System Toolbox and a working frankaEmikaPanda model. No pool, external code or trained project agent is required. Use a local writable folder with several GB available. MATLAB graphics and MPEG-4 support are needed for the optional recordings.

## Download the saved agents
The checkpoints and LAB05_review.zip use Git LFS. After cloning, run `git lfs install` and `git lfs pull` from the repository root before opening the saved agents in MATLAB. Reports and local MATLAB cache files are excluded from this repository.

## Review an existing run
Open this folder as the MATLAB current directory. Do not use genpath. The default command runs validation only.

    c = setupLab05;
    runLab05("verify")
    consoleEvidence(1)
    consoleEvidence(2)
    consoleEvidence(3)

Read results/task1/architecture.csv, results/tables/untrained.csv, results/tables/intervals.csv and results/tables/final.csv. The main figure is results/task4/T4_03_Combined_Average_Episode_Reward.png. Complete episode logs are in results/training_history. The final partial episodes remain in results/raw_data. All .fig files are in results/matlab_figures. The screenshots directory contains MATLAB getframe captures plus Console1–3, OS captures of a dedicated MATLAB Command Window displaying the saved results. Diaries are in results/matlab_logs. Documentation explains the experimental controls and the limitations of these results.

## Recreate outputs without learning
Use a copy to preserve the original exports. These commands write figures or demonstration evidence. No training occurs.

    c = setupLab05;
    agentPanels(c)
    task2
    plot3Lab(c)
    plot4Lab
    runLab05("demos")
    runLab05("movies")

The first three plot calls use existing networks or recorded data. Demos run separate greedy trajectories on the fixed training case. Movies use previously recorded joint configurations. The monitor snapshots are already saved from training.

## Fresh reproduction
Use the clean source folder in submission or copy the root MATLAB files plus agents, config, experiments, utilities, validation and environment into an independent writable experiment workspace. Leave out all existing results and cases. Create empty cache and cases directories if absent. The commands below take substantial time.

    runLab05("new")

For separate tasks in a prepared new workspace, setupLab05 adds only active paths. createCases(c) prepares the cases. task1(c) builds, task2 draws, task3(c) collects and plot3Lab(c) exports the untrained trials. smoke(c) uses disposable agents. task4("TD3",c) then task4("SAC",c) execute the controlled runs. plot4Lab draws the comparison. validateRuns(c) checks trajectories and checkpoints.

## Recovery
After a successful smoke test, if the training session was interrupted, use runLab05("resume"). It skips finished histories and loads the newest fully saved 2,000-step boundary for each remaining agent. Pending files are ignored. Check the diary for the last committed step. If interrupted between saves the uncommitted suffix must be recomputed. The committed prefix and replay are restored without double counting. Do not change code, seed, case or hyperparameters mid-run.

## Organization
instructions contains reference PDFs. source_reference holds inactive originals. cases contains the shared state. results contains measured data, supplementary demonstrations, verification, plots and logs. documentation contains the source manifest, evidence index, protocol, implementation, analysis, debug record and requirement mapping. submission is a curated review copy. The folder includes no final academic report.

