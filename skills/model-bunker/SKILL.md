---
name: model-bunker
description: Archive open-weight AI models (Qwen 4 35B, Gemma 4, DeepSeek V4.1, GLM 5.3, Kimi K3.1 Pro, and offline inference tools) to a local USB SSD, home NAS, or zero-knowledge encrypted cloud storage bucket (GCS/S3/R2/B2 via rclone crypt) with SHA-256 verification. Use whenever the user asks to back up open-weight models, build an offline AI vault, archive GGUF weights before restrictions, sync models to a NAS, or encrypt model backups for Google Cloud Storage or S3.
---

# Model Bunker

Build a verifiable, hardware-matched offline archive of open-weight AI models and mirror it to a local USB SSD, a home NAS over SSH, or a zero-knowledge encrypted cloud bucket (`rclone crypt`).

## When to use this skill

- The user wants to download and archive open-weight models (abliterated or stock) onto local storage, a NAS, or cloud storage.
- The user asks which open-weight models fit their laptop RAM, Mac Studio, or 8-GPU home rig.
- The user wants cloud backups of models where Google Cloud Storage, AWS S3, Cloudflare R2, or Backblaze B2 cannot inspect filenames, hashes, or payloads.
- The user wants to verify `SHA256SUMS` integrity on an existing model bunker.

## Core workflow

### 1. Inspect local hardware and disk space first

Before recommending or downloading anything, check the user's RAM/VRAM and free disk space so you do not fill their boot drive:

```bash
# macOS
sysctl -n hw.memsize | awk '{print int($1/1024/1024/1024) " GB RAM"}'
df -h

# Linux
free -h
nvidia-smi --query-gpu=name,memory.total --format=csv,noheader 2>/dev/null || true
df -h
```

Match the user to one of the three hardware tiers in `scripts/manifest.json`:

1. **`laptop` (~94 GB, 16-32 GB RAM):** `Qwen4-35B-A3B` abliterated (+ `mmproj-BF16`), `Gemma-4-26B-A4B`, `Gemma-4-12B`, `Gemma-4-E4B` (audio + vision), `Inkling-2-Mini`, `gpt-oss-20B`, plus `llama.cpp` and `Pi`.
2. **`workstation` (~197 GB, 48-128 GB RAM):** Everything in `laptop` plus stock `Qwen4-35B-A3B`, stock and abliterated `Gemma-4-31B`, `Qwen3.8-27B` abliterated, and `Devstral-Small-2-24B`.
3. **`cluster` (~2,864 GB, 256 GB-2 TB+ / 8-GPU home rig or cold archive):** `GLM-5.3-Flash` (320B, ~328 GB FP8), `DeepSeek-V4.1-Flash` (748B total, ~380 GB 4-bit), `GLM-5.3` (753B, ~756 GB FP8), and `Kimi K3.1 Pro` (2.8T, ~1.4 TB MXFP4).
   - **Always tell the user the Tier 3 caveat:** `"Fast"` variants are hosted API tiers, not separate weights. If download restrictions arrive, hosted cloud GPU providers may restrict serving them too. Only pull Tier 3 for an 8-GPU home rig, private colocation, or cold sovereign archive storage.

### 2. List the manifest and confirm the exact plan

Run the bundled script with `--list` and `--dry-run` first. Never start a multi-hundred-gigabyte download without showing the user the exact disk footprint and target path:

```bash
./scripts/vault-backup.sh --list
./scripts/vault-backup.sh --tier laptop --dest local --target /Volumes/AI-VAULT --dry-run
```

If the user wants specific models instead of a full tier, pass `--models id1,id2,...`.

### 3. Enforce true zero-knowledge encryption for cloud targets

If the user asks to back up to Google Cloud Storage, S3, R2, or Backblaze B2:

- Explain clearly that **default cloud SSE, CMEK, and CSEK are NOT zero-knowledge**: filenames and directory trees remain plaintext, and with SSE/CMEK the provider holds or hosts the keys.
- Require an `rclone crypt` wrapper remote (`filename_encryption=standard`, `directory_name_encryption=true`) so files are encrypted locally with XSalsa20-Poly1305 before leaving the machine.
- Use `./scripts/setup-rclone-crypt.sh` to create the encrypted wrapper remote, and remind the user to store both 256-bit passphrases offline (lost keys mean permanent data loss).
- `vault-backup.sh` automatically checks `rclone config dump` and warns if the destination remote is not of type `crypt`.

### 4. Execute the backup and verify integrity

```bash
# Local USB NVMe SSD
./scripts/vault-backup.sh --tier laptop --dest local --target /Volumes/AI-VAULT

# Home NAS over SSH (Synology / TrueNAS / Linux)
./scripts/vault-backup.sh --tier workstation --dest nas --target user@nas.local:/volume1/ai-vault

# Zero-knowledge encrypted GCS / R2 / B2 bucket
./scripts/vault-backup.sh --tier laptop --dest rclone --target vault-crypt:model-bunker
```

Always verify after sync completes:

```bash
./scripts/verify-vault.sh local /Volumes/AI-VAULT
# or
./scripts/verify-vault.sh rclone vault-crypt:model-bunker
```

### 5. Remind the user of Ollama context settings

When running archived models locally through Ollama, default context limits break coding agents. Recommend:

```bash
OLLAMA_CONTEXT_LENGTH=64000 OLLAMA_KV_CACHE_TYPE=q8_0 ollama serve
```

## Notes

- Community GGUF filenames on Hugging Face evolve quickly. Before running a large pull, inspect the repo's Files tab if a glob returns zero matches, and adjust `include` in `manifest.json` (`Q4_K_XL`, `Q4_K_M`, `Q8_0`, or `IQ3_S`).
- For 3-2-1 resilience, pair one local copy (USB NVMe SSD or home NAS for fast air-gapped loading) with one `rclone crypt` cloud copy in GCS Archive (`~$0.0012/GB-mo`) or Cloudflare R2 (`$0` egress).
- Full walkthrough and interactive configurator: https://saschaheyer.com/log/vault-offline-open-weight-models
