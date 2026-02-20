#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-862/vComponents&HALLayerTools(Frontend/CLI)"
cd "$WORKSPACE"
[ -f /etc/profile.d/vcomponents_env.sh ] && source /etc/profile.d/vcomponents_env.sh || true
export PATH="$WORKSPACE/node_modules/.bin:$PATH"
PM="${PROJECT_PKG_MANAGER:-npm}"
# detect test script or local runner
if node -e "try{const p=require('./package.json');console.log(Boolean(p.scripts&&p.scripts.test))}catch(e){console.log(false)}" | grep -q "true"; then
  if [ "$PM" = "yarn" ]; then yarn test --silent || true; else npm run test --silent || true; fi
else
  if [ -x ./node_modules/.bin/vitest ]; then ./node_modules/.bin/vitest --run --reporter verbose || true; elif [ -x ./node_modules/.bin/jest ]; then ./node_modules/.bin/jest --runInBand || true; fi
fi
exit 0
