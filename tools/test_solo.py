"""Real loopback solo test, five minutes by default. No VPS access."""
import argparse
import json
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--godot', default=r'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe')
parser.add_argument('--seconds', type=int, default=300)
args = parser.parse_args()
if args.seconds < 16:
    parser.error('--seconds must be at least 16')
processes = []
streams = []
def launch(name, extra):
    output = ROOT / 'tests' / (name + '.log')
    stream = output.open('w', encoding='utf-8')
    streams.append(stream)
    command = [args.godot, '--headless', '--path', str(ROOT), '--max-fps', '60', '--log-file', str(ROOT / 'tests' / (name + '-engine.log'))] + extra
    proc = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=stream, stderr=subprocess.STDOUT, cwd=ROOT)
    processes.append(proc)
    return proc, output

def unexpected(text):
    return [line for line in text.splitlines() if ('SCRIPT ERROR' in line or line.startswith(('ERROR:', 'WARNING:'))) and line != 'ERROR: Failed to read the root certificate store.']

try:
    server, server_log = launch('solo-server', ['--quit-after', str((args.seconds + 30) * 120), '--', '--server'])
    deadline = time.monotonic() + 10
    while 'LBPLAYGROUND_READY' not in server_log.read_text(encoding='utf-8'):
        if server.poll() is not None or time.monotonic() > deadline:
            raise RuntimeError('server not ready: ' + server_log.read_text(encoding='utf-8'))
        time.sleep(0.1)
    client, client_log = launch('solo-client', ['--script', 'res://tests/solo_client.gd', '--', f'--seconds={args.seconds}'])
    code = client.wait(timeout=args.seconds + 30)
    time.sleep(0.3)
    client_text = client_log.read_text(encoding='utf-8')
    server_text = server_log.read_text(encoding='utf-8')
    errors = unexpected(client_text) + unexpected(server_text)
    passed = code == 0 and 'failures=[]' in client_text and 'SOLO_TEST' in client_text and not errors
    report = {'passed': passed, 'requested_seconds': args.seconds, 'baseline_commit': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(), 'client_exit': code, 'unexpected_errors': errors, 'client_log': client_text, 'server_log': server_text}
    (ROOT / 'tests' / 'solo-result.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    print(client_text)
    print(server_text)
    raise SystemExit(0 if passed else 1)
finally:
    for proc in processes:
        if proc.poll() is None:
            proc.terminate()
            proc.wait(timeout=5)
    for stream in streams:
        stream.close()
