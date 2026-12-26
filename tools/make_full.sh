#!/bin/bash
# Cuts base/full.pck (what is inside the first APK) into packs GitHub takes, and lists them in update/version.json for the small APK.
set -e
cd "$(dirname "$0")/.."; B=$(sed -n 's/^const APK := \([0-9]*\).*/\1/p' scripts/data.gd); mkdir -p update/base$B
python3 - "$B" <<'P'
import sys,json,hashlib,os,subprocess
b=sys.argv[1];d=f'update/base{b}';root='https://raw.githubusercontent.com/cheetdoug-wq/viper-district-vr/main/'
F=subprocess.check_output([sys.executable,'tools/split_pck.py','base/full.pck',d,str(90*2**20)],text=True).split()
v=json.load(open('update/version.json'))
v['full']=[{'url':root+f,'sha256':hashlib.sha256(open(f,'rb').read()).hexdigest(),'size':os.path.getsize(f)} for f in F]
json.dump(v,open('update/version.json','w'),indent=1);print([round(p['size']/2**20) for p in v['full']])
P
