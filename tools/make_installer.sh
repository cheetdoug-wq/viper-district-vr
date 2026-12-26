#!/bin/bash
# Makes the small APK that lives in this repository (ViperDistrictVR.apk) and downloads the game on its first start.
#   tools/make_installer.sh <version code> <version name> [Quest|Emu] [out.apk]
# Only needed again when the engine, a permission, installer/ or project.godot changes. Game updates never need it.
# Signing: GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD, with the key every earlier version was signed with.
set -e
cd "$(dirname "$0")/.."; HERE=$PWD; GODOT=${GODOT:-godot}; CODE=$1; NAME=$2; PRE=${3:-Quest}; OUT=${4:-$HERE/ViperDistrictVR.apk}
[ -n "$CODE" ] && [ -n "$NAME" ] || { echo "usage: tools/make_installer.sh <version code> <version name>"; exit 1; }
T=$(mktemp -d); echo "building in $T"
cp -r scripts shaders font installer "$T/"; cp -rl addons "$T/addons" 2>/dev/null || cp -r addons "$T/addons"
cp project.godot boot.tscn bus.tres openxr_action_map.tres icon.png icon.png.import export_presets.cfg "$T/"
ln -s "$HERE/android" "$T/android"
cp installer/boot.gd "$T/scripts/boot.gd"; cp installer/setup.gd installer/setup.tscn "$T/"; rm -r "$T/installer"
python3 - "$T" "$CODE" "$NAME" <<'P'
import sys,re
t,code,name=sys.argv[1:4]
p=t+'/scripts/g.gd';s=open(p).read();a='func _ready() -> void:\n'
assert a in s
s=s.replace(a,a+'\tif Engine.has_meta("empty"):  # nothing downloaded yet, setup.gd calls this again\n\t\tset_process(false)\n\t\treturn\n',1);open(p,'w').write(s)
p=t+'/export_presets.cfg';s=open(p).read()
s=re.sub(r'version/code=\d+','version/code='+code,s);s=re.sub(r'version/name="[^"]*"',f'version/name="{name}"',s)
s=re.sub(r'gradle_build/compress_native_libraries=.*\n','',s).replace('gradle_build/export_format=0\n','gradle_build/export_format=0\ngradle_build/compress_native_libraries=true\n')
if 'permissions/internet=true' not in s.split('[preset.2]')[0].split('[preset.1]')[1]: s=s.replace('permissions/vibrate=true\n','permissions/vibrate=true\npermissions/internet=true\n')
open(p,'w').write(s)
P
# tests: get everything from another address
[ -z "$VIPER_TEST_URL" ] || sed -i "s#^const URL := .*#const URL := \"$VIPER_TEST_URL\"#" "$T/setup.gd"
$GODOT --headless --path "$T" --import > "$T/import.log" 2>&1 || true
$GODOT --headless --path "$T" --export-release "$PRE" "$OUT" > "$T/export.log" 2>&1 || { tail -20 "$T/export.log"; exit 1; }
rm -f "$OUT.idsig"; ls -la "$OUT"
