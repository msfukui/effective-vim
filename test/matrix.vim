set nocompatible
set runtimepath^=.
runtime plugin/effective_vim.vim
source test/wait.vim
call setline(1, ['日本語', 'second'])
let original = getline(1, '$')
let other = popup_create('other', {})
doautocmd TextChangedI
call assert_true(len(popup_list()) > 1)
EffectiveVimOn
normal! yy
call assert_true(len(popup_list()) > 1)
EffectiveVimOn
call cursor(1, 7)
doautocmd CursorMoved
call assert_true(len(popup_list()) > 1)
EffectiveVimOn
doautocmd BufWritePost
call WaitMs(400)
let drops = filter(popup_list(), 'v:val != other')
call assert_true(len(drops) > &columns / 2)
let tall = filter(copy(drops), 'popup_getpos(v:val).height > 2')
call assert_false(empty(tall))
for id in tall
  let buf = winbufnr(id)
  let height = len(getbufline(buf, 1, '$'))
  call assert_equal('EffectiveMatrix0', prop_list(height, {'bufnr': buf})[0].type)
  call assert_notequal('EffectiveMatrix0', prop_list(1, {'bufnr': buf})[0].type)
endfor
EffectiveVimDemo
call assert_true(len(popup_list()) > len(drops))
EffectiveVimTheme fireworks
call assert_equal([other], popup_list())
EffectiveVimDemo
call assert_equal(61, len(popup_list()))
EffectiveVimTheme matrix
call assert_equal([other], popup_list())
EffectiveVimDemo
EffectiveVimOff
sleep 100m
call assert_equal([other], popup_list())
call assert_equal(original, getline(1, '$'))
if !empty(v:errors)
  echom string(v:errors)
  cquit
endif
qa!
