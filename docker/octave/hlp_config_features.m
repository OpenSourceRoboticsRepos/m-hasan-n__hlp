## Numeric design matrix for the arm-configuration GP regression: the table
## [current_config(2) dist_feat(2) dir_feat(string)] with the categorical
## approach direction one-hot encoded (MATLAB fitrgp dummy-encodes
## categorical table predictors internally).
function X = hlp_config_features (data_in)
  num = table2array (data_in(:,1:4));
  d = table2cell (data_in(:,5));
  d = cellfun (@(s) char (s), d, "UniformOutput", false);
  cats = {"FF","FR","RR","BR","BB","BL","LL","FL"};
  oh = zeros (rows (num), numel (cats));
  for k = 1:numel (cats)
    oh(:,k) = strcmp (d(:), cats{k});
  endfor
  X = [num oh];
endfunction
