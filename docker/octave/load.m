## Octave shim (replication): counterpart of save.m: return the variables
## kept in the in-memory store when the file was written in this session,
## otherwise fall back to the builtin load.
function varargout = load (varargin)
  global HLP_MEMSTORE
  fname = varargin{1};
  names = varargin(2:end);
  names = names(! strncmp (names, "-", 1));
  key = hlp_memkey (fname);
  if (! isempty (HLP_MEMSTORE) && isKey (HLP_MEMSTORE, key))
    s = HLP_MEMSTORE(key);
    if (! isempty (names))
      s2 = struct ();
      for i = 1:numel (names)
        if (isfield (s, names{i}))
          s2.(names{i}) = s.(names{i});
        endif
      endfor
      s = s2;
    endif
  else
    s = builtin ("load", varargin{:});
  endif
  if (nargout > 0)
    varargout{1} = s;
  else
    f = fieldnames (s);
    for i = 1:numel (f)
      assignin ("caller", f{i}, s.(f{i}));
    endfor
  endif
endfunction
