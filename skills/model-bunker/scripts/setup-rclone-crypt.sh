#!/usr/bin/env bash
set -euo pipefail

# setup-rclone-crypt.sh
# Guided setup for a zero-knowledge rclone crypt remote wrapping GCS, Cloudflare R2, Backblaze B2, or AWS S3.
# Encrypts both filenames and file contents locally (XSalsa20-Poly1305) before upload.

command -v rclone >/dev/null 2>&1 || {
  echo "rclone is required. Install with: brew install rclone (macOS) or curl https://rclone.org/install.sh | sudo bash"
  exit 1
}

echo "=== Model Bunker: Zero-Knowledge rclone crypt Setup ==="
echo ""
echo "Why this matters:"
echo "  Default GCS / S3 / R2 encryption lets the cloud provider see filenames, hashes, and decrypt objects."
echo "  Wrapping your bucket in rclone crypt encrypts filenames and file chunks locally BEFORE upload."
echo ""
read -r -p "Existing base rclone remote name (e.g. gcs-raw, r2-raw, b2-raw, s3-raw): " BASE_REMOTE
read -r -p "Bucket and prefix path (e.g. my-private-ai-vault/bunker): " BUCKET_PATH
read -r -p "New encrypted remote name [vault-crypt]: " CRYPT_NAME
CRYPT_NAME="${CRYPT_NAME:-vault-crypt}"

if ! rclone listremotes | grep -qx "${BASE_REMOTE}:"; then
  echo ""
  echo "Base remote '${BASE_REMOTE}:' does not exist yet."
  echo "Run 'rclone config' first to create '${BASE_REMOTE}' (GCS, S3/R2, or B2), then re-run this script."
  exit 1
fi

echo ""
echo "Generating strong 256-bit local passphrases (NEVER stored on the cloud provider)..."
PW1=$(rclone password-gen 256 2>/dev/null || openssl rand -base64 32)
PW2=$(rclone password-gen 256 2>/dev/null || openssl rand -base64 32)

rclone config create "$CRYPT_NAME" crypt \
  remote="${BASE_REMOTE}:${BUCKET_PATH}" \
  filename_encryption=standard \
  directory_name_encryption=true \
  password="$(rclone obscure "$PW1")" \
  password2="$(rclone obscure "$PW2")"

echo ""
echo "=== DONE: Encrypted remote '${CRYPT_NAME}:' created ==="
echo ""
echo "+------------------------------------------------------------------+"
echo "| CRITICAL: SAVE THESE TWO KEYS OFFLINE RIGHT NOW                  |"
echo "| Store in an offline password manager or printed recovery sheet.  |"
echo "| If you lose them, neither you nor the cloud can recover backups. |"
echo "+------------------------------------------------------------------+"
echo "  PASSWORD  (key):  $PW1"
echo "  PASSWORD2 (salt): $PW2"
echo ""
echo "Next steps:"
echo "  1. Preview Tier 1 backup:"
echo "     ./scripts/vault-backup.sh --tier laptop --dest rclone --target ${CRYPT_NAME}:model-bunker --dry-run"
echo "  2. Run backup:"
echo "     ./scripts/vault-backup.sh --tier laptop --dest rclone --target ${CRYPT_NAME}:model-bunker"
echo "  3. Prove the cloud bucket is blind:"
echo "     ./scripts/verify-vault.sh blindness ${CRYPT_NAME}:model-bunker"
