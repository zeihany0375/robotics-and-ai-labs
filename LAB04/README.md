# Lab 4 | Environment and Reward in RL

Ain Shams University · Selected Topics in Robotics & AI · 23p0076

## Run in MATLAB

1. Choose LAB04 as the MATLAB Current Folder. Keep the subfolders together. Use MATLAB R2025b with Simulink, Reinforcement Learning Toolbox and its dependencies including Deep Learning Toolbox. Tested on R2025b Update 7 on Windows. No Simscape plant, training session or GPU is required.
2. Start with a fresh MATLAB session. Run the following lines in the Command Window.

```matlab
runLab4
open_system('Lab4Pendulum')
replayLab4
openfig(fullfile('figures','06.fig'),'visible')
```

The first command regenerates the demonstration, five tests, checks, CSV and MAT logs, all six PNG and FIG plots, Simulink diagram exports and the replay frame. It replaces the corresponding generated files. It sets labAgent in the base workspace for the block and restores the previous random stream on exit. The other commands open the diagram, replay Task 1 from the recorded samples and open the torque plot. Close the replay window to stop early. For replay alone in a fresh session, run replayLab4 from the project folder.

Use runLab4 for the personalized ResetFcn and 340-step limit. The model's standalone Run button uses the default workspace angle and nominal 20 s. To inspect workspace parameters, open Model Explorer and select Lab4Pendulum > Model Workspace. Double-click Pendulum dynamics and Observations to follow the signal flow. Open Reward to inspect its Fcn expression.

Optional rebuild from source uses runLab4(true). Save your own edits elsewhere first because this replaces models/Lab4Pendulum.slx. Keep reference/targetDice.slx for this operation. A shadowing warning may appear when the old model file is still on the MATLAB path. Avoid adding the entire reference folder to the path. If MATLAB reports an undefined labAgent, run runLab4 from the top-level folder before opening the diagram.

## What was reused

The supplied ZIP contains two teaching examples. Neither implements the requested pendulum.

- Env_and_Reward_in_RL.mlx demonstrates rlSimulinkEnv, specs, the robot resetToState helper, reward decomposition and episode inspection. runLab4 adapts its model-workspace setVariable pattern and simulation workflow.
- targetDice.slx uses a finite die choice, a random roll, a target update and a zero-target stop. buildLab copies its linked RL Agent block. playdice.m demonstrates logging actions and counting transitions. Its five possible dice and die lookup do not apply to torque. trainedQ.mat holds three Q agents for that game.
- whrobot.slx has a six-component state, two continuous controls, collision tests and goal termination. It calls rewardfun.m for navigation costs and plotRobot.m for visualization. robotmodel.mat contains its DDPG agent, environment and specs. Those dynamics, rewards and agents are unrelated to balancing. The two SLXC files are generated caches and were excluded. All eight source and data files in reference are unchanged copies.

## Requirement checks and discussion guide

| Lab requirement | Implementation and evidence |
|---|---|
| Personal values and starts | runLab4 extracts 7, 6 and 0076, generates the five angles once with MATLAB Twister and converts degrees to radians for each reset. See results/summary.csv. |
| Model and equation | models/Lab4Pendulum.slx and scripts/buildLab.m implement the torque sum, inverse inertia and integrators. Positive gravity feedback makes upright unstable. The screenshots/Model*.png show the blocks. results/checks.txt lists the workspace. |
| Specifications and reset | runLab4 defines observations and torque. The Observations subsystem samples sine, cosine and speed. ResetFcn selects one start per simulation in fixed order. |
| One random demonstration | results/demo.mat and screenshots/Replay.png show Task 1. The animation is a MATLAB replay of the actual Simulink observation data. Model images are direct Simulink diagram exports. |
| Reward and termination | The Reward block adds a speed-sensitive 5-degree bonus. False isdone keeps the full fall in the logs. MaxSteps limits each episode to 17 s. |
| Random policy | scripts/UniformTorque.m draws an index with randi, ignoring its input. Seed 76+k makes episode k repeatable. Task 1 repeats the first case. No train call is used. |
| Five runs and returns | results/runs.mat stores raw episodes and parameters. results/summary.csv reports actual action counts and undiscounted sums. |
| Six overlays | figures/01 through 06 show reward, sine, cosine, speed, atan2 angle and torque respectively. Each FIG has a corresponding PNG. |
| Validation | scripts/analyseLab.m checks dimensions, times, initial conditions, torque membership, reward, sine/cosine consistency and demo action repeatability. scripts/verifyPlant.m independently integrates each sample interval and writes errors and action counts. |

## Read the data

Each episode CSV has 341 rows. Row time t holds the observation at t, the next command starting at t and the reward for arriving at t. The initial reward and final command are undefined and marked NaN. MATLAB's raw reward times index the start of the transition. The plots align reward with the resulting state, verified by recomputing the formula. Only 340 rewards contribute to each return.

```matlab
S = load(fullfile('results','runs.mat'));
ep = S.episodes{1};
x = squeeze(ep.Observation.observations.Data);
theta_deg = atan2d(x(1,:),x(2,:));
disp(sum(ep.Reward.Data(:)))
disp(readtable(fullfile('results','summary.csv')))
```

