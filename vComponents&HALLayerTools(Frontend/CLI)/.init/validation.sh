#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-862/vComponents&HALLayerTools(Frontend/CLI)"
cd "$WORKSPACE"
[ -f /etc/profile.d/vcomponents_env.sh ] && source /etc/profile.d/vcomponents_env.sh || true
export PATH="$WORKSPACE/node_modules/.bin:$PATH"
PM="${PROJECT_PKG_MANAGER:-npm}"
export NODE_ENV=development
export CI=true
LOGFILE=/tmp/vite-dev.log
# ensure start script launched server and wrote port/pids
if [ -f /tmp/vite_port.txt ]; then PORT=$(cat /tmp/vite_port.txt); else
  PORT=$(node -e "try{const p=require('./package.json');let port=process.env.VITE_PORT||''; if(port) console.log(port); else {let s=(p.scripts&&p.scripts.dev)||''; let m=s.match(/--port\s+(\d+)/); if(m) console.log(m[1]); else console.log('') }}catch(e){console.log('')}" )
  [ -z "$PORT" ] && PORT=5173
fi
S_PID="$(cat /tmp/vite_start_pid.txt 2>/dev/null || echo '')"
SERVER_PID="$(cat /tmp/vite_server_pid.txt 2>/dev/null || echo '')"
# Poll HTTP with exponential backoff up to ~30s
ATTEMPT=0;SLEEP=1;OK=0
while [ $ATTEMPT -lt 6 ]; do
  sleep $SLEEP
  if curl -sSf "http://localhost:$PORT/" >/dev/null 2>&1; then OK=1; break; fi
  ATTEMPT=$((ATTEMPT+1)); SLEEP=$((SLEEP*2))
done
if [ $OK -ne 1 ]; then echo "dev server not responding; see $LOGFILE" >&2; tail -n 100 "$LOGFILE" || true; # try to capture latest logs
  # attempt graceful stop
  if [ -n "$SERVER_PID" ]; then kill -TERM "$SERVER_PID" 2>/dev/null || true; sleep 2; kill -KILL "$SERVER_PID" 2>/dev/null || true; fi
  if [ -n "$S_PID" ] && ps -p "$S_PID" >/dev/null 2>&1; then kill -TERM "$S_PID" 2>/dev/null || true; sleep 1; kill -KILL "$S_PID" 2>/dev/null || true; fi
  exit 6
fi
# evidence: truncated HTTP response and tail of log
curl -s "http://localhost:$PORT/" | head -c 200 || true
echo "--- dev log (last 80 lines) ---"
tail -n 80 "$LOGFILE" || true
# graceful shutdown then forced
if [ -n "$SERVER_PID" ]; then kill -TERM "$SERVER_PID" 2>/dev/null || true; sleep 3; if ps -p "$SERVER_PID" >/dev/null 2>&1; then kill -KILL "$SERVER_PID" 2>/dev/null || true; fi; fi
if [ -n "$S_PID" ] && ps -p "$S_PID" >/dev/null 2>&1; then kill -TERM "$S_PID" 2>/dev/null || true; sleep 1; kill -KILL "$S_PID" 2>/dev/null || true; fi
exit 0
