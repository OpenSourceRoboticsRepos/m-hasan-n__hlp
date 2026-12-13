function D2 = hlp_sqdist (A, B)
  D2 = max (sum (A.^2, 2) + sum (B.^2, 2)' - 2 * A * B', 0);
endfunction
