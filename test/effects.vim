set nocompatible
set runtimepath^=.
let g:effective_vim_theme = 'fireworks'
runtime plugin/effective_vim.vim
source test/wait.vim
call setline(1, ['日本語', 'second'])
let original = getline(1, '$')
EffectiveVimDemo
call assert_equal(60, len(popup_list()))
sleep 200m
EffectiveVimDemo
call assert_equal(60, len(popup_list()))
EffectiveVimOff
sleep 120m
call assert_equal([], popup_list())
EffectiveVimOn
EffectiveVimDemo
sleep 3500m
call assert_inrange(1, 192, len(popup_list()))
let started = reltime()
while !empty(popup_list()) && reltimefloat(reltime(started)) < 25
  sleep 100m
endwhile
call assert_equal([], popup_list())
call assert_equal(original, getline(1, '$'))
for i in range(4)
  doautocmd TextChangedI
endfor
call assert_true(len(popup_list()) > 32)
EffectiveVimOn
let other = popup_create('other', {})
normal! yy
call assert_true(len(popup_list()) > 1)
EffectiveVimOff
call assert_equal([other], popup_list())
normal! dd
call assert_equal([other], popup_list())
EffectiveVimOn
EffectiveVimOn
for i in range(20)
  normal! yy
endfor
call assert_inrange(2, 193, len(popup_list()))
call WaitMs(700)
call assert_equal([other], popup_list())
call assert_equal(['second'], getline(1, '$'))
if !empty(v:errors)
  echom string(v:errors)
  cquit
endif
qa!
