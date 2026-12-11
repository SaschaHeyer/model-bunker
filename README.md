# Model Bunker

Archive the best open-weight AI models of December 2026 to an external USB SSD, a home NAS, or a zero-knowledge encrypted cloud bucket before download KYC gates or repository takedowns make anonymous access painful.

Includes a curated 3-tier hardware manifest (`manifest.json`), one-command backup and integrity verification scripts, a guided `rclone crypt` zero-knowledge setup, and an installable agent skill so your coding agent can build and verify your bunker for you.

Full deep dive and interactive vault configurator: https://saschaheyer.com/log/vault-offline-open-weight-models

## Install as an Agent Skill

Let your coding agent inspect your hardware, pick the right model tier, configure zero-knowledge cloud encryption, and run the backup with SHA-256 verification:

```bash
npx skills add SaschaHeyer/model-bunker
```

Then ask your agent:

> "Use the model-bunker skill to check my RAM and disk space, recommend the right tier, and back up my open-weight AI vault to my NAS and encrypted GCS bucket."

## Quick Start (CLI)

```bash
# 1. Install dependencies (macOS)
brew install rclone rsync
uv tool install huggingface_hub

# 2. Clone the repo
git clone https://github.com/SaschaHeyer/model-bunker.git
cd model-bunker

# 3. List all tiers and verified models
./scripts/vault-backup.sh --list

# 4. Preview a download plan (no files downloaded yet)
./scripts/vault-backup.sh --tier laptop --dest local --target /Volumes/AI-VAULT --dry-run

# 5. Back up Tier 1 (~94 GB) to an external NVMe USB drive
./scripts/vault-backup.sh --tier laptop --dest local --target /Volumes/AI-VAULT

# 6. Mirror to a home NAS over SSH
./scripts/vault-backup.sh --tier workstation --dest nas --target user@nas.local:/volume1/ai-vault

# 7. Verify SHA-256 integrity
./scripts/verify-vault.sh local /Volumes/AI-VAULT
```

## The 3-Tier Open-Weight Catalog (`manifest.json`)

Every model in `manifest.json` is clustered by the hardware needed to actually run it, mixing **abliterated** checkpoints (zero refusal tax for private research and defensive security) with **stock** unmodified checkpoints (pristine base weights for strict tool calling and offline fine-tuning).

### Tier 1: Laptop & Single GPU (16-32 GB RAM) · ~94 GB

Daily-driver coding, vision, audio, and reasoning models that run directly on consumer laptops, 16-32 GB Apple Silicon, or a single 24 GB GPU.

| ID | Model | Params | Est. Size | RAM Needed | Origin & License | Role |
| --- | --- | --- | --- | --- | --- | --- |
| `qwen4-35b-ablit` | Qwen4-35B-A3B (Abliterated) | 35B MoE (3B active) + 20.5B SSD PLE | ~31 GB | 16-32 GB | CN · Apache 2.0 | #1 laptop coding, agent, and reasoning model with 1M ctx + vision (`mmproj-BF16`) |
| `gemma4-26b-ablit` | Gemma-4-26B-A4B (Abliterated) | 26B MoE (4B active) | ~16 GB | 24 GB | US · Gemma | Fast 4B-active MoE alternative with strong multimodal vision |
| `gemma4-12b-ablit` | Gemma-4-12B (Abliterated) | 12B dense | ~8 GB | 16 GB | US · Gemma | Compact dense multimodal daily driver |
| `gemma4-e4b-ablit` | Gemma-4-E4B (Edge Audio + Vision) | E4B (~8.5B total w/ PLE) | ~5 GB | 8-16 GB | US · Gemma | Native 30s audio + vision + text on constrained laptops |
| `inkling2-stock` | Inkling-2-Mini (26B Stock) | 26B MoE | ~16 GB | 24 GB | US · Apache 2.0 | Fast U.S.-origin open-weight hedge |
| `gpt-oss-20b` | gpt-oss-20B (Stock MXFP4) | 20B | ~14 GB | 16 GB | US · Apache 2.0 | Compact U.S.-origin reasoning workhorse |
| `offline-glue` | Offline Glue (`llama.cpp` + `Pi`) | Runtime + Agent Harness | ~4 GB | Any | OSS · MIT / Apache | Keeps archived weights runnable completely air-gapped |

### Tier 2: Mac Studio & Pro Workstation (48-128 GB RAM) · ~197 GB

Includes all of Tier 1 plus unmodified stock base weights, dense 27B/31B flagships, and a European coding-agent specialist.

| ID | Model | Params | Est. Size | RAM Needed | Origin & License | Role |
| --- | --- | --- | --- | --- | --- | --- |
| `qwen4-35b-stock` | Qwen4-35B-A3B (Stock) | 35B MoE (3B active) + 20.5B PLE | ~31 GB | 16-48 GB | CN · Apache 2.0 | Pristine unmodified weights for strict JSON tool loops and LoRA fine-tuning |
| `gemma4-31b-ablit` | Gemma-4-31B (Abliterated) | 31B dense | ~20 GB | 32-48 GB | US · Gemma | Dense flagship multimodal reasoning and OCR without refusal tax |
| `gemma4-31b-stock` | Gemma-4-31B (Stock) | 31B dense | ~20 GB | 32-48 GB | US · Gemma | Reference UI-to-code, chart reading, and document model |
| `qwen38-27b-ablit` | Qwen3.8-27B (Abliterated) | 27B dense | ~17 GB | 24-32 GB | CN · Apache 2.0 | Mature dense single-GPU fallback with native vision |
| `devstral2-stock` | Devstral Small 2 (24B Stock) | 24B dense | ~15 GB | 24-32 GB | EU · Apache 2.0 | European coding-agent specialist tuned for multi-file diffs |

### Tier 3: 8-GPU Home Rig & Cold Sovereign Archive (256 GB-2 TB+) · ~2,864 GB

Frontier multi-hundred-billion and multi-trillion open-weight models.

> **Important caveat on cloud GPU hosting:** Models like `GLM-5.3 Fast`, `Kimi K3.1 Pro Fast`, and `DeepSeek V4.1 Flash Fast` are hosted API serving tiers, not separate model weights. Their underlying open weights below are too large for a normal laptop. If U.S. KYC rules restrict downloading these weights, commercial cloud GPU hosts may restrict hosting them as well. Archive Tier 3 only if you plan to build an **8-GPU home rig**, run **private colocation hardware**, or want **cold sovereign archive insurance** (~$3.44/month in encrypted GCS Archive storage for the full ~2.86 TB tier).

| ID | Model | Params | Est. Size | Hardware Needed | Origin & License | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| `glm-53-flash` | GLM-5.3-Flash | 320B MoE (18B active) | ~328 GB FP8 (~170 GB 4-bit) | 256 GB+ Mac Studio or 4-8x GPU | CN · MIT | Natively multimodal (text, image, video) with 1M context |
| `deepseek-v41-flash` | DeepSeek-V4.1-Flash | 552B MoE + 196B Engram (~748B total, 8-16B active) | ~380 GB 4-bit (~200 GB 2-bit) | 8-GPU home rig or 512 GB unified RAM | CN · MIT | Fast reasoning and build workhorse with native vision and 1M context |
| `glm-53-flagship` | GLM-5.3 Flagship | 753B MoE (38-40B active) | ~756 GB FP8 (~380 GB 4-bit) | 8-GPU home rig (8x 96 GB / 8x H100) | CN · Custom Open | Frontier coding, long-horizon engineering, and security discovery |
| `kimi-k31-pro` | Kimi K3.1 Pro | 2.8T MoE (104B active) | ~1,400 GB MXFP4 | Multi-node / 8-GPU+ enterprise rig | CN · Open-weight | Strongest open-weight frontier model with native MoonViT-V2 vision and 1M ctx |

## Zero-Knowledge Cloud Backups: Does Google Know What Is in Your Bucket?

Default server-side encryption (SSE) on Google Cloud Storage, AWS S3, and Cloudflare R2 protects against someone stealing a physical drive from a data center. It does **not** prevent the cloud provider from knowing what you stored.

| Encryption Mode | Filenames Hidden? | SHA-256 Masked? | Cloud Provider Locked Out? | Verdict |
| --- | --- | --- | --- | --- |
| Default GCS / S3 (SSE) | No (plaintext) | No (exact match) | No (provider holds keys) | Not private from provider |
| CMEK (Cloud KMS) | No (plaintext) | No (exact match) | No (key lives in Cloud KMS) | Key lifecycle control only |
| CSEK (per-request header key) | No (plaintext) | Yes at rest | Partial (plaintext in cloud RAM) | Metadata still exposed |
| **Client-side `rclone crypt`** | **Yes (encrypted)** | **Yes (random noise)** | **Yes (keys never uploaded)** | **True zero-knowledge** |

With `rclone crypt`, both filenames and file contents are encrypted locally on your machine using **NaCl SecretBox (`XSalsa20` + `Poly1305`)** before a single byte touches the network. Google Cloud Storage sees only opaque random blobs with random names.

### Guided Zero-Knowledge Setup (5 Minutes)

1. Create a cold-storage bucket (GCS `ARCHIVE` class is ~$0.0012/GB-month, roughly `$0.11/month` for Tier 1's 94 GB):

```bash
gcloud storage buckets create gs://your-private-ai-vault \
  --location=europe-west3 \
  --default-storage-class=ARCHIVE \
  --uniform-bucket-level-access
```

2. Create the base cloud remote (`gcs-raw`, `r2-raw`, or `b2-raw`) with `rclone config`.
3. Wrap it in a zero-knowledge `crypt` remote using the included helper:

```bash
./scripts/setup-rclone-crypt.sh
```

4. Back up directly into the encrypted remote (streams encrypted chunks without doubling local disk usage):

```bash
./scripts/vault-backup.sh --tier laptop --dest rclone --target vault-crypt:model-bunker
```

5. Verify the remote:

```bash
./scripts/verify-vault.sh rclone vault-crypt:model-bunker
```

**Safety check built in:** `vault-backup.sh` inspects your `rclone` remote type before uploading and warns you if the target remote is not of type `crypt`.

**Recovery rule:** Store your two generated 256-bit `rclone crypt` passphrases (and `rclone.conf`) in an offline password manager or printed recovery sheet. Neither Google nor anyone else can decrypt your vault if you lose them.

## Running Archived Models with Ollama (Context Fix)

Ollama defaults to a small context window that silently breaks multi-file coding agents. Bump the context length and quantize the KV cache when serving archived weights:

```bash
OLLAMA_CONTEXT_LENGTH=64000 OLLAMA_KV_CACHE_TYPE=q8_0 ollama serve
```

## Repo Structure

```text
model-bunker/
├── README.md
├── LICENSE
├── manifest.json                     # 16 verified Dec 2026 models across 3 hardware tiers
├── scripts/
│   ├── vault-backup.sh               # Pull from HF/git, write SHA256SUMS, sync to SSD/NAS/rclone
│   ├── setup-rclone-crypt.sh         # Guided 256-bit zero-knowledge rclone crypt wrapper
│   └── verify-vault.sh               # Verify SHA256SUMS locally or inspect encrypted remote
└── skills/
    └── model-bunker/                 # Agent skill installable via `npx skills add`
        ├── SKILL.md
        └── scripts/
```

## License

MIT License. See [LICENSE](LICENSE).
