set nocompatible runtimepath^=. lines=14 columns=40 laststatus=2 cmdheight=2 nowrap
let g:effective_vim_theme = 'fireworks'
runtime plugin/effective_vim.vim
source test/wait.vim
let height = &lines - &cmdheight - 1
call setline(1, repeat([repeat('x', &columns)], height))
execute "resize " . height
set scrolloff=0
for row in [1, height]
  for col in [1, &columns]
    EffectiveVimOn
    normal! ggzt
    call cursor(row, col)
    redraw!
    let pos = screenpos(win_getid(), row, col)
    call assert_equal([row, col], [pos.row, pos.col])
    doautocmd TextChangedI
    let colors = map(filter(popup_list(), 'popup_getpos(v:val).visible'), 'getwinvar(v:val, "&wincolor")')
    call assert_equal(3, len(uniq(sort(colors))), string(colors))
    call WaitMs(180)
    let points = map(popup_list(), 'popup_getpos(v:val)')
    call assert_equal(24, len(points))
    for point in points
      call assert_inrange(1, height, point.line)
      call assert_inrange(1, &columns, point.col)
    endfor
  endfor
endfor
EffectiveVimTheme matrix
normal! ggdd
call WaitMs(240)
let points = map(popup_list(), 'popup_getpos(v:val)')
call filter(points, 'v:val.visible')
call assert_true(len(points) > 10)
call assert_true(max(map(copy(points), 'v:val.col')) > &columns / 2)
for point in points
  call assert_true(point.line + point.height - 1 <= 7)
endfor
call WaitMs(1300)
call assert_equal([], popup_list())
normal! Gdd
call WaitMs(240)
let points = map(popup_list(), 'popup_getpos(v:val)')
call filter(points, 'v:val.visible')
call assert_true(len(points) > 10)
for point in points
  call assert_true(point.line >= height - 7)
endfor
EffectiveVimOff
if !empty(v:errors)
  echom string(v:errors)
  cquit
endif
qa!
