"""Dependency-free structural checks. Does NOT replace opening project in Godot."""
from pathlib import Path
import sys
import wave

root = Path(__file__).resolve().parents[1]
main = (root / 'scripts' / 'main.gd').read_text(encoding='utf-8')
scene = (root / 'scenes' / 'main.tscn').read_text(encoding='utf-8')
project = (root / 'project.godot').read_text(encoding='utf-8')
checks = {
    'scene refers to script': 'res://scripts/main.gd' in scene,
    'scene is selected': 'res://scenes/main.tscn' in project,
    '30 Hz physics': 'common/physics_ticks_per_second=30' in project,
    'headless startup': 'LBPLAYGROUND_READY' in main,
    'ENet UDP': 'create_server(PORT, MAX_TOTAL_PEERS)' in main or 'create_server(PORT, MAX_CLIENTS)' in main,
    'authoritative input': 'func submit_input(' in main,
    'projectile collision': 'func _update_shells(' in main,
    'damage': 'func _damage_tank(' in main,
    'respawn': 'func _respawn(' in main,
    'win condition': 'SCORE_TO_WIN' in main,
    'timer': 'ROUND_LENGTH' in main and 'func _finish_time_limit(' in main,
    'rematch': 'func request_rematch(' in main,
    'mobile sticks': 'virtual_stick.gd' in main and (root / 'scripts' / 'virtual_stick.gd').exists(),
    'systemd unit': (root / 'deploy' / 'terrace-tanks.service').exists(),
}
for name in ('shoot', 'impact', 'boom'):
    path = root / 'assets' / 'audio' / f'{name}.wav'
    try:
        with wave.open(str(path), 'rb') as wav:
            checks[f'{name} WAV valid'] = wav.getnchannels() == 1 and wav.getsampwidth() == 2
    except (FileNotFoundError, wave.Error):
        checks[f'{name} WAV valid'] = False

for test_name, ok in checks.items():
    print(('PASS' if ok else 'FAIL') + ': ' + test_name)
if not all(checks.values()):
    sys.exit(1)
print('PASS: structural checks; run Godot editor and multiplayer smoke test separately')
