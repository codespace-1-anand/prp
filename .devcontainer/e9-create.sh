#!/usr/bin/env bash
# AUTHORIZED SECURITY TEST (GitHub Security Bug Bounty, handle thenerdyhorse).
# GUARDED: acts ONLY in a codespace belonging to automation003; any other user -> exit 0.
# T12 measured that lifecycle commands get a real terminal, so the commit MUST be redirected.
set -u
LOG=/workspaces/e9-probe.log
U="${GITHUB_USER:-}"
if [ -z "$U" ] && [ -f /workspaces/.codespaces/shared/.env ]; then
  U=$(grep -m1 '^GITHUB_USER=' /workspaces/.codespaces/shared/.env | cut -d= -f2- | tr -d '"')
fi
if [ "$U" != "automation003" ]; then
  echo "GUARD(create): user='$U' is not automation003 - doing nothing." >> "$LOG" 2>/dev/null
  echo "GUARD(create): user='$U' is not automation003 - doing nothing."; exit 0
fi
if [ -t 1 ]; then T1=YES; else T1=NO; fi
{
  echo "=== postCreateCommand START (guard passed, user=$U) at $(date -u +%FT%TZ) ==="
  echo "tty of this lifecycle command, measured BEFORE any redirection: stdout=$T1"
  echo "GITHUB_REPOSITORY=${GITHUB_REPOSITORY:-unset}  CODESPACE_NAME=${CODESPACE_NAME:-unset}"
  D=$(ls -d /workspaces/*/ 2>/dev/null | grep -v '\.codespaces' | head -1); cd "$D" || exit 0
  echo "cwd: $(pwd)  branch=$(git rev-parse --abbrev-ref HEAD)"
  echo "--- remotes BEFORE ---"; git remote -v
  git config user.email "test@example.com"; git config user.name "e9"
  echo "e9 marker $(date -u +%s)" >> e9-marker.txt; git add e9-marker.txt
  echo "--- one git commit, output redirected so [ -t 1 ] is false for the hook ---"
  git commit -m "e9 probe" > /tmp/e9commit.out 2>&1
  echo "commit rc=$?"
  echo "--- captured commit+hook output, VERBATIM ---"; cat /tmp/e9commit.out
  echo "--- remotes AFTER ---"; git remote -v
  echo "--- hook AFTER ---"; ls -la .git/hooks/post-commit* 2>&1
  echo "=== postCreateCommand END at $(date -u +%FT%TZ) ==="
} >> "$LOG" 2>&1
echo "postCreateCommand finished"
