#!/bin/bash
# Makes an over-the-air update out of the current project.
#   tools/release_update.sh <build number> <version name> "<what changed>"
# Needs base/full.pck: the resources of the APK people have installed (made by tools/make_base.sh when that APK was built).
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}; B=$1; V=$2; NOTES=$3
[ -n "$B" ] && [ -n "$V" ] || { echo "usage: tools/release_update.sh <build> <version> <notes>"; exit 1; }
grep -q "const BUILD := $B " scripts/data.gd || { echo "set BUILD := $B and VERSION := \"$V\" in scripts/data.gd first"; exit 1; }
# these load before an update is switched on: a change in them would only reach new installs
for f in scripts/g.gd scripts/mats.gd scripts/boot.gd project.godot boot.tscn bus.tres; do
  git diff --quiet d858744 -- $f || { echo "$f differs from the installed app. An update can't change it, put the change somewhere else (main.gd: settle, paint.gd)."; exit 1; }
done
BASE=$(sed -n 's/^const APK := \([0-9]*\).*/\1/p' scripts/data.gd)
$GODOT --headless --path . --import >/dev/null 2>&1 || true
rm -rf update/b$B; mkdir -p update/b$B
$GODOT --headless --path . --export-patch Quest "$PWD/update/b$B/patch.pck" --patches "$PWD/base/full.pck"
python3 - "$B" "$V" "$NOTES" "$BASE" <<'P'
import sys,json,hashlib,os
b,v,notes,base=sys.argv[1:5]
f=f'update/b{b}/patch.pck';n=os.path.getsize(f);M=90*2**20
parts=[]
root='https://raw.githubusercontent.com/cheetdoug-wq/viper-district-vr/main/update'
if n<=M: names=['patch.pck']
else:  # GitHub takes files up to 100 MB
    import subprocess
    names=[os.path.basename(x) for x in subprocess.check_output([sys.executable,'tools/split_pck.py',f,f'update/b{b}',str(M)],text=True).split()]
    os.remove(f)
for x in names:
    d=open(f'update/b{b}/{x}','rb').read()
    if len(d)>95*2**20: sys.exit(f'{x} is too big for GitHub')
    parts.append({'url':f'{root}/b{b}/{x}','sha256':hashlib.sha256(d).hexdigest(),'size':len(d)})
old=json.load(open('update/version.json'))
json.dump({'version':v,'build':int(b),'base':int(base),'notes':notes,'parts':parts,'apk':old.get('apk',''),'full':old.get('full',[])},open('update/version.json','w'),indent=1)
print(f'update {v} ready, {n/2**20:.1f} MB. Commit update/ and push, and every headset picks it up.')
P
