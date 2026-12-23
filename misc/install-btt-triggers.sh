#!/bin/zsh
# Apply the BetterTouchTool triggers declared in misc/btt-triggers/*.json.
#
# Why these live here instead of in mackup: BTT's own config is a binary SQLite
# store whose filename carries the BTT build (btt_data_store.version_6_1253_build_...),
# so it changes on every update and two Macs on different builds read different
# files. A trigger, though, is not state - it's a command. add_new_trigger takes
# JSON, so a trigger can be declared in this repo and applied on any machine,
# which also keeps it out of the private mackup store and safe for a public repo.
#
# Idempotent: every file pins its own BTTUUID, so we delete that UUID first and
# add it back. Safe to run any number of times, on a machine that has it or not.

set -e

DIR="${0:A:h}/btt-triggers"
[ -d "$DIR" ] || { echo "no $DIR - nothing to do"; exit 0; }

btt() { osascript -e "tell application \"BetterTouchTool\" to $1" >/dev/null 2>&1; }

if ! pgrep -xq BetterTouchTool; then
  open -ga BetterTouchTool || { echo "BetterTouchTool not installed - skipping"; exit 0; }
  # ponytail: fixed wait rather than polling. BTT needs a moment before it
  # answers Apple Events; raise it if a cold start ever outruns this.
  sleep 3
fi

for f in "$DIR"/*.json(N); do
  uuid=$(grep -oE '[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}' "$f" | head -1)
  if [ -z "$uuid" ]; then
    echo "SKIP $(basename "$f"): no BTTUUID - pin one so this stays idempotent"
    continue
  fi
  btt "delete_trigger \"$uuid\""
  osascript -e "set j to read POSIX file \"$f\" as «class utf8»" \
            -e 'tell application "BetterTouchTool" to add_new_trigger j' >/dev/null
  echo "applied $(basename "$f") ($uuid)"
done
