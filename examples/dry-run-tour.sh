#!/usr/bin/env bash
# Walk through the full gcp-vscode.sh lifecycle in dry-run mode.
#
# Nothing is created and nothing is billed: --dry-run prints the gcloud command
# each step would run. No gcloud install or Google Cloud login is needed.
#
# Usage: examples/dry-run-tour.sh [project-id]
#   project-id  any string; defaults to $GCP_PROJECT_ID, then "demo-project"

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export GCP_PROJECT_ID="${1:-${GCP_PROJECT_ID:-demo-project}}"
export GCP_ALLOWED_CIDR="${GCP_ALLOWED_CIDR:-203.0.113.4/32}"

step() {
  echo
  echo "=== $1"
  shift
  bash "$ROOT/gcp-vscode.sh" --dry-run "$@"
}

echo "Project: $GCP_PROJECT_ID   Port 8080 allowed from: $GCP_ALLOWED_CIDR"

step "1. Create a VM in London, reachable only from one address" create my-vscode-1 europe-west2-a
step "2. List VS Code VMs in the project" list
step "3. Look up the browser URL" url my-vscode-1 europe-west2-a
step "4. Read the generated password over SSH" password my-vscode-1 europe-west2-a
step "5. Move to a bigger machine type" resize my-vscode-1 e2-standard-8 europe-west2-a
step "6. Stop it at the end of the day" stop my-vscode-1 europe-west2-a
step "7. Start it again in the morning" start my-vscode-1 europe-west2-a
step "8. Delete it for good" delete my-vscode-1 europe-west2-a

echo
echo "=== What each VM runs on first boot (first 12 lines)"
bash "$ROOT/gcp-vscode.sh" startup-script | sed -n '1,12p'
