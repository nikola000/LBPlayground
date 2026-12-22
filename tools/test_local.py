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
    server = launch('server', ['--quit-after', '3600', '--', '--server'])
    deadline = time.monotonic() + 10
    while 'LBPLAYGROUND_READY' not in (root / 'tests' / 'server.log').read_text(encoding='utf-8'):
        if server.poll() is not None or time.monotonic() > deadline:
            raise RuntimeError('server not ready; inspect tests/server.log')
        time.sleep(0.1)
    first = launch('client1', ['--script', 'res://tests/local_client.gd', '--', '--keyboard'])
    time.sleep(3)
    # client2 simulates 4G: 120 ms +/- 40 ms latency and 3% snapshot loss (Sprint 04 P5 interp buffer).
    second = launch('client2', ['--script', 'res://tests/local_client.gd', '--', '--sim-lag=120,40,3'])
    codes = [p.wait(timeout=25) for p in [first, second]]
    for log in logs: log.flush()
    outputs = [(root / 'tests' / (name + '.log')).read_text(encoding='utf-8') for name in ['client1', 'client2']]
    for output in outputs: print(output)
    server_output = (root / 'tests' / 'server.log').read_text(encoding='utf-8')
    unexpected = [line for output in outputs + [server_output] for line in output.splitlines() if ('SCRIPT ERROR' in line or line.startswith(('ERROR:', 'WARNING:'))) and line != 'ERROR: Failed to read the root certificate store.']
    if unexpected: print('UNEXPECTED:', unexpected)
    sys.exit(0 if all(c == 0 for c in codes) and all('failures=[]' in o for o in outputs) and not unexpected else 1)
finally:
    for process in processes:
        if process.poll() is None:
            process.terminate()
            process.wait(timeout=5)
    for log in logs: log.close()
    print((root / 'tests' / 'server.log').read_text(encoding='utf-8'))
