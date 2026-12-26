#!/bin/bash
# Makes an over-the-air update out of the current project.
#   tools/release_update.sh <build number> <version name> "<what changed>"
# Needs base/full.pck: the resources of the APK people have installed (made by tools/make_base.sh when that APK was built).
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}; B=$1; V=$2; NOTES=$3
[ -n "$B" ] && [ -n "$V" ] || { echo "usage: tools/release_update.sh <build> <version> <notes>"; exit 1; }
grep -q "const BUILD := $B " scripts/data.gd || { echo "set BUILD := $B and VERSION := \"$V\" in scripts/data.gd first"; exit 1; }
BASE=$(sed -n 's/^const APK := \([0-9]*\).*/\1/p' scripts/data.gd)
$GODOT --headless --path . --import >/dev/null 2>&1 || true
rm -rf update/b$B; mkdir -p update/b$B
$GODOT --headless --path . --export-patch Quest "$PWD/update/b$B/patch.pck" --patches "$PWD/base/full.pck"
python3 - "$B" "$V" "$NOTES" "$BASE" <<'P'
import sys,json,hashlib,os
b,v,notes,base=sys.argv[1:5]
f=f'update/b{b}/patch.pck';n=os.path.getsize(f)
if n>95*2**20: sys.exit(f'patch is {n>>20} MB, more than one GitHub file may hold. Build a new APK instead.')
root='https://raw.githubusercontent.com/cheetdoug-wq/viper-district-vr/main/update'
json.dump({'version':v,'build':int(b),'base':int(base),'notes':notes,'parts':[{'url':f'{root}/b{b}/patch.pck','sha256':hashlib.sha256(open(f,'rb').read()).hexdigest(),'size':n}],'apk':json.load(open('update/version.json')).get('apk','')},open('update/version.json','w'),indent=1)
print(f'update {v} ready, {n/2**20:.1f} MB. Commit update/ and push, and every headset picks it up.')
P
