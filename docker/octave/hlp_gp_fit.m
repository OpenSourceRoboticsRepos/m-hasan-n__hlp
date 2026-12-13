## Minimal port of MATLAB fitrgp defaults (replication shim, see CLAUDE.md):
## squared-exponential isotropic kernel, constant basis (GLS estimate of beta),
## Gaussian noise, hyperparameters by maximising the exact marginal likelihood.
## Like MATLAB's default for n > 2000 (FitMethod 'sd', ActiveSetSize 2000) the
## hyperparameters are estimated on a random active set of at most 2000 points;
## prediction is exact GP prediction with all training points (MATLAB
## PredictMethod 'exact' for n <= 10000).
## Octave's statistics RegressionGP gives the same model but was far too slow
## here (~300 s for 600 points; the HLP protocol needs 50 fits of ~7000 points).
function mdl = hlp_gp_fit (X, y, active_size)
  if (nargin < 3)
    active_size = 2000;
  endif
  X = double (X); y = double (y(:));
  n = rows (X);
  if (n > active_size)
    idx = randperm (n, active_size);
  else
    idx = 1:n;
  endif
  Xa = X(idx,:); ya = y(idx);
  sy = std (y);
  if (sy == 0) sy = 1; endif
  sig_lb = 1e-2 * sy;
  ## MATLAB initial values: KernelParameters = [mean(std(X)); std(y)/sqrt(2)],
  ## Sigma = std(y)/sqrt(2)
  sl0 = mean (std (X)); if (sl0 <= 0) sl0 = 1; endif
  u0 = [log(sl0); log(sy/sqrt(2)); log(max(sy/sqrt(2) - sig_lb, 1e-6))];
  D2 = hlp_sqdist (Xa, Xa);
  f = @(u) gp_nll (u, D2, ya, sig_lb);
  opts = optimset ("MaxFunEvals", 600, "MaxIter", 400, "TolX", 1e-4, "TolFun", 1e-6, "Display", "off");
  u = fminsearch (f, u0, opts);
  mdl.sl = exp (u(1)); mdl.sf = exp (u(2)); mdl.sigma = sig_lb + exp (u(3));
  ## exact posterior with all training points
  K = mdl.sf^2 * exp (-hlp_sqdist (X, X) / (2*mdl.sl^2)) + mdl.sigma^2 * eye (n);
  L = chol (K, "lower");
  o = ones (n, 1);
  Ki_y = L' \ (L \ y); Ki_1 = L' \ (L \ o);
  mdl.beta = (o' * Ki_y) / (o' * Ki_1);
  mdl.alpha = L' \ (L \ (y - mdl.beta));
  mdl.X = X;
  mdl.nll = f (u);
endfunction

function nll = gp_nll (u, D2, y, sig_lb)
  sl = exp (u(1)); sf = exp (u(2)); sn = sig_lb + exp (u(3));
  n = numel (y);
  K = sf^2 * exp (-D2 / (2*sl^2)) + sn^2 * eye (n);
  [L, p] = chol (K, "lower");
  if (p != 0)
    nll = Inf; return;
  endif
  o = ones (n, 1);
  Ki_y = L' \ (L \ y); Ki_1 = L' \ (L \ o);
  beta = (o' * Ki_y) / (o' * Ki_1);
  r = y - beta;
  a = L \ r;
  nll = 0.5 * (a' * a) + sum (log (diag (L))) + 0.5 * n * log (2*pi);
endfunction
