"""Real loopback ENet test. Never connects to the VPS."""
import subprocess, sys, time
from pathlib import Path
root = Path(__file__).resolve().parents[1]
godot = sys.argv[1] if len(sys.argv) > 1 else r'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
base = [godot, '--headless', '--path', str(root)]
processes = []
logs = []
def launch(name, args):
    log = open(root / 'tests' / (name + '.log'), 'w', encoding='utf-8')
    logs.append(log)
    process = subprocess.Popen(base + ['--log-file', str(root / 'tests' / (name + '-engine.log'))] + args, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT)
    processes.append(process)
    return process
try:
    server = launch('server', ['--quit-after', '1800', '--', '--server'])
    time.sleep(2)
    if server.poll() is not None:
        raise RuntimeError('server exited before clients started; inspect tests/server.log')
    first = launch('client1', ['--script', 'res://tests/local_client.gd', '--', '--keyboard'])
    time.sleep(3)
    second = launch('client2', ['--script', 'res://tests/local_client.gd'])
    codes = [p.wait(timeout=25) for p in [first, second]]
    for log in logs: log.flush()
    outputs = [(root / 'tests' / (name + '.log')).read_text(encoding='utf-8') for name in ['client1', 'client2']]
    for output in outputs: print(output)
    sys.exit(0 if all(c == 0 for c in codes) and all('failures=[]' in o and 'SCRIPT ERROR' not in o for o in outputs) else 1)
finally:
    for process in processes:
        if process.poll() is None:
            process.terminate()
            process.wait(timeout=5)
    for log in logs: log.close()
    print((root / 'tests' / 'server.log').read_text(encoding='utf-8'))
