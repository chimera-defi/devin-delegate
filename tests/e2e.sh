#!/usr/bin/env bash
# End-to-end: fake `devin` on PATH; real script. Covers success, argv, timeout, 126, --check, removed flag.
set -u; D=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; fail=0
ok() { if [[ "$2" == "$3" ]]; then echo "ok   $1"; else echo "FAIL $1: got '$2' want '$3'"; fail=1; fi; }
cat >"$T/devin" <<'F'
#!/usr/bin/env bash
[[ "$1" == auth ]] && { echo "Logged in (via Devin)."; exit 0; }
case "$FAKE" in
  slow) sleep 5 ;;
  untrusted) echo "Refusing to run in an untrusted workspace" >&2; exit 1 ;;
  *) echo "args: $*"; echo "cwd: $PWD" ;;
esac
F
chmod +x "$T/devin"; export PATH="$T:$PATH"; S="$D/scripts/devin-delegate"
out=$(FAKE=ok "$S" --task "hi there" --workspace "$T"); ok success-rc $? 0
[[ "$out" == *"-p -- hi there"* && "$out" == *"cwd: $T"* ]]; ok argv-and-cwd $? 0
[[ "$out" != *"--respect-workspace-trust"* ]]; ok trusted-workspace-keeps-trust $? 0
mkdir -p "$T/wt" "$T/dash/-" "$T/gd"; printf 'gitdir: %s\n' "$T/gd" >"$T/wt/.git"; printf '%s\n' "$T/wt/.git" >"$T/gd/gitdir"; printf '../..\n' >"$T/gd/commondir"
out=$(FAKE=ok "$S" --task hi --workspace "$T/wt"); ok worktree-trust-skip $? 0
[[ "$out" == *"--respect-workspace-trust false"* ]]; ok worktree-trust-argv $? 0
mkdir -p "$T/fake"; printf 'gitdir: /x\n' >"$T/fake/.git"
out=$(FAKE=ok "$S" --task hi --workspace "$T/fake"); rc=$?
[[ $rc -eq 0 && "$out" == *"args: --permission-mode auto -p -- hi"* ]]; ok fake-gitfile-keeps-trust $? 0
if [[ $EUID -ne 0 ]]; then mkdir -p "$T/unreadable"; printf 'gitdir: /x\n' >"$T/unreadable/.git"; chmod 000 "$T/unreadable/.git"; out=$(FAKE=ok "$S" --task hi --workspace "$T/unreadable" 2>/dev/null); rc=$?; [[ $rc -eq 0 && "$out" == *"args: --permission-mode auto -p -- hi"* ]]; ok unreadable-gitfile-keeps-trust $? 0; chmod 644 "$T/unreadable/.git"; fi
mkdir -p "$T/home/.sessions/wt"; printf 'gitdir: /x\n' >"$T/home/.sessions/wt/.git"
out=$(HOME="$T/home" FAKE=ok "$S" --task hi --workspace "$T/home/.sessions/wt"); ok sessions-trust-skip $? 0
[[ "$out" == *"--respect-workspace-trust false"* ]]; ok sessions-trust-argv $? 0
out=$(cd "$T/dash" && FAKE=ok "$S" --task hi --workspace -); ok dash-workspace-rc $? 0
[[ "$out" == *"cwd: $T/dash/-"* ]]; ok dash-workspace-cwd $? 0
FAKE=slow DEVIN_DELEGATE_TIMEOUT=1 "$S" --task x 2>/dev/null; ok timeout-rc $? 124
FAKE=ok DEVIN_DELEGATE_TIMEOUT=0 "$S" --task x >/dev/null 2>&1; ok zero-timeout-rc $? 2
FAKE=untrusted "$S" --task x 2>/dev/null; ok untrusted-rc $? 126
"$S" --check >/dev/null; ok check-rc $? 0
"$S" --stats 2>/dev/null; ok removed-flag-rc $? 2
timeout 5 "$S" --task </dev/null 2>/dev/null; rc=$?; [[ $rc -eq 2 ]]; ok missing-task-value-rc $rc 2
timeout 5 "$S" --workspace </dev/null 2>/dev/null; rc=$?; [[ $rc -eq 2 ]]; ok missing-workspace-value-rc $rc 2
out=$(FAKE=ok "$S" --task hi --workspace="$T"); ok workspace-equals-rc $? 0
[[ "$out" == *"cwd: $T"* ]]; ok workspace-equals-cwd $? 0
out=$(FAKE=ok "$S" --task x --workspace "" 2>&1); rc=$?
[[ $rc -eq 2 && "$out" != *"args:"* ]]; ok empty-workspace-refused $? 0
exit $fail
