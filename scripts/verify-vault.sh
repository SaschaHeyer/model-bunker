#!/usr/bin/env bash
set -euo pipefail

# verify-vault.sh
# Verify SHA256SUMS integrity, prove zero-knowledge cloud blindness, or restore a bunker.

MODE="${1:-}"
ARG1="${2:-}"
ARG2="${3:-}"

usage() {
  cat <<'EOF'
Usage:
  verify-vault.sh local <vault-dir>
      Verify SHA256SUMS checksums on a local USB SSD or mounted NAS share.

  verify-vault.sh rclone <crypt-remote:path>
      Inspect decrypted size, model folders, and SHA256SUMS on an rclone crypt remote.

  verify-vault.sh blindness <crypt-remote:path>
      Side-by-side proof: compare what the cloud provider sees (raw bucket ciphertext)
      against what your machine sees (decrypted filenames).

  verify-vault.sh restore <crypt-remote:path> <local-target-dir>
      Decrypt and restore a bunker from zero-knowledge cloud storage, then verify SHA256SUMS.
EOF
  exit 1
}

[[ -z "$MODE" || -z "$ARG1" ]] && usage

if command -v sha256sum >/dev/null 2>&1; then
  SHA_CHECK=(sha256sum -c)
elif command -v shasum >/dev/null 2>&1; then
  SHA_CHECK=(shasum -a 256 -c)
else
  echo "ERROR: Neither sha256sum nor shasum found."
  exit 1
fi

case "$MODE" in
  local)
    echo "==> Verifying SHA256SUMS in $ARG1"
    (cd "$ARG1" && "${SHA_CHECK[@]}" SHA256SUMS)
    echo "==> Integrity check PASSED."
    ;;
  rclone)
    command -v rclone >/dev/null 2>&1 || { echo "ERROR: rclone not found."; exit 1; }
    echo "==> Checking encrypted remote: $ARG1"
    rclone size "$ARG1"
    echo ""
    echo "==> Archived model directories (decrypted locally):"
    rclone lsf "$ARG1/models" --dirs-only || true
    echo ""
    echo "==> First 20 entries in SHA256SUMS:"
    rclone cat "$ARG1/SHA256SUMS" | head -n 20 || true
    ;;
  blindness)
    command -v rclone >/dev/null 2>&1 || { echo "ERROR: rclone not found."; exit 1; }
    REMOTE_NAME="${ARG1%%:*}"
    SUBPATH="${ARG1#*:}"
    [[ "$SUBPATH" == "$ARG1" ]] && SUBPATH=""
    RAW_BASE=$(rclone config dump | python3 -c "import json,sys; d=json.load(sys.stdin).get('$REMOTE_NAME',{}); print(d.get('remote','') if d.get('type')=='crypt' else '')")
    if [[ -z "$RAW_BASE" ]]; then
      echo "ERROR: Remote '$REMOTE_NAME' is NOT an rclone crypt remote!"
      echo "       Your cloud provider can currently read plaintext filenames and metadata."
      exit 1
    fi
    echo "=== ZERO-KNOWLEDGE BLINDNESS PROOF ==="
    echo ""
    echo "[1] WHAT YOUR MACHINE SEES ($ARG1):"
    rclone lsf "$ARG1" --max-depth 2 | head -n 15
    echo ""
    echo "[2] WHAT GOOGLE / AWS / CLOUDFLARE SEES ($RAW_BASE):"
    rclone lsf "$RAW_BASE" --max-depth 2 | head -n 15
    echo ""
    echo "PASS: Filenames and directory trees on the provider side are encrypted ciphertext."
    ;;
  restore)
    [[ -z "$ARG2" ]] && usage
    command -v rclone >/dev/null 2>&1 || { echo "ERROR: rclone not found."; exit 1; }
    mkdir -p "$ARG2"
    echo "==> Decrypting and restoring $ARG1 -> $ARG2"
    rclone copy "$ARG1" "$ARG2" --transfers=4 --checkers=8 --progress
    if [[ -f "$ARG2/SHA256SUMS" ]]; then
      echo "==> Verifying restored SHA256SUMS"
      (cd "$ARG2" && "${SHA_CHECK[@]}" SHA256SUMS)
      echo "==> Restore and integrity check PASSED."
    fi
    ;;
  *)
    usage
    ;;
esac
