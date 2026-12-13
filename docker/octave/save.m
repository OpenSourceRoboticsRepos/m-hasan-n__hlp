## Octave shim (replication): Octave cannot save classdef objects (datatypes
## table/string, statistics Classification*/Regression* models) to .mat files.
## This shadows the builtin `save`: every variable is kept in an in-memory store
## keyed by file name (so a later `load` in the same Octave session gets the
## real objects back), and the non-object variables are also written to disk
## (so `dir()` listings and inspection of the results keep working).
function save (varargin)
  global HLP_MEMSTORE
  if (isempty (HLP_MEMSTORE))
    HLP_MEMSTORE = containers.Map ();
  endif
  fname = varargin{1};
  names = varargin(2:end);
  names = names(! strncmp (names, "-", 1));
  if (isempty (names))
    names = evalin ("caller", "who");
  endif
  s = struct ();
  plain = struct ();
  for i = 1:numel (names)
    v = evalin ("caller", names{i});
    s.(names{i}) = v;
    if (! hlp_has_object (v))
      plain.(names{i}) = v;
    endif
  endfor
  [d, b, e] = fileparts (fname);
  if (isempty (e))
    fname = [fname ".mat"];
  endif
  HLP_MEMSTORE(hlp_memkey (fname)) = s;
  if (isempty (fieldnames (plain)))
    plain.hlp_memstore_placeholder = 1;
  endif
  builtin ("save", "-v7", fname, "-struct", "plain");
endfunction

function tf = hlp_has_object (v)
  tf = isobject (v) || ! isempty (strfind (class (v), "."));
  if (! tf && iscell (v))
    tf = any (cellfun (@hlp_has_object, v(:)));
  elseif (! tf && isstruct (v))
    c = struct2cell (v);
    tf = any (cellfun (@hlp_has_object, c(:)));
  endif
endfunction
