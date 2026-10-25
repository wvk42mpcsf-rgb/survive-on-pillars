#!/usr/bin/env python3
"""Regenerates the IDS block of SOPIcons.lua from night/ICON-IDS.json (lane B's uploads).
Accepts {"name": id} or {"name": {"id": id, ...}} or {"icons": {...}}. Only approved/non-zero ids are written."""
import json, re, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', '..', 'ICON-IDS.json')
LUA = os.path.join(HERE, 'SOPIcons.lua')
if not os.path.exists(SRC):
    print('no ICON-IDS.json yet; SOPIcons keeps placeholders'); sys.exit(0)
data = json.load(open(SRC))
for k in ('icons', 'assets', 'ids'):
    if isinstance(data, dict) and isinstance(data.get(k), dict): data = data[k]
ids = {}
for name, v in data.items():
    if isinstance(v, dict):
        if str(v.get('moderation', v.get('state', 'Approved'))).lower() not in ('approved', 'ok', 'true', ''): continue
        v = v.get('id') or v.get('assetId') or v.get('rbxassetid')
    try:
        v = int(str(v).replace('rbxassetid://', ''))
    except Exception:
        continue
    if re.match(r'^[A-Za-z_][A-Za-z0-9_]*$', name) and v > 0: ids[name] = v
src = open(LUA).read()
old = re.search(r'Icons\.IDS = \{(.*?)\n\}', src, re.S).group(1)
cur = dict(re.findall(r'([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(\d+)', old))
for k in cur:
    ids.setdefault(k, int(cur[k]))
names = sorted(ids)
lines = ['Icons.IDS = {']
row = []
for n in names:
    row.append(f'{n} = {ids[n]},')
    if len(row) == 4: lines.append('\t' + ' '.join(row)); row = []
if row: lines.append('\t' + ' '.join(row))
lines.append('}')
src = re.sub(r'Icons\.IDS = \{.*?\n\}', '\n'.join(lines), src, count=1, flags=re.S)
open(LUA, 'w').write(src)
print(f'SOPIcons: {sum(1 for n in names if ids[n] > 0)} uploaded ids, {sum(1 for n in names if ids[n] == 0)} placeholders')
