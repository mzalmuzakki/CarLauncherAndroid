#!/usr/bin/env bash
# Switches the Play Store off or on. It updates Google Play services by itself, even with
# "Auto-update apps" off, and a new version can bring the start loop back (README: "Play
# services start loop"). Installed apps stay as they are; with the store off nothing can be
# installed or updated from it. restore.sh switches it on again too.
#
#   ./scripts/play-store.sh          # is it on or off?
#   ./scripts/play-store.sh off
#   ./scripts/play-store.sh on       # to install or update an app; then off again
. "$(dirname "$0")/common.sh"
case "${1:-}" in ""|on|off) ;; *) sed -n '2,9p' "$0"; exit 1 ;; esac
require_device
STORE=com.android.vending
D="$STATE_DIR/disabled.txt"

# on or off as the unit says it, "" when it doesn't answer (the full list of packages is
# never empty, so an empty one is a lost reply and not "nothing is disabled").
store_state() {
  local e
  e=$(ask pm list packages -e) || return 0
  if echo "$e" | grep -qx "package:$STORE"; then echo on; else echo off; fi
}

now=$(store_state)
[ -n "$now" ] || { warn "no answer from the unit; nothing changed — run this again"; exit 1; }
pkg_installed "$STORE" || { warn "no Play Store on this unit"; exit 1; }
want=${1:-}
if [ -z "$want" ]; then
  ok "the Play Store is $now"
  exit 0
fi

if [ "$now" != "$want" ]; then
  if [ "$want" = off ]; then dev pm disable-user --user 0 "$STORE" >/dev/null
  else dev pm enable "$STORE" >/dev/null; fi
  [ "$(store_state)" = "$want" ] || { warn "the Play Store didn't switch $want — run this again"; exit 1; }
  if [ "$want" = off ]; then
    # Recorded for restore.sh, only when we switched it off ourselves.
    mkdir -p "$STATE_DIR"
    grep -qxF "$STORE" "$D" 2>/dev/null || echo "$STORE" >> "$D"
  fi
fi
if [ "$want" = on ] && [ -f "$D" ]; then
  grep -vxF "$STORE" "$D" > "$D.tmp"
  if [ -s "$D.tmp" ]; then mv "$D.tmp" "$D"; else rm -f "$D" "$D.tmp"; fi
fi
ok "the Play Store is $want"
if [ "$want" = on ]; then
  echo "  Play services can now update itself. When you're done: ./scripts/play-store.sh off"
fi
