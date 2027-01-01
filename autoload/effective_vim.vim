let s:show = -1
let s:particles = []
let s:timer = -1
let s:last = []
let s:combo = 0
let s:previous = []
let s:phase = 0
let s:colors = ['Gold', 'Red', 'Pink', 'Blue', 'Cyan', 'Green']
let s:rays = {}
for s:n in [8, 16, 24, 32]
  let s:rays[s:n] = []
  for s:i in range(s:n)
    let s:angle = 2 * acos(-1.0) * s:i / s:n
    call add(s:rays[s:n], [2 * cos(s:angle), sin(s:angle)])
  endfor
endfor

let s:enabled = 0
let s:matrix = 0

function! effective_vim#themes(prefix, line, pos) abort
  return filter(['matrix', 'fireworks'], 'stridx(v:val, a:prefix) == 0')
endfunction

function! effective_vim#theme(name) abort
  if index(['matrix', 'fireworks'], a:name) < 0
    echoerr 'Expected matrix or fireworks'
    return
  endif
  let g:effective_vim_theme = a:name
  if s:enabled
    call effective_vim#enable()
  else
    call s:clear()
  endif
endfunction

function! s:matrix_palette() abort
  let s:code = split('0123456789ABCDEF+<>#=', '\zs')
  if &encoding ==# 'utf-8' && strdisplaywidth('ｱ') == 1
    let s:code += split('ｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝ', '\zs')
  endif
  for i in range(5)
    let name = 'EffectiveMatrix' . i
    let fg = &t_Co >= 256 ? [195, 46, 40, 34, 22][i]
          \ : ['White', 'Green', 'Green', 'DarkGreen', 'DarkGreen'][i]
    execute 'highlight default' name 'ctermfg=' . fg 'guifg=' . ['#e0fff4','#64ff99','#00da62','#009543','#005628'][i]
    if empty(prop_type_get(name))
      call prop_type_add(name, {'highlight': name})
    endif
  endfor
endfunction

function! s:glyph() abort
  return s:code[rand() % len(s:code)]
endfunction

function! s:drop(row, col, direction, distance, delay) abort
  let speed = 60 + rand() % 57
  let size = min([a:distance, 5 + rand() % 8])
  let life = (a:distance + size) * 100 / speed + 1
  call s:particle(a:row, a:col, 0, a:direction, life, a:delay, 0, 'rain', speed)
  let p = s:particles[-1]
  let p.distance = a:distance
  let p.tail = []
  for i in range(size)
    let shade = i == 0 ? 0 : 1 + (i - 1) * 4 / (size - 1)
    call add(p.tail, {'text': s:glyph(), 'props': [{'col': 1, 'type': 'EffectiveMatrix' . shade}]})
  endfor
endfunction

function! s:rain_frame(p, cursor) abort
  let p = a:p
  let head = (p.age - 1) * p.scale / 100
  let first = max([0, head - p.distance + 1])
  let last = min([head, len(p.tail) - 1])
  if first > last
    return 0
  endif
  let row = p.row + p.dy * (head - (p.dy > 0 ? last : first))
  let cells = p.tail[first:last]
  for cell in cells
    if rand() % 4 == 0
      let cell.text = s:glyph()
    endif
    let cell.props[0].length = strlen(cell.text)
  endfor
  if p.dy > 0
    call reverse(cells)
  endif
  let mask = []
  if p.col >= a:cursor.col && p.col <= a:cursor.endcol
    let r = a:cursor.row - row + 1
    if r >= 1 && r <= len(cells)
      let mask = [[1, 1, r, r]]
    endif
  endif
  call popup_settext(p.id, cells)
  call popup_move(p.id, {'line': row, 'col': p.col})
  call popup_setoptions(p.id, {'mask': mask})
  if p.hidden
    call popup_show(p.id)
    let p.hidden = 0
  endif
  return 1
endfunction

function! s:rain(waves) abort
  let cols = range(1, &columns)
  let n = min([len(cols), &columns * 3 / 5 + 1, 180 / a:waves])
  for wave in range(a:waves)
    let available = copy(cols)
    for i in range(n)
      let col = remove(available, rand() % len(available))
      call s:drop(1, col, 1, s:bottom(), wave * 31 + (i ? rand() % 17 : 0))
    endfor
  endfor
  call s:animate()
endfunction

function! s:line_delete(pos) abort
  let win = getwininfo(win_getid())[0]
  let left = win.wincol + win.textoff
  let width = win.width - win.textoff
  let above = a:pos.row - win.winrow
  let below = win.height - above - 1
  let direction = above >= below ? -1 : 1
  let room = max([above, below]) + 1
  let n = min([96, width])
  for i in range(n)
    let col = left + i * (width - 1) / max([1, n - 1])
    let delay = i * 6 / n
    call s:particle(a:pos.row, col, 0, 0, 5, delay, 0, 'copy', 1)
    if room > 1 && i % 5 == 0
      let distance = min([room, 3 + rand() % 5])
      call s:drop(a:pos.row, col, direction, distance, delay + rand() % 3)
    endif
  endfor
endfunction

function! s:local_rain(pos, direction) abort
  let bottom = s:bottom()
  let room = a:direction > 0 ? bottom - a:pos.row + 1 : a:pos.row
  for dx in [-2, 0, 2]
    let col = s:reflect(a:pos.curscol + dx + rand() % 2, &columns)
    let distance = min([bottom, 5 + rand() % 6])
    call s:drop(a:pos.row, col, a:direction, min([distance, room]), 0)
    if room < distance
      call s:drop(a:direction > 0 ? 1 : bottom, col, a:direction, distance - room, room)
    endif
  endfor
endfunction

function! s:palette() abort
  let s:matrix = get(g:, 'effective_vim_theme', 'matrix') ==# 'matrix'
  if s:matrix
    call s:matrix_palette()
  endif
  let s:dots = &encoding ==# 'utf-8' && strdisplaywidth('●○·') == 3
        \ ? ['●', '○', '·'] : ['O', 'o', '.']
  let s:trail = &encoding ==# 'utf-8' && strdisplaywidth('◆•·') == 3
        \ ? ['◆', '•', '·'] : ['+', ':', '.']
  highlight default EffectiveMist ctermfg=DarkCyan guifg=#387b93
  highlight default EffectiveWhite cterm=bold ctermfg=White gui=bold guifg=#fffbe1
  let palette = {'Red': ['Red', '#ff4747'], 'Blue': ['LightBlue', '#8877ff'],
        \ 'Gold': ['Yellow', '#ffcf44'], 'Pink': ['Magenta', '#ff55aa'],
        \ 'Cyan': ['Cyan', '#44eeff'], 'Green': ['Green', '#77ff88']}
  for [name, colors] in items(palette)
    let fg = ' ctermfg=' . colors[0] . ' guifg=' . colors[1]
    execute 'highlight default Effective' . name . ' cterm=bold gui=bold' . fg
  endfor
  let shades = &background ==# 'light' ? [247, 249, 251, 253] : [245, 242, 239, 236]
  let fades = {'Cyan': [80, 73, 66], 'Pink': [205, 168, 132], 'Gold': [220, 179, 137]}
  for [name, colors] in items(fades)
    let levels = colors + shades
    for i in range(len(levels))
      let index = levels[i]
      if index >= 232
        let rgb = repeat([8 + 10 * (index - 232)], 3)
      else
        let rgb = map([(index - 16) / 36, (index - 16) / 6 % 6, (index - 16) % 6], 'v:val ? 55 + 40 * v:val : 0')
      endif
      let fallback = i < 3 ? 'Dark' . (name ==# 'Pink' ? 'Magenta' : name ==# 'Gold' ? 'Yellow' : 'Cyan') : 'DarkGray'
      execute 'highlight Effective' . name . 'Fade' . i . ' cterm=NONE gui=NONE ctermfg='
            \ . (&t_Co >= 256 ? string(index) : fallback) . printf(' guifg=#%02x%02x%02x', rgb[0], rgb[1], rgb[2])
    endfor
  endfor
endfunction

let s:score_timer = -1
let s:labels = {}
let s:hits = 0
let s:rank = 0
let s:awards = ['', 'NICE!', 'GREAT!!', 'AWESOME!!']

function! s:hide(name) abort
  if has_key(s:labels, a:name)
    call popup_close(remove(s:labels, a:name))
  endif
endfunction

function! s:reset_score() abort
  call timer_stop(s:score_timer)
  let s:score_timer = -1
  for name in keys(s:labels)
    call s:hide(name)
  endfor
  let s:hits = 0
  let s:rank = 0
endfunction

function! s:label(name, text, row, color) abort
  let width = strlen(a:text)
  if width > &columns || a:row > s:bottom()
    return
  endif
  let col = a:name ==# 'count' ? &columns - width + 1 : 1 + (&columns - width) / 2
  let options = {'line': a:row, 'col': col, 'highlight': 'Effective' . a:color}
  let id = get(s:labels, a:name, 0)
  if id && !empty(popup_getpos(id))
    call popup_settext(id, a:text)
    call popup_setoptions(id, options)
  else
    let s:labels[a:name] = popup_create(a:text, extend(options, {'mapping': 1, 'zindex': 15, 'wrap': 0}))
  endif
endfunction

function! s:fountains() abort
  let height = min([9, s:bottom() - 1])
  for i in range(6)
    let col = 1 + (2 * i + 1) * (&columns - 1) / 12
    for j in range(9)
      call s:particle(s:bottom(), col, (j - 4) * 0.9, -height, 14, j % 3,
            \ [2, 4, 0][i % 3], 'jet', 0.6 + (j * 7 % 5) * 0.1)
    endfor
  endfor
  call s:animate()
endfunction

let s:timeout = 1.35
let s:duration = 2.5

function! s:fade(name, text, row, color, age) abort
  if a:age >= s:duration
    call s:hide(a:name)
    return
  endif
  let suffix = a:age < 0.75 ? '' : 'Fade' . float2nr((a:age - 0.75) / 0.25)
  call s:label(a:name, a:text, a:row, a:color . suffix)
endfunction

function! s:score_tick(timer) abort
  let elapsed = reltimefloat(reltime(s:hit_time))
  let row = max([2, s:bottom() / 3])
  let idle = elapsed - s:timeout
  if idle >= s:duration || (idle >= 0 && s:hits < 5)
    call s:reset_score()
    return
  endif
  if s:hits < 5
    return
  endif
  if idle >= 0
    call s:hide('count')
    call s:fade('clear', 'ALL CLEAR', row, 'Cyan', idle)
    call s:fade('total', s:hits . ' HITS', row + 1, 'Pink', idle)
  else
    let bar = repeat('=', 8 - float2nr(elapsed * 8 / s:timeout))
    call s:label('count', printf('%3d %-8s', s:hits, bar), 1, 'Pink')
    let rank = (s:hits >= 25) + (s:hits >= 50) + (s:hits >= 100)
    if rank > s:rank
      let s:rank = rank
      let s:award_time = reltime()
      call s:fountains()
    endif
  endif
  if s:rank
    call s:fade('award', s:awards[s:rank], row + 2, 'Gold', reltimefloat(reltime(s:award_time)))
  endif
endfunction

function! s:hit() abort
  if &buftype !=# '' || reg_executing() || !get(g:, 'effective_vim_score', 1)
    return
  endif
  if s:hits && reltimefloat(reltime(s:hit_time)) >= s:timeout
    call s:reset_score()
  endif
  let s:hit_time = reltime()
  let s:hits += 1
  if s:score_timer == -1
    let s:score_timer = timer_start(50, function('s:score_tick'), {'repeat': -1})
  endif
endfunction

function! s:clear() abort
  let s:show = -1
  call s:reset_score()
  let s:previous = []
  let s:last = []
  call timer_stop(s:timer)
  let s:timer = -1
  for p in s:particles
    call popup_close(p.id)
  endfor
  let s:particles = []
endfunction

function! s:bottom() abort
  let status = &laststatus == 2 || (&laststatus == 1 && winnr('$') > 1)
  return max([1, &lines - &cmdheight - status])
endfunction

function! s:center(origin, margin, limit) abort
  return max([1 + a:margin, min([a:origin, a:limit - a:margin])])
endfunction

function! s:reflect(value, limit) abort
  if a:limit <= 1
    return 1
  endif
  let span = a:limit - 1
  return a:limit - abs(abs(a:value - 1) % (2 * span) - span)
endfunction

function! s:frame(timer) abort
  if s:show >= 0
    call s:show_frame()
  endif
  let bottom = s:bottom()
  let alive = []
  let cursor = screenpos(win_getid(), line('.'), col('.'))
  for p in s:particles
    let p.age += 1
    if p.age <= 0
      call add(alive, p)
      continue
    endif
    if p.kind ==# 'rain'
      if !empty(popup_getpos(p.id)) && s:rain_frame(p, cursor)
        call add(alive, p)
      else
        call popup_close(p.id)
      endif
      continue
    endif
    let t = 1.0 * p.age / p.life
    if p.kind ==# 'rocket'
      let row = p.row + float2nr(round(p.dy * (1.0 - t) * (1.0 - t)))
      let col = p.col
    elseif p.kind ==# 'jet'
      let row = p.row + float2nr(round(p.dy * p.scale * 4 * t * (1 - t)))
      let col = s:reflect(p.col + float2nr(round(p.dx * t * 2)), &columns)
    elseif p.kind ==# 'copy'
      let row = p.row
      let col = p.col
    elseif p.kind ==# 'pull'
      let r = (1.0 - t * t) * p.scale
      let row = s:center(p.row, float2nr(round(r)), bottom) + float2nr(round(p.dy * r))
      let col = s:center(p.col, float2nr(round(2 * r)), &columns) + float2nr(round(p.dx * r))
    elseif p.kind ==# 'key' || p.kind ==# 'core'
      let r = p.scale * t * (2.0 - t)
      let row = p.row + float2nr(round(p.dy * r + 2 * t * t))
      let col = p.col + float2nr(round(p.dx * r))
      let row = s:reflect(row, bottom)
      let col = s:reflect(col, &columns)
    elseif p.kind ==# 'spark'
      let radius = p.scale * p.age * (1.35 - 0.65 * t)
      let fall = float2nr(round(p.scale * 0.025 * p.age * p.age))
      let ry = min([float2nr(round(radius)), (bottom - 1) / 2])
      let rx = min([float2nr(round(2 * radius)), (&columns - 1) / 2])
      let row = s:center(p.row + fall, ry, bottom) + float2nr(round(p.dy * ry))
      let col = s:center(p.col, rx, &columns) + float2nr(round(p.dx * rx / 2))
    else
      let row = p.row + float2nr(round(p.dy * t))
      let col = p.col + float2nr(round(p.dx * t))
    endif
    if p.age > p.life || row < 1 || row > bottom
          \ || col < 1 || col > &columns || empty(popup_getpos(p.id))
      call popup_close(p.id)
      continue
    endif
    call popup_move(p.id, {'line': row, 'col': col})
    let stage = (p.age - 1) * 3 / p.life
    if p.kind ==# 'rocket'
      let stage = p.tint
    endif
    if stage != p.stage
      let glyph = s:dots[stage]
      let color = s:color(p.tint + p.age / 2)
      if s:matrix
        let glyph = s:glyph()
        let color = 'EffectiveMatrix' . (stage * 2)
      elseif p.kind ==# 'comet'
        let color = stage == 0 ? 'EffectiveWhite' : s:color(p.tint)
        let glyph = s:trail[stage]
      elseif p.kind ==# 'jet'
        let color = p.age == 1 ? 'EffectiveWhite' : s:color(p.tint)
        let glyph = stage == 2 ? s:dots[2] : p.dx < -1 ? '/' : p.dx > 1 ? '\' : '|'
      elseif p.kind ==# 'copy'
        let glyph = ['=', '-', '.'][stage]
        let color = ['EffectiveWhite', 'EffectiveCyan', 'EffectiveMist'][stage]
      elseif p.kind ==# 'pull'
        let glyph = [s:dots[2], s:trail[1], '*'][stage]
        let color = ['EffectivePink', 'EffectiveRed', 'EffectiveWhite'][stage]
      elseif p.kind ==# 'key' || p.kind ==# 'core'
        let color = stage == 2 ? 'EffectiveMist' : s:color(p.tint + stage)
        if stage == 0 && p.kind ==# 'core'
          let color = 'EffectiveWhite'
        endif
      elseif p.kind ==# 'trail'
        let glyph = s:trail[stage]
        let color = ['EffectiveWhite', 'EffectiveCyan', 'EffectiveMist'][stage]
      elseif p.kind ==# 'spark'
        let color = stage == 2 ? 'EffectiveGold' : s:color(p.tint)
        if p.age == 1
          let color = 'EffectiveWhite'
          let glyph = '*'
          let stage = -1
        endif
      elseif p.kind ==# 'rocket'
        let color = stage == 0 ? 'EffectiveWhite' : 'EffectiveGold'
      endif
      let p.stage = stage
      call popup_settext(p.id, glyph)
      call popup_setoptions(p.id, {'highlight': color})
    endif
    if row == cursor.row && col >= cursor.col && col <= cursor.endcol
      call popup_hide(p.id)
      let p.hidden = 1
    elseif p.hidden
      call popup_show(p.id)
      let p.hidden = 0
    endif
    call add(alive, p)
  endfor
  let s:particles = alive
  if empty(alive) && s:show < 0
    call timer_stop(s:timer)
    let s:timer = -1
  endif
endfunction

function! s:color(index) abort
  return 'Effective' . s:colors[a:index % len(s:colors)]
endfunction

function! s:particle(row, col, dx, dy, life, delay, tint, kind, scale) abort
  if len(s:particles) >= 192
    call popup_close(remove(s:particles, 0).id)
  endif
  let id = popup_create(s:dots[0], {'hidden': 1, 'wrap': 0, 'mapping': 1,
        \ 'zindex': 10, 'highlight': s:color(a:tint)})
  call add(s:particles, {'id': id, 'row': a:row, 'col': a:col,
        \ 'dx': a:dx, 'dy': a:dy, 'age': -a:delay, 'life': a:life, 'tint': a:tint,
        \ 'stage': -2, 'hidden': 1, 'kind': a:kind, 'scale': a:scale})
endfunction

function! s:burst(row, col, count, life, delay) abort
  if a:row < 1 || a:col < 1
    return
  endif
  let room = min([(s:bottom() - 1) * 2, &columns - 1])
  let scale = room / (2.8 * a:life)
  for i in range(a:count)
    let [dx, dy] = s:rays[a:count][i]
    let speed = 1.0 - (i % 2) * 0.12
    let tint = s:show >= 0 ? s:show / 4 + i / 3 : s:phase + a:delay + (i % 3 == 0)
    call s:particle(a:row, a:col, dx * speed, dy * speed,
          \ a:life - (i % 3 == 0 && a:life > 6), a:delay, tint, 'spark', scale < 1.0 ? scale : 1.0)
  endfor
endfunction

function! s:animate() abort
  if s:timer == -1
    call s:frame(-1)
    if !empty(s:particles)
      let s:timer = timer_start(40, function('s:frame'), {'repeat': -1})
    endif
  endif
endfunction

function! s:move() abort
  let pos = screenpos(win_getid(), line('.'), col('.'))
  let old = s:previous
  let s:previous = [pos.row, pos.curscol]
  if &buftype !=# '' || pumvisible() || reg_executing() || min(s:previous) < 1
        \ || old == s:previous || !get(g:, 'effective_vim_trail', 1)
    return
  endif
  if empty(old) || min(old) < 1
    return
  endif
  let dy = pos.row - old[0]
  let dx = pos.curscol - old[1]
  let distance = max([abs(dx), abs(dy)])
  let steps = min([32, distance])
  for i in range(1, steps)
    let row = pos.row - float2nr(round(1.0 * dy * i / steps))
    let col = pos.curscol - float2nr(round(1.0 * dx * i / steps))
    let drift = i % 5 == 3 ? 1 : i % 5 == 0 ? -1 : 0
    let vx = abs(dy) * 2 >= abs(dx) ? drift : 0
    let vy = vx == 0 ? drift : 0
    let age = (i - 1) * 6 / steps
    call s:particle(row, col, vx, vy, 9, -age, 0, 'trail', 1)
  endfor
  call s:animate()
endfunction

function! s:copy(pos) abort
  let first = max([line("'["), line('w0')])
  let last = min([line("']"), line('w$')])
  let block = v:event.regtype[0] ==# "\<C-V>"
  let spans = []
  for lnum in range(first, last)
    let left = block || (lnum == line("'[") && v:event.regtype ==# 'v') ? col("'[") : 1
    let right = block || (lnum == line("']") && v:event.regtype ==# 'v') ? col("']") : strlen(getline(lnum))
    let start = screenpos(win_getid(), lnum, left)
    let stop = screenpos(win_getid(), lnum, max([1, right]))
    if start.row > 0 && start.row == stop.row && stop.endcol >= start.col
      call add(spans, [start.row, start.col, stop.endcol])
    endif
  endfor
  if empty(spans)
    let spans = [[a:pos.row, a:pos.col, a:pos.col + 1]]
  endif
  let budget = max([1, 48 / len(spans)])
  for [row, left, right] in spans[:47]
    let width = right - left + 1
    let n = min([budget, width])
    for i in range(n)
      let col = left + i * (width - 1) / max([1, n - 1])
      call s:particle(row, col, 0, 0, 4, i * 5 / n, 0, 'copy', 1)
    endfor
  endfor
endfunction

function! s:typing(pos) abort
  let rapid = !empty(s:last) && reltimefloat(reltime(s:last)) < 0.35
  let s:combo = rapid ? s:combo + 1 : 1
  let s:last = reltime()
  let powered = s:combo >= 4
  let n = powered ? 32 : 16
  for i in range(n)
    let [dx, dy] = s:rays[n][i]
    let speed = (powered ? 6 : 3) + (i * 7 + s:phase) % 4
    let tint = s:phase + (powered ? i : 2 * (i % 3))
    call s:particle(a:pos.row, a:pos.curscol, dx, dy - 0.6, 7 + i % 3,
          \ 0, tint, 'key', speed)
  endfor
  for i in range(8)
    call s:particle(a:pos.row, a:pos.curscol, (i - 3.5) * 0.55, -0.35 - (i % 3) * 0.4,
          \ 7, 1, s:phase + i, 'core', 3)
  endfor
  if powered && s:combo % 4 == 0
    call s:burst(a:pos.row, a:pos.curscol, 16, 8, 6)
  endif
endfunction

function! s:effect(kind) abort
  if &buftype !=# '' || pumvisible() || reg_executing()
    return
  endif
  let pos = screenpos(win_getid(), line('.'), col('.'))
  if pos.row < 1 || pos.curscol < 1
    return
  endif
  let s:phase += 1
  if s:matrix && a:kind ==# 'delete' && v:event.regtype ==# 'V'
    call s:line_delete(pos)
  elseif s:matrix && a:kind !=# 'yank'
    call s:local_rain(pos, a:kind ==# 'delete' ? -1 : 1)
  elseif a:kind ==# 'typing'
    call s:typing(pos)
  elseif a:kind ==# 'yank'
    call s:copy(pos)
  else
    let radius = min([6, (s:bottom() - 1) / 2, (&columns - 1) / 4])
    for [dx, dy] in s:rays[24]
      call s:particle(pos.row, pos.curscol, dx, dy, 7, 0, 0, 'pull', radius)
    endfor
    call s:burst(pos.row, pos.curscol, 8, 4, 6)
  endif
  call s:animate()
endfunction

function! s:launch(row, col, delay) abort
  let height = max([0, s:bottom() - a:row])
  for i in reverse(range(4))
    call s:particle(a:row, a:col, 0, height, 8, a:delay + i, min([i, 2]), 'rocket', 1)
  endfor
  call s:burst(a:row, a:col, 32, 15, a:delay + 8)
  call s:burst(a:row, a:col, 16, 9, a:delay + 11)
endfunction

function! s:fireworks() abort
  if s:matrix
    return s:rain(1)
  endif
  let row = max([1, s:bottom() * 2 / 5])
  let col = &columns / 2
  call s:launch(max([1, s:bottom() / 2]), &columns / 4, 0)
  call s:launch(max([1, s:bottom() / 2]), &columns * 3 / 4, 4)
  call s:launch(row, col, 8)
  call s:burst(row, col, 32, 17, 21)
  call s:animate()
endfunction

function! s:pinwheel(frame, row, col) abort
  let radius = min([a:row - 1, (&columns - 1) / 4])
  for i in range(6)
    let angle = i * acos(-1.0) / 3 + a:frame * 0.22
    let r = radius * (0.12 + 0.88 * sin(a:frame * acos(-1.0) / 32))
    let x = a:col + float2nr(round(2 * r * cos(angle)))
    let y = a:row + float2nr(round(r * sin(angle)))
    call s:particle(y, x, 0, 0, 10, 0, i, 'comet', 1)
  endfor
endfunction

function! s:show_frame() abort
  let f = s:show
  let s:show += 1
  let row = max([1, (s:bottom() + 1) / 2])
  let col = (&columns + 1) / 2
  if f == 0 || f == 74 || f == 108
    call s:fountains()
  endif
  if f < 32
    call s:pinwheel(f, row, col)
  elseif f == 32
    call s:burst(row, col, 32, 16, 0)
  elseif f >= 36 && f <= 60 && f % 6 == 0
    let i = (f - 36) / 6
    let x = 1 + (2 * i + 1) * (&columns - 1) / 10
    call s:launch(max([1, row - (i % 2) * row / 3]), x, 0)
  elseif f == 77
    for x in [1, 3]
      call s:launch(row, max([1, &columns * x / 4]), 0)
    endfor
  elseif f == 91
    call s:launch(max([1, row * 2 / 3]), col, 0)
  elseif f >= 100 && f <= 116 && f % 4 == 0
    call s:burst(row, col, 24, 18, 0)
  elseif f == 117
    let s:show = -1
  endif
endfunction

function! effective_vim#demo() abort
  call s:clear()
  call s:palette()
  if s:matrix
    return s:rain(3)
  endif
  let s:show = 0
  let s:timer = timer_start(40, function('s:frame'), {'repeat': -1})
  call s:frame(s:timer)
endfunction

function! effective_vim#disable() abort
  let s:enabled = 0
  augroup EffectiveVim
    autocmd!
  augroup END
  call s:clear()
endfunction

function! effective_vim#enable() abort
  call effective_vim#disable()
  let s:enabled = 1
  call s:palette()
  let pos = screenpos(win_getid(), line('.'), col('.'))
  let s:previous = [pos.row, pos.curscol]
  augroup EffectiveVim
    autocmd ColorScheme * call <SID>palette()
    autocmd CursorMoved,CursorMovedI * call <SID>move()
    if !s:matrix
      autocmd InsertCharPre * call <SID>hit()
    endif
    autocmd TextChangedI * call <SID>effect('typing')
    autocmd TextYankPost * call <SID>effect(v:event.operator ==# 'y' ? 'yank' : 'delete')
    autocmd BufWritePost * call <SID>fireworks()
    autocmd BufLeave,WinLeave,TabLeave,VimResized,CmdwinEnter * call <SID>clear()
  augroup END
endfunction
