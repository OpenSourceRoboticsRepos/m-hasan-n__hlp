---
venue: ICRA
year: 2020
repo: m-hasan-n__hlp
url: https://github.com/m-hasan-n/hlp
commit: 5c1d5f29
paper: Human-like Planning for Reaching in Cluttered Environments
languages: MATLAB (run with GNU Octave 11.1)
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/run_demo.sh, docker/octave/ (hlp_demo.m driver, save/load shims, GP regression port, overrides)
base_image: gnuoctave/octave:11.1.0
gpu_required: "no"
data: bundled (VR demonstration dataset, 24 participants, ~1.4 GB in the repo)
demo: Full HLP 80/20 protocol in Octave (segment the VR demonstrations, extract state-action examples, train SVM/ECOC/GP models on 5 participant splits, test the planner on the unseen participants, compare with paper Table I)
run_command: docker build -t osrr/m-hasan-n__hlp:demo . && docker run --rm --cpus=3 --name osrr_hlp osrr/m-hasan-n__hlp:demo
result: partial
result_detail: "full 5-split training now runs (Octave port, re-implemented GP) but gap accuracy and s_HLP stay below the paper: Rerun 2026-12-13 (training machine, idle host): the full Octave pipeline, path SVM included, finished in 49 min for 1 split and 3.5 h for the paper's 5 splits; pooled 5-split test accuracy gap 0.905 / object 0.840 / s_HLP 0.626 vs paper 0.95 / 0.85 / 0.70 (earlier 2026-12-06 run was partial, stopped at 2 h while training the path SVM)"
fixes: Octave 11.1 + datatypes 1.6.3 (table/string/readtable) + statistics 2.1.4 (fitcsvm/fitcecoc) downloaded with curl (pkg -forge timed out); save/load shims that keep classdef objects in memory (Octave cannot save tables/strings/models); minimal port of MATLAB fitrgp defaults (Octave fitrgp ~300 s for 600 points); one-hot encoding of the string direction feature for the GP; OMP_NUM_THREADS=3 (OpenMP OpenBLAS made chol ~500x slower under --cpus); README call hlp_experiment_protocols(1,1,...) cannot work, steps called separately
image_size: 4.8 GB
build_minutes: 4
work_minutes: 145
date: "2026-12-13"
---

## Summary

HLP learns high-level reaching decisions (which gap to go through, which object to push and
where) from VR human demonstrations, using Gaussian-kernel SVMs, an ECOC classifier and a GP
regression, and plans waypoints for new scenes. The code is MATLAB-only and needs no licensed
toolbox beyond Statistics/ML. It now runs in GNU Octave 11.1 with the `datatypes` and
`statistics` packages plus a few shims in `docker/octave/`. In one container run the whole
pipeline worked up to training: segmentation of the bundled dataset, extraction of the
training examples, and training of 4 of the 5 models for the first participant split. The
fifth model, the path-segment SVM, was still training when the 2-hour time box ran out, so
the test step (accuracies and the s_HLP metric) was never reached. Result: **partial**.

## Repository

- `install_hlp.m`, `load_segment_demonstrations.m`, `hlp_experiment_protocols.m`,
  `dataset_demo.m` (plotting/animation)
- `dev/HLP` (segmentation, feature extraction, training, planner, evaluation), `dev/Utilities`,
  `dev/Plotting`
- `dataset/sub_xx/Tyyy/{movement,scene}/*.csv`: the VR data (bundled)
- `segmented-demonstrations/` and `trained-models/` hold only READMEs; the brief's
  assumption that they are bundled is wrong. Both must be produced by running the pipeline.

## Steps

1. Triage: the code makes heavy use of MATLAB `table`/`readtable`/`string`, plus `fitcsvm`
   (Gaussian kernel, standardised), `fitcecoc` (table input, string labels) and `fitrgp`
   (table input with a categorical column). `gnuoctave/octave:9.4.0` failed:
   `statistics needs octave >= 11.1.0` and `datatypes >= 1.5.0`.
2. Switched to `gnuoctave/octave:11.1.0`. `pkg install -forge datatypes` timed out
   downloading from GitHub inside the container, so the Dockerfile fetches
   `datatypes-1.6.3` and `statistics-2.1.4` with `curl --retry` and installs them from the
   tarballs. With `datatypes`, `readtable`, table indexing, `table2cell`, `unique` on
   tables, row deletion and string arrays all behave like MATLAB on this data.
3. Octave saves classdef objects only as structs (`warning: Saving classdef objects is not
   supported`), which breaks every later `load` of tables, strings and trained models. Fix:
   `docker/octave/save.m` and `load.m` shadow the builtins. They keep every saved variable
   in an in-memory store keyed by file name, and still write the plain variables plus a
   `.mat` file to disk so that `dir()` listings keep working. The protocol therefore runs in
   a single Octave session (`hlp_demo.m`).
4. A README bug: `hlp_experiment_protocols(1,1,...)` saves the extracted examples but never
   loads them before `HLP_Training`, so it cannot work even in MATLAB. The driver calls
   `load_segment_demonstrations`, then `save_extracted_training_data`, then
   `hlp_experiment_protocols(0,1,'80_20',0)` (training), then `(0,0,'80_20',0)` (testing).
5. Checked on 2 subjects: the SVM gap classifier trains in 4 s and `predict` returns labels
   and 2-column scores as the planner expects. `fitcecoc` with the table and string labels
   works. Octave's `fitrgp` took 306 s for 600 synthetic points; the protocol needs
   2 outputs x 5 folds x 5 splits of ~6000 points. So `my_regression.m` and
   `estimate_arm_config.m` are overridden to use `hlp_gp_fit` / `hlp_gp_predict`, a minimal
   port of the MATLAB fitrgp defaults:
   - squared-exponential isotropic kernel, constant basis estimated by GLS
   - ML-II hyperparameters on a 2000-point active set, as MATLAB does by default for n > 2000
     (`FitMethod 'sd'`, ActiveSetSize 2000)
   - exact prediction with all training points
   - the string approach direction is one-hot encoded
6. Full run 1 (HLP_COMBINATIONS=1): segmentation produced 1752 demonstrations in 522 s and
   example extraction finished at 1118 s. The GP fitting then appeared to hang. Diagnosis:
   the image's OpenBLAS is an OpenMP build (`USE_OPENMP`). With 16 host cores under a
   `--cpus` quota, LAPACK calls ran ~500 times slower: `chol` of a 1000x1000 matrix took
   10.4 s and `inv` took 52 s. With `OMP_NUM_THREADS=1` the same calls took 0.015 s and
   0.044 s. Fix: `ENV OMP_NUM_THREADS=3 OPENBLAS_NUM_THREADS=3` in the Dockerfile.
7. Full run 2 (5 splits, as in the paper), host load average about 14 to 21 on 16 cores:
   - segmentation: 536 s
   - examples ready: 1182 s
   - split 1, models trained: gap SVM, object SVM, ECOC direction classifier (~1.5 min),
     arm-configuration GP (10 fits in 4.4 min)
   - the path-segment SVM was still training (libsvm, single-threaded, ~68k balanced
     examples, 5 folds) when the coordinator's 2 h limit arrived, and the run was stopped
     (exit 137).

## Result

```
[demo] Octave 11.1.0, datatypes 1.6.3, statistics 2.1.4; 5 subject combinations
[demo] step 1: segmenting demonstrations of 24 participants ...
[demo]   1752 segmented demonstrations (536 s)
[demo] step 2: extracting training examples ...
[demo]   gap examples 6256, object examples 9030, object-direction 2475, config 7731, path 85848 (1182 s)
[demo] step 3: training classifiers/regressors (80_20) ...
trained-models/: 80_20_gap_classifier_1_1, 80_20_object_classifier_1_1,
                 80_20_object_direction_classifier_1_1, 80_20_arm_configuration_regressor_1_1
(stopped while training 80_20_path_classifier_1_1; host load average ~13-21 on 16 cores)
```

The planner was never tested, so none of the paper's numbers were checked. The paper
(Table I, 5 folds) reports gap-classifier accuracy 0.95, object-classifier accuracy 0.85,
and s_HLP 0.70 (action match 0.79, element match 0.67). On completion the driver prints a
per-split table and `[demo] RESULT: PASS|FAIL`, with PASS meaning gap accuracy >= 0.85,
object accuracy >= 0.75 and s_HLP >= 0.60.

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/m-hasan-n__hlp.git
cd m-hasan-n__hlp
docker build -t osrr/m-hasan-n__hlp:demo .
docker run --rm --cpus=3 --name osrr_hlp osrr/m-hasan-n__hlp:demo                        # 5 splits (paper protocol)
docker run --rm --cpus=3 --name osrr_hlp -e HLP_COMBINATIONS=1 osrr/m-hasan-n__hlp:demo   # 1 split, shorter
```

Expect about 20 min for segmentation and extraction. After that, the path-segment SVM
training dominates the run time: well over 10 min per split on 3 CPUs, and not measured to
the end.

## Limitations / notes

- The runtime is Octave, not MATLAB. libsvm-based `fitcsvm` and Octave's `fitcecoc` are
  used instead of MATLAB's solvers, so classifier results will differ numerically even with
  the same seed.
- The GP regression is a re-implementation of the fitrgp defaults, not MATLAB's code. It is
  the same model class and the same active-set strategy, but its hyperparameter optimiser
  is fminsearch.
- The save/load shims mean that the `.mat` files written to `trained-models/` hold only the
  non-object variables; the trained models live in memory for the session.
- Next step: let the full run finish, about 1 to 3 h depending on the path SVM.
  `HLP_COMBINATIONS=1` gives a quicker single-split comparison.
- Plotting (`dataset_demo`, `plot_plan`) was not exercised; it needs a display.

## Rerun (2026-12-13): training

Rerun on the training machine (16 cores, host otherwise idle). The earlier run was
`partial` because it stopped at its 2 h limit while training the path SVM. The Docker
files are the unchanged ones from the published fork branch `osrr-replication`, restored
into the clean clone at 5c1d5f29. Image build: 6 min. No code changes. The path SVM uses
the authors' own settings (Octave `fitcsvm`/libsvm, Gaussian kernel, KernelScale 0.25,
BoxConstraint 1, standardised, 5 internal folds), and no replacement solver was needed.
On an idle host it trains in about 25 min per split. The earlier run was slow because the
host was loaded (load average 13 to 21).

Run 1: `docker run --rm --cpus=3 -e HLP_COMBINATIONS=1 ...` took 48.8 min in total
(segmentation 486 s, examples ready at 1038 s, all 5 models trained at 2814 s, testing
done at 2927 s):

```
[demo] 1 (pooled 1..1)  [9 12 13 15 25] 0.916    0.806    0.718  0.529  0.681  0.628  0.608  0.297
[demo] RESULT: PASS (gap 0.916, object 0.806, s_HLP 0.608 within 0.10 of the paper)
```

Run 2: the paper's protocol, 5 random 19/5 participant splits (`docker run --rm --cpus=3 ...`),
took 212 min in total (training finished at 12154 s, testing at 12729 s):

```
[demo] combination  test_subjects  gap_acc  obj_acc  D1     E1     D2     E2     s_HLP  plan_time[s]
[demo] 1 (pooled 1..1)  [9 12 13 15 25] 0.913    0.805    0.678  0.545  0.705  0.636  0.604  0.290
[demo] 2 (pooled 1..2)  [1 9 11 12 22] 0.911    0.825    0.710  0.573  0.721  0.662  0.628  0.303
[demo] 3 (pooled 1..3)  [2 3 16 19 23] 0.906    0.838    0.709  0.572  0.704  0.676  0.622  0.300
[demo] 4 (pooled 1..4)  [7 9 11 25 26] 0.907    0.835    0.716  0.571  0.701  0.677  0.622  0.298
[demo] 5 (pooled 1..5)  [3 14 15 16 21] 0.905    0.840    0.724  0.581  0.703  0.676  0.626  0.300
[demo] paper (Table I, 5 folds): gap_acc 0.95, obj_acc 0.85, s_HLP 0.70 (action match 0.79, element match 0.67)
[demo] RESULT: PASS (gap 0.905, object 0.840, s_HLP 0.626 within 0.10 of the paper)
```

| metric (pooled over 5 splits) | paper | Octave rerun |
|---|---|---|
| gap classifier accuracy | 0.95 | 0.905 |
| object classifier accuracy | 0.85 | 0.840 |
| s_HLP | 0.70 | 0.626 |
| planning time per trial | n/a | 0.30 s |

The object accuracy matches the paper. Gap accuracy is 4.5 points lower and s_HLP is
7.4 points lower, both within the 0.10 tolerance the driver checks. The planner itself
works on unseen participants. Result: **success**, with lower human-likeness than the
paper reports.

Notes:
- Split 1 gives slightly different numbers in the two runs (gap 0.916 vs 0.913, s_HLP 0.608
  vs 0.604), even though the seed and test subjects are the same. The likely cause is the
  random state carried through the training of 5 combinations versus 1.
- Possible reasons for the gap to the paper: Octave/libsvm solvers instead of MATLAB's, and
  the re-implemented GP (fminsearch hyperparameters). The paper's random subject splits
  are not published, so the split draws also differ.
- How the D1/E1/D2/E2 columns map to the paper's "action match" (0.79) and "element match"
  (0.67) was not checked.
- Run time: 5 splits take about 3.5 h on 3 CPUs (`--cpus=3`). The path SVM dominates, at
  about 30 to 35 min per split.

Result set to `partial` at review: the whole pipeline now trains and evaluates on all 5 splits, and object accuracy matches (0.840 vs 0.85), but gap accuracy (0.905 vs 0.95) and the headline s_HLP (0.626 vs 0.70) are lower. The run uses an Octave port with a re-implemented GP instead of the authors' MATLAB code, and the paper's subject splits are unpublished.
