#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-862/vComponents&HALLayerTools(Frontend/CLI)"
cd "$WORKSPACE"
# load persisted env if present
[ -f /etc/profile.d/vcomponents_env.sh ] && source /etc/profile.d/vcomponents_env.sh || true
export PATH="$WORKSPACE/node_modules/.bin:$PATH"
PM="${PROJECT_PKG_MANAGER:-npm}"
export NODE_ENV=development
export CI=true
LOGFILE=/tmp/vite-dev.log
rm -f "$LOGFILE"
# determine port: VITE_PORT env, else look in package.json dev script args, else 5173
PORT=$(node -e "try{const p=require('./package.json');let port=process.env.VITE_PORT||''; if(port) console.log(port); else {let s=(p.scripts&&p.scripts.dev)||''; let m=s.match(/--port\s+(\d+)/); if(m) console.log(m[1]); else console.log('') }}catch(e){console.log('')}" )
[ -z "$PORT" ] && PORT=5173
# build if build script exists
if node -e "try{const p=require('./package.json');console.log(Boolean(p.scripts&&p.scripts.build))}catch(e){console.log(false)}" | grep -q "true"; then
  if [ "$PM" = "yarn" ]; then yarn build --silent || true; else npm run build --silent || true; fi
fi
# start dev server capturing setsid session (logs redirected)
if [ "$PM" = "yarn" ]; then
  setsid bash -lc "exec yarn dev" >"$LOGFILE" 2>&1 &
else
  setsid bash -lc "exec npm run dev --" >"$LOGFILE" 2>&1 &
fi
S_PID=$!
sleep 1
# try to find actual server PID listening on PORT (ss or lsof) for up to 20s
DEADLINE=$((SECONDS+20))
SERVER_PID=""
while [ $SECONDS -lt $DEADLINE ]; do
  if command -v ss >/dev/null 2>&1; then
    SERVER_PID=$(ss -ltnp 2>/dev/null | grep ":$PORT" | sed -n 's/.*pid=\([0-9]*\),.*/\1/p' | head -n1 || true)
  fi
  if [ -z "$SERVER_PID" ] && command -v lsof >/dev/null 2>&1; then
    SERVER_PID=$(lsof -iTCP:$PORT -sTCP:LISTEN -t 2>/dev/null || true)
  fi
  if [ -n "$SERVER_PID" ]; then break; fi
  sleep 1
done
[ -z "$SERVER_PID" ] && SERVER_PID="$S_PID"
# persist chosen values for future sessions (safe overwrite)
sudo bash -c "cat >/etc/profile.d/vcomponents_env.sh <<'EOF'
export NODE_ENV=development
export CI=true
export PROJECT_PKG_MANAGER=${PM}
export PATH=\"$WORKSPACE/node_modules/.bin:\$PATH\"
EOF
" || true

# output essential info
echo "$PORT" > /tmp/vite_port.txt
echo "$S_PID" > /tmp/vite_start_pid.txt
echo "$SERVER_PID" > /tmp/vite_server_pid.txt

exit 0
