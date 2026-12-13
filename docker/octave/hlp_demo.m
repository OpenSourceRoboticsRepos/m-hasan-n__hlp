## HLP replication driver (Octave): the full ICRA 2020 experiment protocol
##  1. load_segment_demonstrations  (segment the bundled VR demonstrations)
##  2. save_extracted_training_data (state-action training examples)
##  3. HLP_Training  '80_20'  (5 random 19/5 participant splits)
##  4. HLP_Testing   '80_20'  (plan every test trial, compare with the human)
## hlp_experiment_protocols(1,1,...) as given in the README does not work even
## in MATLAB (with first_time=1 the extracted examples are saved but not loaded
## before training), so the steps are called as the function intends.
1;
pkg load datatypes statistics
warning ("off", "all");
more off
root = "/opt/hlp";
cd (root);
install_hlp;
addpath ("/opt/hlp/docker/octave");   # replication overrides take precedence
sp = experiments_shared_params ();
printf ("[demo] Octave %s, datatypes %s, statistics %s; %d subject combinations\n", ...
        version (), ver ("datatypes").Version, ver ("statistics").Version, sp.num_train_combinations);
t0 = tic;
printf ("[demo] step 1: segmenting demonstrations of %d participants ...\n", sp.N_subjects); fflush (stdout);
load_segment_demonstrations ();
nseg = 0;
for s = sp.valid_subject_ids
  nseg += numel (dir (fullfile (root, "segmented-demonstrations", sprintf ("sub_%02d", s), "T*.mat")));
endfor
printf ("[demo]   %d segmented demonstrations (%.0f s)\n", nseg, toc (t0)); fflush (stdout);
printf ("[demo] step 2: extracting training examples ...\n"); fflush (stdout);
save_extracted_training_data (sp);
load (fullfile (root, "segmented-demonstrations", "all_training_examples"));
printf ("[demo]   gap examples %d, object examples %d, object-direction %d, config %d, path %d (%.0f s)\n", ...
        rows (navi_examples), rows (object_features), rows (neighbor_space_features), ...
        rows (current_config), rows (all_path_examples), toc (t0)); fflush (stdout);
tm = fullfile (root, "trained-models");
printf ("[demo] step 3: training classifiers/regressors (80_20) ...\n"); fflush (stdout);
hlp_experiment_protocols (0, 1, "80_20", 0);
printf ("[demo]   trained (%.0f s)\n", toc (t0)); fflush (stdout);
printf ("[demo] step 4: testing HLP planner on unseen participants ...\n"); fflush (stdout);
hlp_experiment_protocols (0, 0, "80_20", 0);
printf ("[demo]   tested (%.0f s)\n", toc (t0)); fflush (stdout);
## Results: HLP_Testing accumulates its arrays over combinations, so file k
## holds the pooled result of combinations 1..k; per-combination values are
## printed together with the pooled final one.
printf ("\n[demo] combination  test_subjects  gap_acc  obj_acc  D1     E1     D2     E2     s_HLP  plan_time[s]\n");
for k = 1:sp.num_train_combinations
  r = load (fullfile (tm, sprintf ("80_20_testing_results_1_%d.mat", k)));
  g = load (fullfile (tm, sprintf ("80_20_gap_classifier_1_%d", k)), "subject_train_ids");
  test_ids = setdiff (sp.valid_subject_ids, g.subject_train_ids);
  printf ("[demo] %d (pooled 1..%d)  %-14s %.3f    %.3f    %.3f  %.3f  %.3f  %.3f  %.3f  %.3f\n", k, k, ...
          mat2str (test_ids), r.gap_acc, r.obj_acc, r.trial_decision_acc, r.mean_hlp_metric, r.mean_planning_time);
endfor
printf ("[demo] paper (Table I, 5 folds): gap_acc 0.95, obj_acc 0.85, s_HLP 0.70 (action match 0.79, element match 0.67)\n");
ok = isfinite (r.gap_acc) && isfinite (r.obj_acc) && isfinite (r.mean_hlp_metric) ...
     && r.gap_acc >= 0.85 && r.obj_acc >= 0.75 && r.mean_hlp_metric >= 0.60;
printf ("[demo] total time %.0f s\n", toc (t0));
if (ok)
  printf ("[demo] RESULT: PASS (gap %.3f, object %.3f, s_HLP %.3f within 0.10 of the paper)\n", r.gap_acc, r.obj_acc, r.mean_hlp_metric);
else
  printf ("[demo] RESULT: FAIL\n");
endif
