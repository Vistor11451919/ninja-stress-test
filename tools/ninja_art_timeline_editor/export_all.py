"""将 ninja_arts.json 导出为 .tres 文件到 Godot 项目"""
import json, os, sys
sys.stdout.reconfigure(encoding='utf-8')
from tres_exporter import export_ninja_art, export_timeline

script_dir = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(script_dir, 'ninja_arts.json'), 'r', encoding='utf-8') as f:
    data = json.load(f)

gamedir = os.path.join(script_dir, '..', '..')
base_dir = os.path.join(gamedir, 'data', 'ninja_arts')
tldir = os.path.join(base_dir, 'timelines')
os.makedirs(tldir, exist_ok=True)

for art in data['arts']:
    aid = art['art_id']
    apath = os.path.join(base_dir, f'{aid}.tres')
    with open(apath, 'w', encoding='utf-8') as f:
        f.write(export_ninja_art(art))
    tpath = os.path.join(tldir, f'{aid}_timeline.tres')
    with open(tpath, 'w', encoding='utf-8') as f:
        f.write(export_timeline(art))
    print(f'OK {aid}.tres')

print(f'Done. {len(data["arts"])} arts -> {base_dir}')
