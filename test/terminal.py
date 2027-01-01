import errno
import os
import pty
import select
import subprocess
import tempfile
import time


def read_for(seconds):
    end = time.monotonic() + seconds
    data = bytearray()
    while time.monotonic() < end and select.select([master], [], [], max(0, end - time.monotonic()))[0]:
        chunk = os.read(master, 8192)
        if not chunk:
            break
        data.extend(chunk)
    return bytes(data)


with tempfile.NamedTemporaryFile() as sample:
    path = sample.name
    master, slave = pty.openpty()
    env = dict(os.environ, TERM='xterm-256color')
    with subprocess.Popen(['vim', '-Nu', 'NONE', '-i', 'NONE', '-n',
                           '-c', 'set rtp^=.', '-c', "let g:effective_vim_theme = 'fireworks'",
                           '-c', 'runtime plugin/effective_vim.vim', path],
                          stdin=slave, stdout=slave, stderr=slave, env=env) as vim:
        os.close(slave)
        try:
            read_for(0.5)
            os.write(master, 'i日本語abcdefghi'.encode())
            typing = read_for(0.4)
            assert all(dot.encode() in typing for dot in '●○·'), typing
            os.write(master, b'\x1b')
            read_for(0.8)
            os.write(master, b'0')
            movement = read_for(0.6)
            assert all(dot.encode() in movement for dot in '◆•·'), movement
            assert b'*' not in movement and '●'.encode() not in movement
            os.write(master, b'yy')
            copying = read_for(0.6)
            assert b'=' in copying and b'*' not in copying, copying
            os.write(master, b'dd')
            deleting = read_for(0.7)
            assert b'*' in deleting and '•'.encode() in deleting, deleting
            os.write(master, b'u')
            read_for(0.4)
            os.write(master, b':w\r')
            saving = read_for(2.8)
            assert b"*" in saving and all(dot.encode() in saving for dot in '●○·'), saving
            os.write(master, b':EffectiveVimTheme matrix\r:w\r')
            rain = read_for(3.0)
            assert any(chr(i).encode() in rain for i in range(0xff71, 0xff9e)), rain
            assert b'38;5;46m' in rain and b'38;5;22m' in rain, rain
            os.write(master, b':q\r')
            try:
                read_for(5)
            except OSError as exc:
                if exc.errno != errno.EIO:
                    raise
            assert vim.wait(timeout=2) == 0
            with open(path, encoding='utf8') as file:
                assert file.read() == '日本語abcdefghi\n'
        finally:
            if vim.poll() is None:
                vim.kill()
            os.close(master)
