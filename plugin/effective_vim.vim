if exists('g:loaded_effective_vim') || !has('popupwin') || !has('timers') || !exists('*screenpos') || !exists('*reltimefloat')
  finish
endif
let g:loaded_effective_vim = 1

command! EffectiveVimOn call effective_vim#enable()
command! EffectiveVimOff call effective_vim#disable()
command! EffectiveVimDemo call effective_vim#demo()

if get(g:, 'effective_vim_enabled', 1)
  EffectiveVimOn
endif

command! -nargs=1 -complete=customlist,effective_vim#themes EffectiveVimTheme call effective_vim#theme(<q-args>)
