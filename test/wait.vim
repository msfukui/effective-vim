function! WaitMs(ms) abort
  let started = reltime()
  while reltimefloat(reltime(started)) * 1000 < a:ms
    sleep 10m
  endwhile
endfunction
