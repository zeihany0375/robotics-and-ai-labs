# Implementation details | MCT464
## MATLAB map
| Files | Responsibility |
|---|---|
| runLab05, setupLab05 | Relative paths, mode dispatcher, cache, diaries and selected folders |
| config/labConfig, envSpecs | Team constants plus seed roles and numeric specifications |
| agents/makeAgent, createLabTD3, createLabSAC, td3Settings | Initialized independent MATLAB agents, optimizers, replay and save options |
| agents/goalFeatures, pandaHandFK | M observation processing and feedforward hand position |
| agents/policyAction | Original corrected SAC helper retained to verify greedy actions |
| experiments/createCases | First case and fixed half-distance construction, separation and feasibility |
| experiments/task1, utilities/params | Inspect actual learnable arrays, layer sizes and totals |
| experiments/task2 | Architecture table and diagrams based on extracted network dimensions |
| experiments/task3, rollout, plot3Lab | Fresh exploratory episodes, general nonlearning rollouts and graphics |
| experiments/task4, plot4Lab | Serial measured learning, durable checkpoints, per-bin statistics and charts |
| experiments/demos, robotEvidence, movieLab | Greedy comparison and recorded motion replay |
| utilities/labAction, transitionLab | Stochastic action choice, one protected step, numerical row |
| utilities/historyTable, episodeStats | Tidy step columns and complete-episode metrics |
| utilities/liveProgress | Actual training data rendered every 500 steps and at step 100 |
| utilities/canvas, publishFig, labTable | MATLAB layout, exports, captured frames and table panels |
| utilities/path3, robotPlot, armScene | Recorded paths and loaded robot visuals |
| validation/smoke, validateRuns, checkPlots | Disposable recovery, saved results and plot validation |

## Environment
environment/pandaConfig maps seven arm joints and the two 0.02 m fingers of frankaEmikaPanda. pandaReset samples local start and target configurations around [0, −π/4, 0, −3π/4, 0, π/2, π/4] with respective half-ranges 5° and 10°. pandaSafety validates configurations. pandaStep clips the seven normalized commands then proposes q′ = q + 0.01 a. pandaContinuousSafety, certifyMotionIntervals and pandaMotionModel check joint limits and self-collision throughout motion. Failure rejects the move. Accepted motion updates the hand position. Ten consecutive 0.05 s steps within 0.02 m advance the active waypoint. Leaving tolerance clears dwell. Success requires four completions in order. Timeout is 600 steps.

The private functions pandaFullConfiguration, pandaInitialState, pandaPosition and pandaObservation assemble full configurations, state, FK and the 19 values [q(7), active goal minus hand(3), (index−1)/3, dwell/10, previous command(7)]. makePandaEnv is the team's generic rlFunctionEnv wrapper. Its validation and plotting companions are retained as reference. The lab calls pandaStep directly to control resets, the exact budget and logged terminal state.

## External reward
environment/pandaReward selects the default dense potential branch. For post-step distance d to the just-evaluated target, normalized action a and previous action u, base reward is

    −0.05 min(d/0.02,4) − 0.005 − 0.002 mean(a²) − 0.002 mean((a−u)²)
    + 1 per completed waypoint + terminal adjustment

Terminal adjustment is +5 on final success, −1 at timeout or −25 for safety rejection. Add 0.99 Φ(next) − Φ(current) with Φ = −2 log(1 + distance/0.02) + 0.5 (completed + dwell/10), setting terminal next potential to zero. The dormant legacyPandaReward and SAC progress reward are excluded. Entropy affects SAC optimization and does not enter logged environment return.

## Learning
TD3 scales q by midpoint and half-range, errors by 0.02 m and leaves nine other channels unchanged. Its actor computes 0.25 tanh(linear output). SAC uses 7 normalized angles, 14 sine/cosine channels, 3 coarse error channels divided by 0.5, 3 tanh(error/0.02) channels, a zero-masked index, dwell, 7 previous commands and 3 hand coordinates. Its actor samples tanh(μ + softplus(z) ⊙ ε), ε standard Gaussian. Greedy SAC uses tanh(μ). labAction uses explicit MT19937 samples on the client, avoiding any worker serialization. Critics concatenate 7 normalized commands with the state before two ReLU layers and a linear scalar output. Both agents are off-policy with twin critics.

For each fully connected layer multiply input by output width for weights and add one bias per output. params sums the actual Learnables tensor elements. TD3 actor widths 19→128→128→7 and critics 26→128→128→1. SAC actor 39→256→256→(7+7) and critics 46→256→256→1. Target copies, input functions, temperature and optimizer moments are outside the primary network count.

## Journal dictionary
Obs1…19 precede the action. Requested1…7 are preclip normalized requests. A1…7 are bounded commands. DQ1…7 are applied radians, Q1…7 are resulting joint angles. X/Y/Z and GoalX/Y/Z are resulting hand and evaluated goal in metres. Error is their distance. Waypoint refers to the evaluated index, Dwell to the updated state. Time is episode seconds. Reason is empty during ongoing motion. At the budget boundary Done remains false for a partial episode. The MAT summary stores partial separately.
