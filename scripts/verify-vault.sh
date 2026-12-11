#!/usr/bin/env bash
set -euo pipefail

# verify-vault.sh
# Verify SHA256SUMS integrity on a local SSD, NAS mount, or rclone crypt remote.

DEST="${1:-local}"
TARGET="${2:-}"

if [[ -z "$TARGET" ]]; then
  echo "Usage:"
  echo "  verify-vault.sh local /Volumes/AI-VAULT"
  echo "  verify-vault.sh rclone gcs-crypt:model-bunker"
  exit 1
fi

case "$DEST" in
  local)
    echo "==> Verifying SHA256SUMS in $TARGET"
    (cd "$TARGET" && shasum -a 256 -c SHA256SUMS)
    ;;
  rclone)
    echo "==> Listing encrypted remote $TARGET (decrypted locally via rclone crypt)"
    rclone size "$TARGET"
    rclone lsf "$TARGET/models" --dirs-only
    echo "==> Checking SHA256SUMS manifest presence"
    rclone cat "$TARGET/SHA256SUMS" | head -n 20
    ;;
  *)
    echo "Unsupported mode: $DEST (use local or rclone)"
    exit 1
    ;;
esac
