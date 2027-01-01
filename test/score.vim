set nocompatible runtimepath^=.
let g:effective_vim_theme = 'fireworks'
runtime plugin/effective_vim.vim

function! Labels() abort
  return map(popup_list(), 'getbufline(winbufnr(v:val), 1)[0]')
endfunction

for [hits, award] in [[25, 'NICE!'], [25, 'GREAT!!'], [50, 'AWESOME!!'], [59, '']]
  call feedkeys("A" . repeat('a', hits) . "\<Esc>", 'xt')
  sleep 140m
  call assert_equal(-1, index(Labels(), 'ALL CLEAR'))
  if !empty(award)
    call assert_true(index(Labels(), award) >= 0)
  endif
endfor
call assert_equal(159, strlen(getline(1)))
sleep 1400m
call assert_true(index(Labels(), 'ALL CLEAR') >= 0)
call assert_true(index(Labels(), '159 HITS') >= 0)
sleep 1100m
call assert_equal(['159 HITS', 'ALL CLEAR'], sort(Labels()))
for id in popup_list()
  call assert_match('Fade', getwinvar(id, '&wincolor'))
endfor
sleep 1500m
call assert_equal([], popup_list())
call feedkeys("Aabcde\<Esc>", 'xt')
sleep 100m
EffectiveVimOff
sleep 120m
call assert_equal([], popup_list())
if !empty(v:errors)
  echom string(v:errors)
  cquit
endif
qa!
