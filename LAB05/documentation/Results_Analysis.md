# Results | Lab 05
## What the fresh agents did
The identical first training case began 9.433 cm from the first goal. Exploration was enabled in both trials, with no learning. Each reached the 600-step timeout after 30 simulated seconds. Neither entered the 2 cm region, violated safety, clipped a command element or completed a hold. See results/tables/untrained.csv and results/task3.

TD3 traveled 44.29 cm but ended just 4.55 cm from the start. Its closest approach was 7.00 cm and it finished 7.06 cm from the target. The small deterministic output plus Gaussian exploration produced many small, partly cancelling movements. Its return was −96.61 and measured loop time was 10.27 s. SAC traveled 249.73 cm with a net displacement of 17.75 cm. Its sampled policy used much more of the normalized range. It reached 5.80 cm but wandered away to 11.52 cm at timeout. Return was −95.68 in 11.89 s. Neither trace demonstrates directed reaching. Saturated distance costs also explain why different paths can have similar returns.

## Short training on one half-distance case
SAC learned the full sequence earlier in this run. Its third episode finished successfully at step 1,494, with 305 steps and a return of −12.35. The next three successes took 238, 117 and 111 steps. TD3 never completed all four holds during the measured run. The positive finding for SAC is about initial acquisition on this fixed task. Its later performance varied substantially.

| Agent and ending step bin | Wins / complete | Mean return ± sample SD | Mean length | All-step mean reward | Mean terminal error (cm) | Mean holds |
|---|---:|---:|---:|---:|---:|---:|
| TD3 1–5000 | 0/8 | −70.15 ± 17.86 | 587.4 | −0.1169 | 19.17 | 1.00 |
| TD3 5001–10000 | 0/8 | −28.96 ± 8.67 | 600.0 | −0.0457 | 2.18 | 0 |
| TD3 10001–15000 | 0/9 | −24.06 ± 0.90 | 600.0 | −0.0399 | 1.99 | 0 |
| TD3 15001–20000 | 0/8 | −29.82 ± 18.09 | 587.5 | −0.0501 | 7.34 | 0 |
| SAC 1–5000 | 42/44 | 1.31 ± 21.91 | 112.5 | 0.0120 | 1.48 | 3.89 |
| SAC 5001–10000 | 54/57 | 4.17 ± 12.37 | 87.0 | 0.0471 | 2.19 | 3.95 |
| SAC 10001–15000 | 53/56 | 3.63 ± 16.53 | 89.4 | 0.0376 | 4.13 | 3.95 |
| SAC 15001–20000 | 9/25 | −35.36 ± 33.31 | 201.8 | −0.1731 | 24.80 | 2.64 |

Source tables are results/tables/intervals.csv, final.csv and *_motion.csv. Each point of the main plot is a trailing mean at an observed episode end. Ten episodes cover different amounts of environment experience for the two agents. We compare equal step intervals as a cross-check.

## What return measures
TD3 improved from −70.15 to −24.06 while mean episode duration increased to 600, and all-step reward rose substantially. Proximity improved, yet it stopped completing even the first hold. In the third interval it spent 48.72% of steps within tolerance but reached only six consecutive dwell steps. In the fourth, occupancy rose to 58.16% with peak dwell eight. The dense distance term can reward repeated visits to the target boundary. Leaving tolerance resets the hold. This is a concrete limitation of ranking by return.

SAC's successful episodes averaged 80.91 steps, +6.82 return and 0.88 cm final error. The first two failed. Shorter successes reduce negative time and distance costs but also collect the waypoint bonuses, success bonus and a positive mean reward per step. Thus faster completion contributed to the increase and does not fully explain it. In contrast, safety stops carry a −25 penalty. SAC's last interval included 16 safety stops and only nine successes. Its last nine completed episodes were successful again. The endpoint alone hides that instability.

## Totals and interpretation
TD3 recorded 31 timeouts, one joint-limit rejection and one self-collision rejection. SAC recorded 158 successes, one timeout, nine joint-limit rejections, nine self-collision rejections and five uncertified motions. These are protected rejections. Each agent consumed exactly 20,000 steps and 19,488 mini-batch learning calls. At the configured actor update frequencies the schedule implies 9,744 TD3 actor updates and 19,488 SAC actor updates. The last 401 TD3 and 43 SAC steps are recorded as partial episodes, excluded from episode means. Timings were 1,141.55 s and 1,781.19 s.

Both methods reuse off-policy replay and have two Q critics. Neither off-policy classification nor critic count distinguishes them. TD3 delays deterministic actor updates and adds external noise. SAC optimizes an entropy-regularized sampled policy with adaptive temperature. Its mean absolute normalized action in the first interval was 0.535 versus 0.142 for TD3. More exploration and larger effective action authority could have helped reach later targets early. Its 39-channel encoding includes hand position and two error scales, with 256-wide layers versus TD3's 128. SAC uses larger learning rates and batch size. This single run cannot isolate any one cause, including entropy, or support a general algorithm ranking. No unseen test cases were used.

## Supplementary frozen demonstration
On the half-distance case, with external exploration disabled and SAC using tanh of its mean, fresh TD3 and SAC both timed out without a completed hold. TD3's return went from −85.725 to −24.000 and its terminal error went from 6.303 to 2.105 cm. The final policy oscillated around the tolerance boundary and completed no holds. Fresh SAC ended 4.339 cm away with return −59.110. Its step-20,000 policy finished all four in 69 steps (3.45 simulated seconds) with return 7.997 and final error 0.812 cm. These are separate from the exploratory Task 3 trials. The selected endpoint is the required budget endpoint, without checkpoint selection. Source records are results/supplementary/*_fresh and *_20000.
Supplementary movie samples use 0.2 s intervals plus the final pose. The encoded duration includes the displayed last frame. Read simulated completion times from the journal rather than the MP4 duration. The four regenerated durations are in playback.txt.
