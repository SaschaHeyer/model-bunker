#!/usr/bin/env bash
set -euo pipefail

# check-rig.sh
# Inspect local RAM, GPU VRAM, free disk space, and required tools,
# then recommend the right Model Bunker hardware tier and exact next command.

echo "=== Model Bunker: Rig & Readiness Check ==="
echo ""

OS="$(uname -s)"
ARCH="$(uname -m)"
RAM_GB=0

if [[ "$OS" == "Darwin" ]]; then
  RAM_BYTES=$(sysctl -n hw.memsize 2>/dev/null || echo 0)
  RAM_GB=$(( RAM_BYTES / 1024 / 1024 / 1024 ))
  CPU=$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo "$ARCH")
  echo "  System:    macOS ($ARCH) · $CPU"
  echo "  Memory:    ${RAM_GB} GB unified RAM"
elif [[ "$OS" == "Linux" ]]; then
  RAM_KB=$(awk '/MemTotal/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
  RAM_GB=$(( RAM_KB / 1024 / 1024 ))
  echo "  System:    Linux ($ARCH)"
  echo "  Memory:    ${RAM_GB} GB system RAM"
else
  echo "  System:    $OS ($ARCH)"
fi

GPU_VRAM_GB=0
if command -v nvidia-smi >/dev/null 2>&1; then
  GPU_INFO=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader 2>/dev/null || true)
  if [[ -n "$GPU_INFO" ]]; then
    echo "  GPUs:"
    while IFS= read -r line; do
      echo "             $line"
    done <<< "$GPU_INFO"
    GPU_VRAM_MB=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | awk '{s+=$1} END {print int(s)}')
    GPU_VRAM_GB=$(( GPU_VRAM_MB / 1024 ))
  fi
fi

echo ""
echo "=== Free Disk Space ==="
df -h / | awk 'NR==1 || NR==2 {print "  " $0}'
if [[ "$OS" == "Darwin" ]] && ls /Volumes >/dev/null 2>&1; then
  for vol in /Volumes/*; do
    [[ "$vol" == "/Volumes/Macintosh HD" ]] && continue
    [[ -d "$vol" ]] && df -h "$vol" | awk 'NR==2 {print "  " $0}'
  done
elif [[ -d /mnt ]]; then
  for vol in /mnt/*; do
    [[ -d "$vol" ]] && df -h "$vol" | awk 'NR==2 {print "  " $0}'
  done
fi

echo ""
echo "=== Tooling Check ==="
check_bin() {
  local label="$1" bin="$2" hint="$3"
  if command -v "$bin" >/dev/null 2>&1; then
    printf "  [OK]      %-16s (%s)\n" "$label" "$(command -v "$bin")"
  else
    printf "  [MISSING] %-16s -> install: %s\n" "$label" "$hint"
  fi
}

if command -v hf >/dev/null 2>&1; then
  printf "  [OK]      %-16s (%s)\n" "hf CLI" "$(command -v hf)"
elif command -v huggingface-cli >/dev/null 2>&1; then
  printf "  [OK]      %-16s (%s)\n" "huggingface-cli" "$(command -v huggingface-cli)"
else
  printf "  [MISSING] %-16s -> install: %s\n" "hf CLI" "uv tool install huggingface_hub"
fi

check_bin "rclone" "rclone" "brew install rclone  (or https://rclone.org/install.sh)"
check_bin "rsync" "rsync" "brew install rsync / apt install rsync"
check_bin "git" "git" "xcode-select --install / apt install git"
check_bin "python3" "python3" "brew install python3 / apt install python3"

if command -v sha256sum >/dev/null 2>&1; then
  printf "  [OK]      %-16s (%s)\n" "sha256sum" "$(command -v sha256sum)"
elif command -v shasum >/dev/null 2>&1; then
  printf "  [OK]      %-16s (%s)\n" "shasum" "$(command -v shasum)"
else
  printf "  [MISSING] %-16s -> install coreutils or perl-Digest-SHA\n" "sha256"
fi

if command -v ollama >/dev/null 2>&1; then
  printf "  [OK]      %-16s (%s)\n" "ollama" "$(command -v ollama)"
else
  printf "  [OPT]     %-16s (optional local runner: https://ollama.com)\n" "ollama"
fi

# Tier recommendation
EFF_MEM=$RAM_GB
if (( GPU_VRAM_GB > EFF_MEM )); then
  EFF_MEM=$GPU_VRAM_GB
fi

REC_TIER="laptop"
REC_SIZE="~94 GB"
REC_NOTE="Fits 16-32 GB laptops and single 24 GB GPUs."
if (( EFF_MEM >= 240 )); then
  REC_TIER="cluster"
  REC_SIZE="~2.86 TB (or pick individual models)"
  REC_NOTE="Enough memory for multi-hundred-billion MoE models. Pair with Tier 1/2 for daily drivers."
elif (( EFF_MEM >= 48 )); then
  REC_TIER="workstation"
  REC_SIZE="~197 GB"
  REC_NOTE="Includes Tier 1 plus stock reference weights, Gemma-4-31B, Qwen3.8-27B, and Devstral Small 2."
fi

echo ""
echo "=== Recommended Tier ==="
echo "  Tier:      $REC_TIER ($REC_SIZE)"
echo "  Why:       $REC_NOTE"
echo ""
echo "=== Next Commands ==="
echo "  1. Preview download plan (zero bytes downloaded):"
echo "     ./scripts/vault-backup.sh --tier $REC_TIER --dry-run"
echo ""
echo "  2. Mirror to an external NVMe USB drive:"
echo "     ./scripts/vault-backup.sh --tier $REC_TIER --dest local --target /Volumes/AI-VAULT"
echo ""
echo "  3. Set up zero-knowledge encrypted cloud backup (GCS / R2 / B2 / S3):"
echo "     ./scripts/setup-rclone-crypt.sh"
echo "     ./scripts/vault-backup.sh --tier $REC_TIER --dest rclone --target vault-crypt:model-bunker"
