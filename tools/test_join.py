"""Two loopback join/leave cycles while an existing client moves. No VPS access."""
import subprocess, time, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
TAG = 'join-before' if '--baseline' in sys.argv else 'join-after'
GODOT = r'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
children = []
def launch(label, extra):
    path = ROOT / 'tests' / f'{TAG}-{label}.log'
    stream = path.open('wb')
    p = subprocess.Popen([GODOT, '--headless', '--path', str(ROOT), '--max-fps', '60', '--log-file', str(ROOT/'tests'/f'{TAG}-{label}-engine.log')] + extra, stdout=stream, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    children.append((p, stream, path))
    return p, path
def wait_text(p, path, needle):
    deadline = time.monotonic()+10
    while needle not in path.read_text(encoding='utf-8', errors='replace'):
        if p.poll() is not None or time.monotonic()>deadline: raise RuntimeError(path.read_text(encoding='utf-8', errors='replace'))
        time.sleep(.1)
try:
    server, path = launch('server', ['--','--server'])
    wait_text(server,path,'LBPLAYGROUND_READY')
    observer, path = launch('observer', ['--script','res://tests/join_client.gd'])
    wait_text(observer,path,'JOIN_OBSERVER_READY')
    time.sleep(3)
    for i in range(2):
        helper, _ = launch(f'peer{i+1}', ['--script','res://tests/join_peer.gd'])
        helper.wait(timeout=8)
        if i==0: time.sleep(2)
    code=observer.wait(timeout=15)
    print(path.read_text(encoding='utf-8'))
    raise SystemExit(code)
finally:
    for p,stream,path in children:
        if p.poll() is None: p.terminate(); p.wait(timeout=5)
        stream.close()
