# Experimental protocol
## Shared controls
The official sheet specifies environment interactions and one fixed half-distance case. It does not prescribe a transformation. The task is four ordered Cartesian goals. Seed 15002 with the MATLAB twister generates local safe Panda resets. The first valid reset supplies Task 3. Only the case sampler consumes that stream. Both unsupervised rollouts use exploration with separate MT19937 stream seed 15032. Network initialization uses 15012 and replay learning uses 15022. These are the team's four-target seed roles. Both runs reinitialize from constructors. No trained agent, offline data or synthetic goal enters training.

For Task 4 scale each candidate's entire target set by 0.5 about its own starting hand position, preserving the order, direction and half-length of every leg. Case 1 would put targets closer than 4 cm. The first eligible candidate was number 15. Require all pairwise distances including the start to be at least 4 cm, and verify each endpoint with forward kinematics after an offline Jacobian feasibility check (residual below 1e-8 m). Certify every connecting segment with the unchanged collision checker and bound the feasibility witness by 600 steps including dwell. Witnesses are diagnostics only. No witness or planner supplies actions. See cases/shared.mat and distances.csv. The episode loop restores the same saved observation and state after each termination.

## Settings
| Setting | TD3 | SAC |
|---|---:|---:|
| Actor rate | 0.0001 | 0.0003 |
| Critic rate | 0.0003 | 0.001 |
| Gamma | 0.99 | 0.99 |
| Replay capacity | 100000 | 1000000 |
| Batch | 128 | 256 |
| Target interpolation | 0.01 | 0.005 |
| Policy update interval | 2 | 1 |
| Initial replay collection | 512 | 512 |
| Actor scale | 0.25 | 1 |

TD3 uses the original constructor defaults for a fresh actor, not the Stage 3 fine-tuning settings. Its normalized exploration SD is max(0.02, 0.10 × (1−1e−5)^n) after n interactions. Target noise SD is 0.05 with limits ±0.5. SAC uses the selected M dimensions and learning rates with gamma aligned to the external shaping discount. Temperature starts at 0.05 with target entropy −7 and learning rate 0.0003. Each lab action is a single decision. The deterministic TD3 command is capped at 0.0025 rad before noise, while SAC can approach 0.01 rad. Both share the same ultimate physical cap. Representation, capacity and exploration differ, so this is a comparison of two configured agents.

## Accounting and analysis
After the 512-step collection phase, each step triggers one MATLAB learnFromExperiencesInMemory call. This samples one mini-batch in the installed R2025b agents. The critic and actor schedules are separate. Every 2,000 steps save parameters, native optimizers, targets, entropy or policy state, replay, both RNGs, counters, current observation and episode state, plus the step journal. Even update boundaries preserve TD3's delayed cycle. A process interruption can require redoing unsaved work since the last durable checkpoint. Only committed prefixes enter the result. Elapsed time includes monitor overhead and earlier checkpoint writes and excludes final serialization.

Statistics use only complete episodes at their real ending steps. The average is causal over the last ten complete episodes or all available if fewer. Interval tables assign complete episodes to their ending bin. RewardPerStep and AllSteps_cm instead average every step within each exact 5,000-step bin including partial episodes. MeanEpisodeRate weights completed episodes equally. Final error is to the target scored on the final step. Training successes include exploration. Supplementary greedy demonstrations use neither exploration nor learning. No claim of generalization is warranted.

## Platform
MATLAB 25.2.0.3360999 (R2025b Update 7), Windows PCWIN64. Reinforcement Learning, Robotics System, Deep Learning and Parallel Computing toolboxes were installed at 25.2. The first three were in use. CPU execution with maximum four computation threads, Intel Core i7-13700H, 20 logical processors, 16.8 GB installed memory, Intel Iris Xe and NVIDIA GeForce RTX 4050 Laptop GPU. One MATLAB GPU detected. Approximately 45.5 GiB free on the experiment volume at preflight. No parallel worker or GPU training. Other rendering activity could affect timing. See results/matlab_logs/platform.txt.
