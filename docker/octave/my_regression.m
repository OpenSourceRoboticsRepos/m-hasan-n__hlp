## Replication override of dev/HLP/my_regression.m: identical protocol
## (n_fold random train/test splits per output, keep the lowest-RMSE model),
## but the GP is fitted with hlp_gp_fit (MATLAB fitrgp defaults) on the
## one-hot encoded numeric design matrix instead of MATLAB fitrgp on a table.
function trained_models = my_regression(data_in,data_out,n_fold,train_ratio)
X = hlp_config_features (data_in);
n_data = size(X,1);
n_outputs = size(data_out,2);
for ind_out = 1 : n_outputs
    gprMdls = cell(n_fold,1);
    pred_rmse = zeros(n_fold,1);
    for ii = 1 : n_fold
        train_ids = randsample(1:n_data,round(train_ratio*n_data));
        test_ids = setdiff(1:n_data, train_ids);
        gprMdls{ii} = hlp_gp_fit(X(train_ids,:), data_out(train_ids,ind_out));
        pred_out = hlp_gp_predict(gprMdls{ii}, X(test_ids,:));
        test_response = data_out(test_ids,ind_out);
        ids_nan = find(isnan(pred_out));
        pred_out(ids_nan)=[];
        test_response(ids_nan)=[];
        pred_rmse(ii) = (mean((pred_out - test_response).^2))^0.5;
    end
    [~, id_min] = min(pred_rmse);
    trained_models(ind_out).mdl = gprMdls{id_min};
    trained_models(ind_out).fold_rmse = pred_rmse;
end
