# Initial audit | MCT464 · Lab 05
The attached LAB 5 Tasks (3).pdf is the Ain Shams Agents in RL sheet. The file without the suffix is an unrelated machine vision assignment. The project description, Progress 3 report and milestone sheet are copied under instructions. The root held Panda1200 and PandaSAC_complete. Downloads supplied Progress3Claudetrial.zip and the instructions. Searches of the team sources, available archives, Z drive RL environment and local Codex project tree found no authoritative lab makeAgent, envSpecs, literal cfg.trainSeed or prescribed half-distance function. No separate starter or Lab 4 implementation was identified as authoritative for these tasks.

## Implementation decisions
1. Use TD3_Panda/codes/reward_local7/createPandaTD3.m and td3Settings.m from the Progress 3 archive. Ignore Panda1200 and the V-series blended, gain-calibrated or shielded controllers.
2. Use the completed SAC package's createGoalSAC variant M and its hand-position encoder. The alternate SAC team zip and historical pilot, HER and offline experiments do not supersede it.
3. Use the reward_local7 environment. Its copied MATLAB files match the SAC final environment at source level. The research SAC pipeline instead uses full-range reset, block reward, four-step decisions, relabelling and projection. None is appropriate for this lab.
4. Reconstruct the missing shared interface in config and agents. Section 5.4 of Progress_3_Report_FINAL.pdf identifies 15002 for four-waypoint training cases. In codes/curriculum15/runSequenceCurriculum.m the four-target loop uses 15000 + 2 before pandaReset. This is the basis for the lab seed, not an independently supplied instructor constant.
5. Build fresh agents, inspect tensors, run identical exploratory trials, test replay and recovery, collect 20,000 steps per agent serially and verify every checkpoint. Freeze learning before demonstrations.

No original weights, replay or reserved cases participate. Reference copies never join the MATLAB search path. See Source_Manifest.csv for origin and SHA-256 of unchanged files.
