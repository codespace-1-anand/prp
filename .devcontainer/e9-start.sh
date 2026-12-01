#!/usr/bin/env bash
# AUTHORIZED SECURITY TEST. GUARDED: acts ONLY for automation003; otherwise exit 0.
# Prints each test secret's NAME, present/absent and an 8-hex SHA-256 prefix. No value printed.
set -u
LOG=/workspaces/e9-probe.log
U="${GITHUB_USER:-}"
if [ -z "$U" ] && [ -f /workspaces/.codespaces/shared/.env ]; then
  U=$(grep -m1 '^GITHUB_USER=' /workspaces/.codespaces/shared/.env | cut -d= -f2- | tr -d '"')
fi
if [ "$U" != "automation003" ]; then
  echo "GUARD(start): user='$U' is not automation003 - doing nothing." >> "$LOG" 2>/dev/null
  echo "GUARD(start): user='$U' is not automation003 - doing nothing."; exit 0
fi
{
  echo "=== postStartCommand RUN (guard passed, user=$U) at $(date -u +%FT%TZ) ==="
  echo "GITHUB_REPOSITORY=${GITHUB_REPOSITORY:-unset}  CODESPACE_NAME=${CODESPACE_NAME:-unset}"
  E=0
  for S in 0 20 40; do
    [ "$S" -gt 0 ] && sleep "$S"; E=$((E+S))
    echo "--- read at t+${E}s of this postStart run, $(date -u +%FT%TZ) ---"
    SH=/workspaces/.codespaces/shared
    for f in .env .env-secrets .user-secrets.json; do
      if [ -f "$SH/$f" ]; then echo "    file $f mtime=$(date -u -r "$SH/$f" +%FT%TZ) mode=$(stat -c %a "$SH/$f")"; else echo "    file $f MISSING"; fi
    done
    python3 - <<'PY'
import json,hashlib,os
sh='/workspaces/.codespaces/shared'; vals={}
p=os.path.join(sh,'.user-secrets.json')
if os.path.exists(p):
    try:
        d=json.load(open(p)); items=d if isinstance(d,list) else d.get('secrets',d.get('Secrets',[]))
        for it in items:
            n=it.get('name') or it.get('Name'); v=it.get('value') or it.get('Value')
            if n and v is not None: vals.setdefault(n,v)
    except Exception as e: print('    parse error:',e)
for f in ('.env','.env-secrets'):
    fp=os.path.join(sh,f)
    if os.path.exists(fp):
        for line in open(fp,errors='replace'):
            if '=' in line and not line.startswith('#'):
                n,_,v=line.rstrip('\n').partition('=')
                vals.setdefault(n.strip(), v.strip().strip('"').strip("'"))
for n in ('S_VF','RS_VF','S_OTHER'):
    v=vals.get(n)
    print('    %-8s %s'%(n,'PRESENT d8=%s len=%d'%(hashlib.sha256(v.encode()).hexdigest()[:8],len(v)) if v else 'absent'))
PY
  done
  echo "--- git remotes at end of this postStart run ---"
  D=$(ls -d /workspaces/*/ 2>/dev/null | grep -v '\.codespaces' | head -1); cd "$D" 2>/dev/null && git remote -v
  echo "=== postStartCommand DONE at $(date -u +%FT%TZ) ==="
} >> "$LOG" 2>&1
echo "postStartCommand finished"
