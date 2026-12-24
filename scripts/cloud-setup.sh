#!/usr/bin/env bash
# Prepares a Claude Code cloud machine for a ticket-queue session. It is the setup
# script of the "Ticket queue shared" cloud environment, whose own script is one
# line that never changes, because a session cannot edit an environment's script
# afterwards:
#
#   d=$HOME/batterskills; git clone -q --depth 1 https://github.com/BattermanZ/batterskills "$d" 2>/dev/null || git -C "$d" pull -q --ff-only; bash "$d/scripts/cloud-setup.sh"; exit 0
#
# So a change to what the machine gets is a commit here. The service runs that line
# as root (HOME=/root) in /home/user, once the repository is cloned into
# /home/user/<Repo> and before Claude Code starts. It keeps the disk when the script
# ends within about five minutes, and later sessions of the same repository start
# from that disk without running it, for about two days (both seen in trial
# sessions, December 2026). cloud-session-start.sh covers what must be fresh in
# every session.
#
# The service ends a setup script at its first failing command and may then fail
# the session, so nothing here may fail the script: every step is guarded, and the
# last line exits 0. What happened is in /root/cloud-setup.log, seconds first.
#
# What it does:
# 1. Links the skills into ~/.claude/skills, and ship-pr onto the PATH.
# 2. Installs the tools the repos' checks need and the machine lacks: just, shellcheck.
# 3. Runs the repository's own preparation, .claude/cloud-prepare.sh, when it
#    declares one: its package installs and a first compile, so that they are on the
#    saved disk. It gets PREPARE_LIMIT seconds and runs in the repository's folder.
#    Whatever it does not finish, the session does.
#
# Nothing here is secret or private: this repository is public.
set +e
here="$(cd "$(dirname "$0")" && pwd)"
log="${CLOUD_SETUP_LOG:-/root/cloud-setup.log}"
repos="${CLOUD_SETUP_REPOS:-/home/user}"
bin="${CLOUD_SETUP_BIN:-/usr/local/bin}"
# The whole script has about five minutes for its disk to be kept. The tools took 9
# seconds in a container test on 24 December 2026; their time limits below add up to
# 420 seconds when every download hangs, and the disk is then not kept, which costs a
# later session a setup run and nothing else.
PREPARE_LIMIT="${CLOUD_PREPARE_LIMIT:-200}"
t0=$(date +%s)
say() { echo "$(( $(date +%s) - t0 ))s $*" >>"$log"; }
say "start $(date -u +%FT%TZ) batterskills $(git -C "$here" rev-parse --short HEAD 2>/dev/null)"

"$here/link-skills.sh" >/dev/null 2>&1; say "skills linked exit=$?"
ln -sfn "$here/ship-pr" "$bin/ship-pr"; say "ship-pr linked exit=$?"

if ! command -v just >/dev/null 2>&1; then
  timeout 120 npm install -g rust-just >/dev/null 2>&1 || timeout 240 cargo install just --locked >/dev/null 2>&1
  say "just: $(command -v just || echo missing)"
fi
if ! command -v shellcheck >/dev/null 2>&1; then
  timeout 60 sh -c 'apt-get update -qq && apt-get install -y -qq shellcheck' >/dev/null 2>&1
  say "shellcheck: $(command -v shellcheck || echo missing)"
fi

for d in "$repos"/*/; do
  d="${d%/}"
  [ -f "$d/.claude/cloud-prepare.sh" ] || continue
  (cd "$d" && timeout -k 5 "$PREPARE_LIMIT" bash .claude/cloud-prepare.sh >"$log.$(basename "$d")" 2>&1)
  say "prepare in $d exit=$? (124 is the time limit)"
done
say "end"
exit 0
