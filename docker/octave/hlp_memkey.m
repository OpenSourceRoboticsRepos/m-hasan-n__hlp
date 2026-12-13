## key of the in-memory .mat store: absolute path without the .mat extension
function key = hlp_memkey (fname)
  [d, b, e] = fileparts (fname);
  if (! strcmp (e, ".mat"))
    b = [b e];
  endif
  key = make_absolute_filename (fullfile (d, b));
endfunction
