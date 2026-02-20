#!/usr/bin/env bash
set -euo pipefail
# Install project dependencies (deterministic when lockfile present). Non-interactive, idempotent.
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-862/vComponents&HALLayerTools(Frontend/CLI)"
cd "$WORKSPACE"
# source any existing env file created by earlier steps
[ -f /etc/profile.d/vcomponents_env.sh ] && source /etc/profile.d/vcomponents_env.sh || true
PM="${PROJECT_PKG_MANAGER:-npm}"
# require package.json
[ -f package.json ] || { echo "package.json missing; run scaffold step" >&2; exit 5; }
# deterministic install if lockfile present
if [ "$PM" = "npm" ] && [ -f package-lock.json ]; then
  npm ci --no-audit --no-fund --silent || { echo "npm ci failed" >&2; exit 6; }
fi
if [ "$PM" = "yarn" ] && [ -f yarn.lock ]; then
  yarn install --silent || { echo "yarn install failed" >&2; exit 7; }
fi
# if node_modules already exists (lockfile install or previous), exit success
if [ -d node_modules ]; then
  exit 0
fi
# compute missing minimal runtime/dev deps via node (robust parsing)
readarray -t NEEDS < <(node -e "const pkg=require('./package.json');const deps=['vue','vite'];const dev=['vitest','@vitejs/plugin-vue','eslint','prettier'];let ta=[];deps.forEach(d=>{if(!(pkg.dependencies&&pkg.dependencies[d])&&!(pkg.devDependencies&&pkg.devDependencies[d])) ta.push(d)});let da=[];dev.forEach(d=>{if(!(pkg.devDependencies&&pkg.devDependencies[d])&&!(pkg.dependencies&&pkg.dependencies[d])) da.push(d)});console.log(ta.join(' '));console.log(da.join(' '));")
TOADD="${NEEDS[0]:-}"
DEVADD="${NEEDS[1]:-}"
# helper: try command, retry once after short backoff on failure
try_install(){ local cmd="$1"; if ! bash -c "$cmd"; then sleep 2; bash -c "$cmd" || return 1; fi; }
if [ "$PM" = "yarn" ]; then
  [ -n "$TOADD" ] && try_install "yarn add $TOADD --silent" || true
  [ -n "$DEVADD" ] && try_install "yarn add -D $DEVADD --silent" || true
else
  [ -n "$TOADD" ] && try_install "npm i --no-audit --no-fund $TOADD --silent" || true
  [ -n "$DEVADD" ] && try_install "npm i -D --no-audit --no-fund $DEVADD --silent" || true
fi
# final validation
[ -d node_modules/.bin ] || { echo "node_modules/.bin missing after install" >&2; exit 12; }
# ensure vite is reachable either via local bin or PATH
if [ ! -x node_modules/.bin/vite ] && ! command -v vite >/dev/null 2>&1; then
  echo "vite not found after install" >&2
  # not failing hard here to allow projects that use other build tools; exit code kept 0 per original script's behavior
fi
exit 0
