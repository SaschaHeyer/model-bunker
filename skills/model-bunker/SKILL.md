---
name: model-bunker
description: Archive open-weight AI models (Qwen 4 35B, Gemma 4, DeepSeek V4.1, GLM 5.3, Kimi K3.1 Pro, plus llama.cpp and Pi) to a local USB SSD, home NAS, or zero-knowledge encrypted cloud bucket (GCS/S3/R2/B2 via rclone crypt) with SHA-256 verification and an air-gapped offline runbook. Use whenever the user asks to back up open-weight models, build an offline AI vault or model bunker, check which models fit their hardware, archive GGUF weights before restrictions, sync models to a NAS, or encrypt model backups so Google Cloud Storage or AWS S3 cannot inspect them.
---

# Model Bunker

Build a verifiable, hardware-matched, air-gap-ready archive of open-weight AI models and mirror it to a local USB SSD, a home NAS over SSH, or a zero-knowledge encrypted cloud bucket (`rclone crypt`).

## When to use this skill

- The user wants to download and archive open-weight models (abliterated or stock) onto local storage, a NAS, or cloud storage.
- The user asks which open-weight models fit their laptop RAM, Mac Studio, or 8-GPU home rig.
- The user wants cloud backups of models where Google Cloud Storage, AWS S3, Cloudflare R2, or Backblaze B2 cannot inspect filenames, hashes, or payloads.
- The user wants to verify `SHA256SUMS`, prove cloud blindness, or restore a bunker from encrypted cloud storage.

## Core workflow

### 1. Run the rig check first

Before recommending or downloading anything, run the bundled hardware & tooling check so you know exact RAM/VRAM, free disk space (including external drives), and installed CLIs:

```bash
./scripts/check-rig.sh
```

Match the user to one of the three hardware tiers in `scripts/manifest.json`:

1. **`laptop` (~94 GB, 16-32 GB RAM):** `Qwen4-35B-A3B` abliterated (+ `mmproj-BF16`), `Gemma-4-26B-A4B`, `Gemma-4-12B`, `Gemma-4-E4B` (audio + vision), `Inkling-2-Mini`, `gpt-oss-20B`, plus the full `offline-glue` bundle (`llama.cpp`, `whisper.cpp`, `ollama`, `mlx-lm`, `pi`, Whisper `large-v3-turbo`, and `nomic-embed-text-v1.5`).
2. **`workstation` (~200 GB, 48-128 GB RAM):** Everything in `laptop` plus stock `Qwen4-35B-A3B`, stock and abliterated `Gemma-4-31B`, `Qwen3.8-27B` abliterated, `Devstral-Small-2-24B`, and `offline-pro-tools` (`vllm`, `sglang`, `mlx-vlm`, `exo`, `unsloth`, `heretic`, `open-webui`, `Kokoro-82M` TTS).
3. **`cluster` (~2.87 TB, 256 GB-2 TB+ / 8-GPU home rig or cold archive):** `GLM-5.3-Flash` (320B, ~328 GB FP8), `DeepSeek-V4.1-Flash` (748B total, ~380 GB 4-bit), `GLM-5.3` (753B, ~756 GB FP8), `Kimi K3.1 Pro` (2.8T, ~1.4 TB MXFP4), plus `offline-pro-tools`. Pass `--with-binaries` to also archive pre-built `Ollama`, `llama.cpp`, `rclone`, and `age` binaries.
   - **Always tell the user the Tier 3 caveat:** `"Fast"` variants are hosted API tiers, not separate weights. If download KYC arrives, commercial cloud GPU hosts may restrict serving these weights too. Only pull Tier 3 for an 8-GPU home rig, private colocation, or cold sovereign archive storage.

### 2. Preview the exact plan with `--list` and `--dry-run`

Never start a large download without showing the user the exact disk footprint, GCS cost estimate, and target path:

```bash
./scripts/vault-backup.sh --list
./scripts/vault-backup.sh --tier laptop --dest local --target /Volumes/AI-VAULT --dry-run
```

Optional overrides:
- `--models id1,id2,...` to archive specific models only.
- `--quant "*Q8_0*"` or `--quant "*IQ3_S*"` to override the default GGUF quantization glob.

### 3. Enforce true zero-knowledge encryption for cloud targets

If the user asks to back up to Google Cloud Storage, AWS S3, Cloudflare R2, or Backblaze B2:

- Explain clearly that **default cloud SSE, CMEK, and CSEK are NOT zero-knowledge**: filenames stay plaintext, and with SSE/CMEK the provider holds or hosts the keys.
- Require an `rclone crypt` wrapper remote (`filename_encryption=standard`, `directory_name_encryption=true`) so files are encrypted locally with XSalsa20-Poly1305 before upload.
- Use `./scripts/setup-rclone-crypt.sh` to create the encrypted remote, and remind the user to save both 256-bit passphrases offline (lost keys mean permanent data loss).
- `vault-backup.sh` inspects `rclone config dump` before syncing and stops with a warning if the target remote is not of type `crypt`.

### 4. Execute backup, verify integrity, and prove cloud blindness

Every sync automatically writes `SHA256SUMS`, `manifest.json`, and an air-gapped `OFFLINE-RUNBOOK.md` into the bunker root.

```bash
# Local USB NVMe SSD
./scripts/vault-backup.sh --tier laptop --dest local --target /Volumes/AI-VAULT

# Home NAS over SSH (Synology / TrueNAS / Linux)
./scripts/vault-backup.sh --tier workstation --dest nas --target user@nas.local:/volume1/ai-vault

# Zero-knowledge encrypted GCS / R2 / B2 / S3 bucket
./scripts/vault-backup.sh --tier laptop --dest rclone --target vault-crypt:model-bunker
```

Verify after sync completes:

```bash
# Verify local or mounted NAS checksums
./scripts/verify-vault.sh local /Volumes/AI-VAULT

# Verify encrypted cloud remote + prove the provider only sees ciphertext
./scripts/verify-vault.sh rclone vault-crypt:model-bunker
./scripts/verify-vault.sh blindness vault-crypt:model-bunker

# Restore from encrypted cloud and verify SHA256SUMS
./scripts/verify-vault.sh restore vault-crypt:model-bunker /Volumes/AI-VAULT-RESTORED
```

### 5. Remind the user of Ollama context defaults

When serving archived weights locally through Ollama, bump the context window and quantize the KV cache so coding agents do not silently truncate context:

```bash
OLLAMA_CONTEXT_LENGTH=64000 OLLAMA_KV_CACHE_TYPE=q8_0 ollama serve
```

## Notes

- Community GGUF filenames on Hugging Face evolve quickly. If a repo glob matches zero files, inspect the repo's Files tab and pass `--quant` or adjust `include` in `manifest.json`.
- For 3-2-1 resilience, pair one fast local copy (USB NVMe SSD or home NAS) with one `rclone crypt` cloud copy in GCS Archive (`~$0.0012/GB-mo`) or Cloudflare R2 (`$0` egress).
- Full walkthrough and interactive configurator: https://saschaheyer.com/log/vault-offline-open-weight-models
