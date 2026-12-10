#!/usr/bin/env bash
# Behaviour tests for gcp-vscode.sh.
#
# The script is run for real. Only the external `gcloud` binary is replaced by
# a recording stub placed first on PATH, so no Google Cloud call is made, no
# credentials are needed and nothing is billed.
#
# Usage: tests/gcp-vscode.test.sh

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/gcp-vscode.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/bin" "$WORK/home"
cat > "$WORK/bin/gcloud" <<'STUB'
#!/usr/bin/env bash
flat="${*//$'\n'/ }"
printf '%s\n' "$flat" >> "$STUB_LOG"
case "$flat" in
  "config get-value project")
    [[ -n "${STUB_CONFIG_PROJECT:-}" ]] && echo "$STUB_CONFIG_PROJECT"
    exit 0 ;;
  *"firewall-rules describe"*)
    [[ "${STUB_FIREWALL_EXISTS:-0}" == 1 ]]
    exit $? ;;
  *"instances describe"*)
    if [[ "${STUB_DESCRIBE_FAIL:-0}" == 1 ]]; then
      echo "ERROR: (gcloud.compute.instances.describe) not found" >&2
      exit 1
    fi
    echo "${STUB_IP:-203.0.113.7}" ;;
  *"compute ssh"*)
    if [[ "${STUB_SSH_FAIL:-0}" == 1 ]]; then
      echo "ssh: connect to host timed out" >&2
      exit 255
    fi
    echo "${STUB_SSH_OUTPUT:-CODE_SERVER_PASSWORD=synthetic-pass}" ;;
esac
exit 0
STUB
chmod +x "$WORK/bin/gcloud"

PASS=0
FAIL=0
OUT=""
RC=0
LOG="$WORK/gcloud.log"

# run_gcp [VAR=value ...] -- args...
run_gcp() {
  : > "$LOG"
  local envs=()
  while [[ $# -gt 0 && "$1" != "--" ]]; do envs+=("$1"); shift; done
  shift
  OUT=$(env -i HOME="$WORK/home" PATH="$WORK/bin:/usr/bin:/bin" STUB_LOG="$LOG" \
    "${envs[@]}" bash "$SCRIPT" "$@" 2>&1 < /dev/null)
  RC=$?
}

ok() { PASS=$((PASS + 1)); echo "  ok   $1"; }
bad() {
  FAIL=$((FAIL + 1))
  echo "  FAIL $1"
  echo "       exit=$RC output:"
  printf '%s\n' "${OUT//$'\n'/$'\n'         }" | sed 's/^/         /'
  echo "       gcloud calls:"
  sed 's/^/         /' "$LOG"
}

# check DESCRIPTION FAILURE_DETAIL -- command...  (passes when the command succeeds)
check() {
  local desc="$1" detail="$2"
  shift 3
  if "$@"; then ok "$desc"; else bad "$desc ($detail)"; fi
}

rc_is()    { [[ "$RC" == "$1" ]]; }
rc_not0()  { [[ "$RC" != "0" ]]; }
out_has()  { grep -qF -- "$1" <<< "$OUT"; }
call_has() { grep -qF -- "$1" "$LOG"; }
no_calls() { [[ ! -s "$LOG" ]]; }
call_lacks() { ! call_has "$1"; }

expect_rc()       { check "$2" "expected exit $1" -- rc_is "$1"; }
expect_nonzero()  { check "$1" "expected a non-zero exit" -- rc_not0; }
expect_out()      { check "$2" "output lacks: $1" -- out_has "$1"; }
expect_call()     { check "$2" "no gcloud call containing: $1" -- call_has "$1"; }
expect_no_call()  { check "$2" "unexpected gcloud call: $1" -- call_lacks "$1"; }
expect_no_calls() { check "$1" "gcloud was called" -- no_calls; }

P="GCP_PROJECT_ID=demo-project"

echo "help and argument handling"
run_gcp -- help
expect_rc 0 "help exits 0"
expect_out "create [name] [zone]" "help lists create"
expect_out "startup-script" "help lists startup-script"
expect_out "--dry-run" "help documents --dry-run"
run_gcp -- bogus-command
expect_nonzero "unknown command exits non-zero"
expect_out "Usage:" "unknown command still prints usage"

echo "project resolution"
run_gcp -- list
expect_nonzero "list without a project fails"
expect_out "No project set" "missing project explains how to set one"
run_gcp STUB_CONFIG_PROJECT=from-gcloud-config -- list
expect_rc 0 "list falls back to the gcloud config project"
expect_call "--project=from-gcloud-config" "fallback project is passed to gcloud"

echo "create"
run_gcp "$P" -- create my-vm europe-west2-a
expect_rc 0 "create succeeds"
expect_call "instances create my-vm" "create names the VM"
expect_call "--zone=europe-west2-a" "create honours the zone argument"
expect_call "--machine-type=e2-standard-4" "create uses the default machine type"
expect_call "--boot-disk-size=50GB" "create uses the default disk size"
expect_call "--tags=code-server" "create tags the VM for the firewall rule and list filter"
expect_call "--no-service-account" "create attaches no service account"
expect_call "startup-script=#!/bin/bash" "create sends the startup script as metadata"
expect_call "firewall-rules create allow-code-server" "create adds the firewall rule when missing"
expect_call "--source-ranges=0.0.0.0/0" "firewall defaults to open access"
run_gcp "$P" STUB_FIREWALL_EXISTS=1 -- create my-vm
expect_no_call "firewall-rules create" "create leaves an existing firewall rule alone"
run_gcp "$P" GCP_ALLOWED_CIDR=198.51.100.0/24 -- create my-vm
expect_call "--source-ranges=198.51.100.0/24" "GCP_ALLOWED_CIDR narrows the firewall rule"
run_gcp "$P" -- create "Bad_Name"
expect_nonzero "create rejects a name Compute Engine would refuse"
expect_out "Invalid VM name" "invalid name is explained"
expect_no_calls "invalid name never reaches gcloud"

echo "url"
run_gcp "$P" STUB_IP=203.0.113.9 -- url my-vm
expect_rc 0 "url succeeds"
expect_out "http://203.0.113.9:8080" "url prints the browser address"
run_gcp "$P" STUB_DESCRIBE_FAIL=1 -- url ghost-vm
expect_nonzero "url on a missing VM fails"
expect_out "ghost-vm" "url on a missing VM names the VM in an error message"

echo "password"
run_gcp "$P" -- password my-vm
expect_rc 0 "password succeeds"
expect_out "synthetic-pass" "password prints the credential"
expect_call "sudo cat /root/.code-server-credentials" "password reads the root-owned file with sudo"
run_gcp "$P" STUB_SSH_OUTPUT=NOT_READY -- password my-vm
expect_out "still installing" "password reports a VM that is still provisioning"
run_gcp "$P" STUB_SSH_FAIL=1 -- password my-vm
expect_nonzero "password fails when SSH fails"
expect_out "Could not SSH" "password explains an SSH failure"

echo "delete"
run_gcp "$P" -- delete my-vm
expect_out "Cancelled" "delete with no answer cancels instead of exiting silently"
expect_no_call "instances delete" "delete without confirmation never deletes"

echo "dry run"
run_gcp "$P" -- --dry-run delete demo-vm us-east1-b
expect_rc 0 "dry-run delete needs no confirmation"
expect_out "gcloud compute instances delete demo-vm" "dry-run prints the delete command"
OUT=$(env -i HOME="$WORK/home" PATH="$WORK/bin:/usr/bin:/bin" STUB_LOG="$LOG" bash "$ROOT/examples/dry-run-tour.sh" 2>&1); RC=$?
expect_rc 0 "examples/dry-run-tour.sh runs end to end"
expect_out "gcloud compute instances set-machine-type my-vscode-1" "tour covers resize"
expect_out "--source-ranges=203.0.113.4/32" "tour restricts the firewall rule"
# The tour pipes the startup script into `head`. Under pipefail that used to
# exit 141 (SIGPIPE) whenever head closed the pipe before the writer finished,
# which happened on roughly one run in ten, so repeat it.
TOUR_FAILS=0
for _ in $(seq 1 40); do
  env -i HOME="$WORK/home" PATH="$WORK/bin:/usr/bin:/bin" STUB_LOG="$LOG" bash "$ROOT/examples/dry-run-tour.sh" > /dev/null 2>&1 || TOUR_FAILS=$((TOUR_FAILS + 1))
done
OUT="tour failed $TOUR_FAILS of 40 runs"; RC=$TOUR_FAILS
expect_rc 0 "examples/dry-run-tour.sh never dies of SIGPIPE across 40 runs"
run_gcp "$P" -- --dry-run create demo-vm us-east1-b
expect_rc 0 "dry-run create succeeds"
expect_no_calls "dry-run never calls gcloud"
expect_out "gcloud compute instances create demo-vm" "dry-run prints the create command"
expect_out "--zone=us-east1-b" "dry-run prints the zone"
expect_out "firewall-rules create allow-code-server" "dry-run prints the firewall command"
run_gcp "$P" GCP_DRY_RUN=1 -- list
expect_rc 0 "GCP_DRY_RUN=1 behaves like --dry-run"
expect_no_calls "GCP_DRY_RUN=1 never calls gcloud"
run_gcp -- --dry-run list
expect_nonzero "dry-run still requires GCP_PROJECT_ID"

echo "startup script"
run_gcp -- startup-script
expect_rc 0 "startup-script prints the VM provisioning script"
expect_out "#!/bin/bash" "startup-script starts with a shebang"
expect_out "code-server" "startup-script installs code-server"
expect_out "setup_24.x" "startup-script installs Node.js 24 by default"
run_gcp GCP_NODE_MAJOR=22 -- startup-script
expect_out "setup_22.x" "GCP_NODE_MAJOR selects the Node.js line"
run_gcp GCP_NODE_MAJOR=latest -- startup-script
expect_nonzero "GCP_NODE_MAJOR must be a number"
run_gcp -- startup-script
printf '%s\n' "$OUT" > "$WORK/startup.sh"
check "startup script is valid bash" "syntax error" -- bash -n "$WORK/startup.sh"
touch "$WORK/marker"
OUT=$(GCP_VSCODE_MARKER="$WORK/marker" PATH="$WORK/bin:/usr/bin:/bin" bash "$WORK/startup.sh" 2>&1); RC=$?
expect_rc 0 "startup script exits cleanly when the VM is already provisioned"
expect_out "already provisioned" "startup script skips re-provisioning on reboot"

echo
echo "$PASS passed, $FAIL failed"
[[ "$FAIL" == 0 ]]
