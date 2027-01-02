#!/usr/bin/env bash
# One gate: sensitive-file and empty-Markdown hygiene, OpenTofu fmt and validate, and pytest.
# No gitleaks. No AWS credentials required.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

# Prune directories this script creates. certifi ships cacert.pem, which the
# sensitive-file names would flag on a second local run.
echo "==> Hygiene: sensitive files"
FOUND="$(find . \
  \( -path "./.git" -o -path "./tools/net-drift-check/.venv" -o -name ".terraform" \) -prune -o \
  \( \
    -name ".env" -o \
    -name ".env.local" -o \
    -name ".env.production" -o \
    \( -name ".env.*" ! -name ".env.example" \) -o \
    -name "*.pem" -o \
    -name "*.key" -o \
    -name "*.p12" -o \
    -name "*.pfx" -o \
    -name "id_rsa" -o \
    -name "id_ed25519" \
  \) -print)"
if [ -n "$FOUND" ]; then
  echo "Potential sensitive files found:" >&2
  echo "$FOUND" >&2
  exit 1
fi
echo "No obvious sensitive files found."

echo "==> Hygiene: empty Markdown"
EMPTY_MD="$(find . \
  \( -path "./.git" -o -path "./tools/net-drift-check/.venv" -o -name ".terraform" \) -prune -o \
  -name "*.md" -type f -empty -print)"
if [ -n "$EMPTY_MD" ]; then
  echo "Empty Markdown files found:" >&2
  echo "$EMPTY_MD" >&2
  exit 1
fi
echo "No empty Markdown files found."

if command -v tofu >/dev/null 2>&1; then
  TF=tofu
elif command -v terraform >/dev/null 2>&1; then
  TF=terraform
else
  echo "ERROR: neither 'tofu' nor 'terraform' is installed." >&2
  exit 1
fi

echo "==> IaC: $TF fmt -check"
$TF fmt -check -recursive iac

echo "==> IaC: validate environments/dev"
( cd iac/environments/dev && $TF init -backend=false -input=false >/dev/null && $TF validate )

echo "==> Tool: pytest"
(
  cd tools/net-drift-check
  # Use an isolated venv so the local gate works without a system pip.
  if [ ! -d .venv ]; then python3 -m venv .venv; fi
  # shellcheck disable=SC1091
  . .venv/bin/activate
  python -m pip install -q -r requirements.txt
  python -m pytest -q
)

echo "==> All checks passed."
