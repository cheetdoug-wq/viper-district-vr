#!/bin/bash
# Run this on the exact project an APK was built from. Later updates are made against it.
cd "$(dirname "$0")/.."; mkdir -p base; touch base/.gdignore
${GODOT:-godot} --headless --path . --export-pack Quest "$PWD/base/full.pck"
