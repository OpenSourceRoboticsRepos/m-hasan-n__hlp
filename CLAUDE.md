# CLAUDE.md

## What this is

HLP: "Human-like Planning for Reaching in Cluttered Environments" (Hasan et al., ICRA 2020).
Human reaching demonstrations recorded in VR (24 valid participants, two-row obstacle scenes)
are segmented with a qualitative spatio-temporal representation (gaps between objects, objects
to push/pick) and used to train decision classifiers (Gaussian-kernel SVMs for gaps, objects
and path segments; an ECOC multi-class classifier for the object-moving direction) and a GP
regression for the arm configuration at each key point. The planner (`row_based_path_planner`)
uses them to produce a high-level plan (waypoints) for a new scene, which is compared with what
the (unseen) human did.

Pure MATLAB; no build step. The VR dataset is bundled in `dataset/` (~1.4 GB). The
`segmented-demonstrations/` and `trained-models/` folders only hold READMEs: both are produced
by the pipeline.

## Run (MATLAB, upstream)

```
install_hlp                       % addpath dev/HLP dev/Utilities dev/Plotting
load_segment_demonstrations       % dataset/ -> segmented-demonstrations/sub_xx/Tyyy.mat
hlp_experiment_protocols(first_time, training_required, '80_20'|'num_subjects_effect', plot_plan)
dataset_demo                      % plotting/animation of one trial (needs a display)
```

Note: `hlp_experiment_protocols(1,1,...)` as suggested in the README cannot work: with
`first_time=1` the training examples are saved but never loaded before `HLP_Training`.
Call `save_extracted_training_data`, then `(0,1,...)` to train and `(0,0,...)` to test.

## Architecture

- `load_segment_demonstrations.m` -> `dev/HLP/row_based_data_extraction.m` (reads CSVs with
  `readtable`, finds gaps, interactions, key configurations; `spatio_temporal_segment.m`,
  `key_configurations.m`).
- `dev/HLP/save_extracted_training_data.m`: state-action examples for each model
  (`single_gap_description_MOVING`, `moving_object_description_training`,
  `moving_object_direction`, `train_path_classifier`).
- `dev/HLP/HLP_Training.m`: per subject split, `train_binary_classifier` (fitcsvm gaussian,
  5 random 80/20 folds, best fold kept), `train_multiClass_classifier` (fitcecoc),
  `my_regression` (fitrgp).
- `dev/HLP/HLP_Testing.m`: for each test trial `row_based_path_planner` then
  `hlp_classifiers_evaluation`; saves gap/object accuracy, decision accuracy
  [D1 E1 D2 E2], s_HLP similarity and planning time to `trained-models/80_20_testing_results_1_k.mat`.
- `dev/Utilities/experiments_shared_params.m`: all hyper-parameters (seed 1, 5 combinations,
  19/5 participants, excluded subjects 5 and 10).

## Docker (replication)

No MATLAB licence: the image runs the code in GNU Octave 11.1 (`gnuoctave/octave:11.1.0`)
with the Octave packages `datatypes` 1.6.3 (table, string, readtable) and `statistics` 2.1.4
(fitcsvm, fitcecoc, randsample). Upstream files are untouched; `docker/octave/` is put first
on the path and holds small shims/overrides:

- `save.m` / `load.m` / `hlp_memkey.m`: Octave cannot write classdef objects (tables, strings,
  trained models) to .mat files. `save` keeps all variables in an in-memory store keyed by file
  name and writes only the plain variables to disk; `load` returns the stored objects. So the
  whole protocol must run in ONE Octave session (that is what `hlp_demo.m` does).
- `my_regression.m`, `estimate_arm_config.m`, `hlp_gp_fit.m`, `hlp_gp_predict.m`,
  `hlp_config_features.m`: the arm-configuration GP. Octave's `fitrgp` takes ~300 s for 600
  points and would need 50 fits on ~7000 points, so a minimal port of MATLAB fitrgp defaults
  is used (squared-exponential isotropic kernel, constant basis, ML-II hyperparameters on a
  2000-point active set like MATLAB's 'sd' default for n>2000, exact prediction with all
  points); the categorical approach direction is one-hot encoded.
- `experiments_shared_params.m`: identical copy plus env `HLP_COMBINATIONS` (default 5).
- `hlp_demo.m`: driver (segmentation -> examples -> training -> testing -> summary and
  `[demo] RESULT: PASS|FAIL`, PASS = gap acc >= 0.85, object acc >= 0.75, s_HLP >= 0.60, i.e.
  within 0.10 of the paper's Table I).

```
docker build -t osrr/m-hasan-n__hlp:demo .
docker run --rm --cpus=3 --name osrr_hlp osrr/m-hasan-n__hlp:demo                       # 5 splits (paper)
docker run --rm --cpus=3 --name osrr_hlp -e HLP_COMBINATIONS=1 osrr/m-hasan-n__hlp:demo  # 1 split
```

CPU only, no GPU. Plotting (`dataset_demo`, `plot_plan`) is not part of the headless demo.
