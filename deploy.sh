#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="/var/www/stream"
SERVER_DIR="${ROOT_DIR}/server"
PUBLIC_DIR="${ROOT_DIR}/public"
VERSION_FILE="${ROOT_DIR}/.build-version"
ECOSYSTEM_FILE="${SERVER_DIR}/ecosystem.config.js"
SRS_API="http://127.0.0.1:1985/api/v1/streams/"
HEALTH_URL="http://127.0.0.1:5050/api/health"
VERSION_URL="http://127.0.0.1:5050/api/version"

FRONTEND_ONLY=false
CHECK_ONLY=false
WAIT_EVENTS=false
FORCE=false
UPDATE_NOTE=""

usage() {
  cat <<'EOF'
Usage: ./deploy.sh [options]

Zero-downtime site update script for StreamPulse.
Active RTMP/WebRTC/HLS streams on SRS and P2P guest stages are NEVER interrupted.

Options:
  -f, --frontend-only   Bump build version & notify browsers without reloading Node.js
                        (ideal for HTML/CSS/JS-only edits: 0 socket reconnects)
  -n, --note "TEXT"     Optional short description shown in the non-intrusive update toast
  -c, --check           Run syntax & live-status preflight checks only (no changes)
  -w, --wait-events     If a live minigame (Turf Blitz / Gold Convoy) is mid-match,
                        wait until it finishes before reloading Node.js
      --force           Proceed with Node.js reload even if a live minigame is active
  -h, --help            Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -f|--frontend-only) FRONTEND_ONLY=true; shift ;;
    -c|--check)         CHECK_ONLY=true; shift ;;
    -w|--wait-events)   WAIT_EVENTS=true; shift ;;
    --force)            FORCE=true; shift ;;
    -n|--note)
      UPDATE_NOTE="${2:-}"
      shift 2
      ;;
    -h|--help)          usage; exit 0 ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

echo "============================================================"
echo " StreamPulse Zero-Downtime Update"
echo "============================================================"

# 1. JavaScript syntax verification (abort before touching anything live)
echo "[1/5] Checking JavaScript syntax..."
SYNTAX_ERRORS=0
while IFS= read -r -d '' jsfile; do
  if ! node --check "$jsfile" 2>&1; then
    echo "  ✗ Syntax error in: $jsfile" >&2
    SYNTAX_ERRORS=$((SYNTAX_ERRORS + 1))
  fi
done < <(find "${SERVER_DIR}/src" "${PUBLIC_DIR}/js" -type f -name '*.js' -print0)

if [[ "$SYNTAX_ERRORS" -gt 0 ]]; then
  echo "✗ Aborting deploy: ${SYNTAX_ERRORS} JavaScript syntax error(s) found. Live site untouched." >&2
  exit 1
fi
echo "  ✓ All server and frontend JS files passed syntax checks."

# 2. Inspect active SRS media streams (never restarted)
echo "[2/5] Checking live SRS streams..."
SRS_COUNT=$(node -e '
  fetch(process.argv[1], { signal: AbortSignal.timeout(2000) })
    .then(r => r.json())
    .then(d => {
      const active = (d.streams || []).filter(s => s.publish && s.publish.active);
      console.log(active.length);
    })
    .catch(() => console.log("unknown"));
' "$SRS_API")
echo "  ✓ Active live streams on SRS: ${SRS_COUNT} (SRS media server is untouched — streams stay live)."

# 3. Check for live in-memory minigame events (Turf Blitz / Gold Convoy)
check_live_minigames() {
  (cd "$SERVER_DIR" && node -e '
    const path = require("path");
    require("dotenv").config({ path: path.join(process.cwd(), ".env") });
    const db = require("./src/config/db");
    db.query("SELECT id, title, event_type, ends_at FROM events WHERE status = \"live\" AND category = \"live_minigame\"")
      .then(([rows]) => {
        console.log(JSON.stringify(rows || []));
        return db.end();
      })
      .catch(() => {
        console.log("[]");
        process.exit(0);
      });
  ')
}

echo "[3/5] Checking for active live minigame matches..."
LIVE_GAMES_JSON=$(check_live_minigames)
LIVE_GAMES_COUNT=$(node -e 'const a = JSON.parse(process.argv[1] || "[]"); console.log(a.length);' "$LIVE_GAMES_JSON")

if [[ "$LIVE_GAMES_COUNT" -gt 0 ]]; then
  echo "  ! ${LIVE_GAMES_COUNT} live minigame match(es) currently running in memory:"
  node -e '
    const a = JSON.parse(process.argv[1] || "[]");
    for (const g of a) {
      const secs = Math.max(0, Math.round((new Date(g.ends_at).getTime() - Date.now()) / 1000));
      console.log(`    - #${g.id} ${g.title} (${g.event_type}) — ~${secs}s remaining`);
    }
  ' "$LIVE_GAMES_JSON"

  if [[ "$FRONTEND_ONLY" == "false" && "$CHECK_ONLY" == "false" ]]; then
    if [[ "$WAIT_EVENTS" == "true" ]]; then
      echo "  ⏳ Waiting for live minigame(s) to finish before reloading Node.js..."
      while true; do
        sleep 5
        LIVE_GAMES_JSON=$(check_live_minigames)
        LIVE_GAMES_COUNT=$(node -e 'const a = JSON.parse(process.argv[1] || "[]"); console.log(a.length);' "$LIVE_GAMES_JSON")
        if [[ "$LIVE_GAMES_COUNT" -eq 0 ]]; then
          echo "  ✓ All live minigame matches finished."
          break
        fi
      done
    elif [[ "$FORCE" == "false" ]]; then
      echo "✗ Aborting backend reload to avoid resetting an active minigame match."
      echo "  Re-run with --wait-events (recommended), --frontend-only, or --force."
      exit 2
    else
      echo "  ! --force specified: continuing despite active minigame."
    fi
  fi
else
  echo "  ✓ No active in-memory minigame matches."
fi

if [[ "$CHECK_ONLY" == "true" ]]; then
  echo "============================================================"
  echo " Preflight check complete (--check mode, no changes made)."
  echo "============================================================"
  exit 0
fi

# 4. Atomically bump .build-version
BUILD_VERSION="$(date -u +%Y%m%d-%H%M%S)-$(head -c 3 /dev/urandom | od -An -tx1 | tr -d ' \n')"
BUILT_AT="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "[4/5] Publishing build version ${BUILD_VERSION}..."

node -e '
  const fs = require("fs");
  const payload = {
    version: process.argv[1],
    builtAt: process.argv[2],
    note: process.argv[3] || null
  };
  const tmp = process.argv[4] + ".tmp";
  fs.writeFileSync(tmp, JSON.stringify(payload, null, 2) + "\n", "utf8");
  fs.renameSync(tmp, process.argv[4]);
' "$BUILD_VERSION" "$BUILT_AT" "$UPDATE_NOTE" "$VERSION_FILE"

if [[ "$FRONTEND_ONLY" == "true" ]]; then
  echo "[5/5] Frontend-only mode: skipping Node.js reload (0 socket reconnects)."
  echo "  ✓ Live server watcher will notify open non-streaming tabs within ~3 seconds."
  echo "  ✓ Active broadcasters and live viewers will NOT be interrupted."
  echo "============================================================"
  echo " Deploy complete! Build: ${BUILD_VERSION} (frontend-only)"
  echo "============================================================"
  exit 0
fi

# 5. Zero-downtime PM2 cluster reload (new worker boots & signals 'ready' before old worker drains)
echo "[5/5] Performing zero-downtime PM2 reload..."
pm2 startOrReload "$ECOSYSTEM_FILE" --update-env >/dev/null
pm2 save >/dev/null 2>&1 || true

# Verify health & version
echo "Verifying live health & build version..."
HEALTH_OK=false
for i in $(seq 1 20); do
  if RESP=$(curl -fsS --max-time 2 "$HEALTH_URL" 2>/dev/null); then
    if echo "$RESP" | grep -q '"status":"ok"'; then
      HEALTH_OK=true
      echo "  ✓ Health check passed: $RESP"
      break
    fi
  fi
  sleep 0.5
done

if [[ "$HEALTH_OK" != "true" ]]; then
  echo "✗ Health check failed after reload! Check: pm2 logs stream-platform --lines 50" >&2
  exit 1
fi

SRS_AFTER=$(node -e '
  fetch(process.argv[1], { signal: AbortSignal.timeout(2000) })
    .then(r => r.json())
    .then(d => {
      const active = (d.streams || []).filter(s => s.publish && s.publish.active);
      console.log(active.length);
    })
    .catch(() => console.log("unknown"));
' "$SRS_API")

echo "  ✓ Active live streams on SRS after reload: ${SRS_AFTER}"
echo "============================================================"
echo " Deploy complete! Build: ${BUILD_VERSION}"
echo "============================================================"
