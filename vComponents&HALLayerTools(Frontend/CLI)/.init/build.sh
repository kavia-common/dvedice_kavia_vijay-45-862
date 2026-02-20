#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-862/vComponents&HALLayerTools(Frontend/CLI)"
cd "$WORKSPACE"
[ -f /etc/profile.d/vcomponents_env.sh ] && source /etc/profile.d/vcomponents_env.sh || true
export PATH="$WORKSPACE/node_modules/.bin:$PATH"
PM="${PROJECT_PKG_MANAGER:-npm}"
# run build only if script exists
if node -e "try{const p=require('./package.json');console.log(Boolean(p.scripts&&p.scripts.build))}catch(e){console.log(false)}" | grep -q "true"; then
  if [ "$PM" = "yarn" ]; then yarn build --silent; else npm run build --silent; fi
fi
exit 0
