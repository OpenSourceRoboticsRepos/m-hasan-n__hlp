function yp = hlp_gp_predict (mdl, Xq)
  Ks = mdl.sf^2 * exp (-hlp_sqdist (double (Xq), mdl.X) / (2*mdl.sl^2));
  yp = mdl.beta + Ks * mdl.alpha;
endfunction
