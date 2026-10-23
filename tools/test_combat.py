"""Real loopback combat acceptance; never connects to the VPS.
Controlled server-owned spawns, production combat rules. Last five matches use
10% application-level intent loss and 40-120ms queued intent delay, not OS shaping.
"""
import argparse, hashlib, json, subprocess, time, sys
from datetime import datetime, timezone
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser()
parser.add_argument('--matches',type=int,default=10)
parser.add_argument('--impaired-all',action='store_true')
parser.add_argument('--simultaneous-leave',action='store_true',help='Close both client sessions together after final reliable acknowledgements')
parser.add_argument('--snapshot-loss',action='store_true',help='Discard every ordinary snapshot in test clients; duplicate/replay reliable states')
parser.add_argument('--godot',default=r'C:\Program Files\Godot\Godot_v4.7.2-stable_win64.exe')
args=parser.parse_args()
if not 1<=args.matches<=10: parser.error('--matches must be 1..10')
children=[]; samples=[]; error=None
run_dir=ROOT/'build/combat-tests'/datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
run_dir.mkdir(parents=True,exist_ok=False)
result_path=run_dir/'server-result.json'
print('Combat output:',run_dir,flush=True)
def read(path): return path.read_text(encoding='utf-8',errors='replace') if path.exists() else ''
def launch(label,extra):
    log=run_dir/f'{label}-engine.log'
    log.write_text('',encoding='utf-8')
    stream=(run_dir/f'{label}.log').open('wb')
    p=subprocess.Popen([args.godot,'--headless','--path',str(ROOT),'--max-fps','60','--log-file',str(log)]+extra,stdin=subprocess.DEVNULL,stdout=stream,stderr=subprocess.STDOUT,creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
    children.append((p,stream,log)); return p,log
def sample(pid):
    if sys.platform!='win32': return None
    command=f'Get-Process -Id {pid} | Select-Object Id,CPU,WorkingSet64,PeakWorkingSet64 | ConvertTo-Json -Compress'
    p=subprocess.run(['powershell','-NoProfile','-Command',command],capture_output=True,text=True,timeout=5)
    return json.loads(p.stdout) if p.returncode==0 and p.stdout.strip() else None
try:
    flags=['--matches='+str(args.matches),'--result-file='+str(result_path)]+(['--impaired-all'] if args.impaired_all else [])
    server,server_log=launch('server',['--script','res://tests/combat_server.gd','--','--server']+flags)
    deadline=time.monotonic()+10
    while 'LBPLAYGROUND_READY' not in read(server_log):
        if server.poll() is not None or time.monotonic()>deadline: raise RuntimeError('server startup failed: '+read(server_log))
        time.sleep(.1)
    client_flags=(['--snapshot-loss'] if args.snapshot_loss else [])+(['--simultaneous-leave'] if args.simultaneous_leave else [])
    clients=[launch(f'client{i}',['--script','res://tests/combat_client.gd']+(['--']+client_flags if client_flags else []))[0] for i in (1,2)]
    start=time.monotonic(); deadline=start+620; next_sample=0; shown=set()
    while any(p.poll() is None for p in [server]+clients):
        for line in read(server_log).splitlines():
            if line.startswith(('COMBAT_ROUND_AUDIT','COMBAT_NETWORK')) and line not in shown:
                print(line,flush=True); shown.add(line)
        if time.monotonic()>deadline: raise TimeoutError('combat acceptance timed out')
        if any(p.poll() not in (None,0) for p in clients): raise RuntimeError('combat client failed; inspect client engine logs')
        if server.poll() not in (None,0): raise RuntimeError('combat server failed; inspect server engine log')
        if time.monotonic()-start>=next_sample and server.poll() is None:
            info=sample(server.pid)
            if info: info['elapsed_seconds']=round(time.monotonic()-start,3); samples.append(info)
            next_sample+=15
        time.sleep(.2)
except Exception as exc:
    error=str(exc)
finally:
    for p,stream,log in children:
        if p.poll() is None: p.terminate(); p.wait(timeout=5)
        stream.close()
outputs=[read(path) for _,_,path in children]
errors=[line for output in outputs for line in output.splitlines() if ('SCRIPT ERROR' in line or line.startswith(('ERROR:','WARNING:'))) and line!='ERROR: Failed to read the root certificate store.']
codes=[p.returncode for p,_,_ in children]
server_result=json.loads(result_path.read_text()) if result_path.exists() else {}
passed=not error and len(codes)==3 and all(code==0 for code in codes) and not errors and server_result.get('matches')==args.matches and not server_result.get('failures')
report={'passed':passed,'output_directory':str(run_dir),'requested_matches':args.matches,'impaired_all':args.impaired_all,'snapshot_loss':args.snapshot_loss,'simultaneous_leave':args.simultaneous_leave,'harness_error':error,'source_commit':subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT,text=True).strip(),'main_sha256':hashlib.sha256((ROOT/'scripts/main.gd').read_bytes()).hexdigest(),'exit_codes':codes,'unexpected_errors':errors,'server':server_result,'resource_samples':samples}
(run_dir/'result.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
(ROOT/'tests/combat-network-result.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
for output in outputs[1:]:
    print('\n'.join(line for line in output.splitlines() if line.startswith(('COMBAT_CLIENT matches=','LIFECYCLE_DELIVERY','SCRIPT ERROR','ERROR:'))))
print('COMBAT_ACCEPTANCE passed=',passed,'harness_error=',error,'errors=',errors,flush=True)
raise SystemExit(0 if passed else 1)
