#!/usr/bin/env bash
# Brings this checkout of batterskills up to date on a Claude Code cloud machine.
# The machine starts from a saved disk up to about two days old (cloud-setup.sh says where that comes from), so the
# skills and ship-pr on it can be older than the repository. A ticket-queue session
# runs this first, as its prompt says:
#
#   bash ~/batterskills/scripts/cloud-session-start.sh
#
# It prints one line: `current <commit>` when nothing changed, `updated <old>..<new>`
# when it pulled, or `stale <commit>: <why>` when GitHub could not be reached. After
# `updated`, read a skill again before following it: the copy loaded with the prompt
# is the older one. It always exits 0.
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
old="$(git -C "$repo" rev-parse --short HEAD 2>/dev/null)"
if err="$(timeout 60 git -C "$repo" pull -q --ff-only 2>&1)"; then
  new="$(git -C "$repo" rev-parse --short HEAD 2>/dev/null)"
  if [ "$new" = "$old" ]; then
    echo "current $old"
  else
    "$here/link-skills.sh" >/dev/null 2>&1
    echo "updated $old..$new"
  fi
else
  echo "stale $old: $(printf '%s' "$err" | tr '\n' ' ' | cut -c1-200)"
fi
exit 0
