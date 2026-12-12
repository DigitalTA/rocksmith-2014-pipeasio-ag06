#!/usr/bin/env bash
# Clean up a stuck Rocksmith 2014 / Proton launch (window never appeared).
# Use only when the game is not running and you have already quit Steam/the game
# if possible. Kills stuck umu-run/pipeasio-check/regsvr32/waitforexitandrun/
# iscriptevaluator/SteamLaunch processes for AppID 221680, then removes a stale
# compatdata/221680/pfx.lock if no process holds it.
set -uo pipefail

APPID=221680
PFX="$HOME/.local/share/Steam/steamapps/compatdata/$APPID"

echo "== killing stuck 221680 launch/registration processes =="
pkill -f 'pipeasio-check' 2>/dev/null || true
pkill -f 'umu-run.*221680' 2>/dev/null || true
pkill -f 'waitforexitandrun.*221680' 2>/dev/null || true
pkill -f 'iscriptevaluator.*221680' 2>/dev/null || true
pkill -f 'SteamLaunch AppId=221680' 2>/dev/null || true

sleep 2

echo "== remaining 221680/Proton processes =="
ps -eo pid,stat,cmd | grep -E '221680|umu-run|pipeasio-check|waitforexitandrun|iscriptevaluator|SteamLaunch' | grep -v grep | head -20 || true

echo "== pfx.lock =="
LOCK="$PFX/pfx.lock"
if [ -e "$LOCK" ]; then
  if fuser -s "$LOCK" 2>/dev/null; then
    echo "a process holds $LOCK; NOT removing it. Investigate/kill that process first."
  else
    rm -f "$LOCK" && echo "removed stale $LOCK (no holder)"
  fi
else
  echo "no $LOCK"
fi

echo "== done. Now launch via the Steam UI Play (not steam -applaunch). =="
