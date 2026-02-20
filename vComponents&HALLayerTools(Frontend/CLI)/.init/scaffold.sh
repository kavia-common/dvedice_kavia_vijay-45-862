#!/usr/bin/env bash
set -euo pipefail
# Non-interactive scaffolding for minimal Vite+Vue app
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-862/vComponents&HALLayerTools(Frontend/CLI)"
cd "$WORKSPACE"
# source any persisted env from earlier steps
[ -f /etc/profile.d/vcomponents_env.sh ] && source /etc/profile.d/vcomponents_env.sh || true
PM="${PROJECT_PKG_MANAGER:-npm}"
# If package.json exists, nothing to do
if [ -f package.json ]; then exit 0; fi
# Choose template based on presence of tsconfig.json
TEMPLATE="vue"
[ -f tsconfig.json ] && TEMPLATE="vue-ts"
# helper to backup files we might modify
backup_if_exists(){ for f in "$@"; do [ -f "$f" ] && cp -a "$f" "$f.bak" || true; done }
# Try to initialize Vite non-interactively
if [ "$PM" = "yarn" ]; then
  yarn create vite@latest . --template "$TEMPLATE" --silent || { echo "yarn create vite failed" >&2; exit 5; }
else
  # prefer npm init; newer npm accepts --yes, older may not. Try and fallback to npx create-vite
  if npm init vite@latest . -- --template "$TEMPLATE" --yes --silent 2>/dev/null; then :; else
    npx --yes create-vite . --template "$TEMPLATE" >/dev/null 2>&1 || { echo "vite init failed" >&2; exit 6; }
  fi
fi
# ensure scaffold produced package.json
[ -f package.json ] || { echo "scaffold didn't create package.json" >&2; exit 7; }
mkdir -p src
# backup possible files
backup_if_exists src/main.js src/main.ts index.html src/App.vue package.json
# Ensure entry point exists; create minimal if missing
if [ ! -f src/main.ts ] && [ ! -f src/main.js ]; then
  if [ "$TEMPLATE" = "vue-ts" ]; then
    cat > src/main.ts <<'TS'
import { createApp } from 'vue'
import App from './App.vue'
createApp(App).mount('#app')
TS
  else
    cat > src/main.js <<'JS'
import { createApp } from 'vue'
import App from './App.vue'
createApp(App).mount('#app')
JS
  fi
fi
# Ensure a basic App.vue exists
if [ ! -f src/App.vue ]; then
  cat > src/App.vue <<'VUE'
<template>
  <div id="app">vComponents HAL Layer Tools (dev)</div>
</template>
<script setup>
</script>
VUE
fi
# Determine entry path for index.html injection
ENTRY="src/main.js"
[ -f src/main.ts ] && ENTRY="src/main.ts"
if [ ! -f index.html ]; then
  cat > index.html <<HTML
<!doctype html>
<html>
  <head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1.0"></head>
  <body><div id="app"></div><script type="module" src="$ENTRY"></script></body>
</html>
HTML
else
  # If index.html exists but has no module entry, inject conservative script tag after #app div
  if ! grep -q "src/main\.[jt]s" index.html; then
    sed -i "/<div id=\"app\">/a <script type=\"module\" src=\"$ENTRY\"></script>" index.html || true
  fi
fi
# Merge default scripts while preserving existing scripts
cat > /tmp/_vct_pkg_scripts.json <<'JSON'
{"dev":"vite","build":"vite build","preview":"vite preview --port 5173","test":"vitest --run","lint":"eslint . --ext .js,.ts,.vue","format":"prettier --write ."}
JSON
node - <<'NODE'
const fs=require('fs');const P='package.json';const defaults=JSON.parse(fs.readFileSync('/tmp/_vct_pkg_scripts.json'));
let pkg={name:'vcomponents-hal-tools',version:'0.0.0',private:true};
if(fs.existsSync(P)) pkg=JSON.parse(fs.readFileSync(P));
// Preserve existing scripts: existing scripts should remain; fill missing from defaults
pkg.scripts = Object.assign({}, defaults, pkg.scripts || {}); // defaults first, existing overwrite
fs.writeFileSync(P, JSON.stringify(pkg, null, 2));
NODE
rm -f /tmp/_vct_pkg_scripts.json
exit 0
