<p align="center">
  <img src="assets/bunker-hero.png" alt="Model Bunker: Sovereign Open-Weight AI Archive" width="100%" />
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-111111?style=flat-square" alt="MIT License" /></a>
  <img src="https://img.shields.io/badge/catalog-16_Dec_2026_models-111111?style=flat-square" alt="16 Verified Models" />
  <img src="https://img.shields.io/badge/tiers-Laptop_%7C_Workstation_%7C_8--GPU-111111?style=flat-square" alt="3 Hardware Tiers" />
  <img src="https://img.shields.io/badge/cloud-rclone_crypt_zero--knowledge-111111?style=flat-square" alt="Zero-Knowledge Cloud" />
  <a href="https://saschaheyer.com/log/vault-offline-open-weight-models"><img src="https://img.shields.io/badge/interactive_guide-saschaheyer.com-111111?style=flat-square" alt="Interactive Guide" /></a>
</p>

<h3 align="center">
  $0.11 a month is the cheapest insurance policy against a disruptive AI law change.
</h3>

<p align="center">
  If open-weight hubs lock behind passport KYC tomorrow, do you actually own the models and runtimes you rely on?<br />
  Archive 16 live-verified December 2026 open-weight models <strong>plus the full offline toolchain</strong> (<code>llama.cpp</code>, <code>Ollama</code>, <code>mlx-lm</code>, <code>whisper.cpp</code>, <code>Pi</code>, vision projectors, Whisper ASR, and embeddings) to a <strong>USB NVMe SSD</strong>, a <strong>home NAS</strong>, or a <strong>zero-knowledge encrypted cloud bucket</strong> where Google, AWS, and Cloudflare see nothing but random noise.
</p>

---

## Why Model Bunker Exists

On December 9, 2026, U.S. lawmakers introduced the **TRACE Act (`H.R. 11301`)**, proposing banking-style KYC (legal name, phone number, payment card, and IP retention) to download open-weight models from U.S.-hosted hubs like Hugging Face and GitHub, with government photo ID required to upload fine-tunes ([full breakdown](https://saschaheyer.com/log/trace-act-kyc-for-open-weights)).

Whether that bill passes as written or mutates into repository takedowns and cloud hosting restrictions, the rule for builders is simple: **weights sitting on someone else's server are a rental, not an asset.**

Model Bunker gives you everything needed to lock in a self-contained, cryptographically verified, air-gap-ready local AI archive today:

- **Hardware-tiered December 2026 catalog (`manifest.json`)**: 16 verified abliterated and stock open-weight models clustered by the hardware needed to run them (`Laptop 94 GB`, `Workstation 197 GB`, `8-GPU / Cold Archive 2.86 TB`).
- **Auto rig-checker (`check-rig.sh`)**: detects your macOS/Linux RAM, NVIDIA VRAM, free disk space, and CLI tools, then tells you the exact tier and command to run.
- **One sync script (`vault-backup.sh`)**: pulls weights, vision projectors (`mmproj`), Whisper v3-turbo ASR, `nomic-embed-text-v1.5`, plus `llama.cpp`, `whisper.cpp`, `Ollama`, `mlx-lm` (Apple Silicon), and the `Pi` agent harness; writes cross-platform `SHA256SUMS` + an air-gapped `OFFLINE-RUNBOOK.md`; and mirrors to **USB SSD**, **Home NAS**, or **Zero-Knowledge Cloud**.
- **Built-in privacy guard + live blindness proof (`verify-vault.sh blindness`)**: blocks accidental plaintext cloud uploads and proves side-by-side that your cloud provider sees only random ciphertext.
- **Agent skill (`skills/model-bunker`)**: let Claude Code, Antigravity, Codex, or Cursor inspect your rig and build your bunker for you.

---

## Quick Start (60 Seconds)

<p align="center">
  <img src="assets/bunker-seal.gif" alt="Model Bunker animated steel vault lock and 3-tier archive summary" width="100%" />
</p>

### Option A: Let your coding agent build your bunker

Install the skill into Claude Code, Antigravity, Codex, or Cursor:

```bash
npx skills add SaschaHeyer/model-bunker
```

Then prompt your agent:

> "Use the model-bunker skill to inspect my RAM and disk space, recommend the right hardware tier, set up a zero-knowledge rclone crypt remote, and back up my open-weight models with SHA-256 verification."

### Option B: Run directly in your terminal

```bash
# 1. Install dependencies (macOS; on Linux use apt/dnf + https://rclone.org/install.sh)
brew install rclone rsync
uv tool install huggingface_hub

# 2. Clone Model Bunker
git clone https://github.com/SaschaHeyer/model-bunker.git
cd model-bunker

# 3. Inspect your RAM, VRAM, free drives, and get an exact tier recommendation
./scripts/check-rig.sh

# 4. Preview the download plan (zero bytes downloaded)
./scripts/vault-backup.sh --tier laptop --dry-run

# 5. Archive Tier 1 (~94 GB) to an external USB NVMe drive
./scripts/vault-backup.sh --tier laptop --dest local --target /Volumes/AI-VAULT

# 6. Verify SHA-256 integrity
./scripts/verify-vault.sh local /Volumes/AI-VAULT
```

Want to mirror straight to a **Synology / TrueNAS / Linux NAS** over SSH?

```bash
./scripts/vault-backup.sh --tier workstation --dest nas --target user@nas.local:/volume1/ai-vault
```

Need higher or lower quantization (`Q8_0` for 64 GB+ unified RAM, or `IQ3_S` for tighter disks)?

```bash
./scripts/vault-backup.sh --tier laptop --quant "*Q8_0*" --dest local --target /Volumes/AI-VAULT
```

---

## Pick Your Hardware Tier (`manifest.json`)

Every tier mixes **abliterated weights** (zero refusal tax for private research and authorized defensive security) with **stock unmodified weights** (clean base checkpoints for strict JSON tool loops and future offline fine-tuning), plus the **offline glue** (`mmproj`, `llama.cpp`, `Pi`) so the drive stays runnable completely air-gapped.

| Tier | CLI Flag | Target Hardware | Est. Size | GCS Archive Cost* | Best For |
| --- | --- | --- | --- | --- | --- |
| **Tier 1: Laptop & Single GPU** | `--tier laptop` | 16-32 GB RAM / 24 GB GPU | **~94 GB** | **~$0.11 / mo** | Daily local coding, vision, audio, and agent loops |
| **Tier 2: Mac Studio & Workstation** | `--tier workstation` | 48-128 GB unified RAM | **~200 GB** | **~$0.24 / mo** | Adds stock base weights, dense 27B/31B flagships, EU coding specialist, and `offline-pro-tools` |
| **Tier 3: 8-GPU Home Rig / Cold Archive** | `--tier cluster` | 256 GB-2 TB+ / 8x GPU rig | **~2.87 TB** | **~$3.44 / mo** | Frontier 320B to 2.8T MoE weights + `vLLM`/`SGLang`/`exo` pro survival stack |

*\*Estimated at-rest storage in Google Cloud Storage `ARCHIVE` class (`~$0.0012 / GB-mo`). Pair cold cloud storage with a local SSD or NAS for daily use so you never pay retrieval/egress fees.*

<details open>
<summary><strong>Tier 1: Laptop &amp; Single GPU (16-32 GB RAM) · ~94 GB (7 items)</strong></summary>

| Model ID | Model | Params | Size | RAM | Origin | Why It Made the Cut |
| --- | --- | --- | --- | --- | --- | --- |
| `qwen4-35b-ablit` | **Qwen4-35B-A3B** (Abliterated) | 35B MoE (3B active) + 20.5B SSD PLE | ~31 GB | 16-32 GB | CN · Apache 2.0 | #1 laptop coding &amp; agent model; 1M ctx + `mmproj-BF16` vision |
| `gemma4-26b-ablit` | **Gemma-4-26B-A4B** (Abliterated) | 26B MoE (4B active) | ~16 GB | 24 GB | US · Gemma | Fast 4B-active MoE alternative with strong vision |
| `gemma4-12b-ablit` | **Gemma-4-12B** (Abliterated) | 12B dense | ~8 GB | 16 GB | US · Gemma | Compact dense multimodal daily driver |
| `gemma4-e4b-ablit` | **Gemma-4-E4B** (Edge Audio + Vision) | E4B (~8.5B total w/ PLE) | ~5 GB | 8-16 GB | US · Gemma | Native 30s audio + vision + text on constrained laptops |
| `inkling2-stock` | **Inkling-2-Mini** (Stock) | 26B MoE | ~16 GB | 24 GB | US · Apache 2.0 | Fast U.S.-origin open-weight hedge |
| `gpt-oss-20b` | **gpt-oss-20B** (Stock MXFP4) | 20B | ~14 GB | 16 GB | US · Apache 2.0 | Compact U.S.-origin 16 GB reasoning workhorse |
| `offline-glue` | **Offline Glue Bundle** | Runtimes + ASR + Embeddings + Harness | ~4 GB | Any | OSS · MIT/Apache | Clones `llama.cpp`, `whisper.cpp`, `ollama`, `mlx-lm`, `pi` + pulls Whisper v3-turbo &amp; `nomic-embed-text-v1.5` |

</details>

<details>
<summary><strong>Tier 2: Mac Studio &amp; Pro Workstation (48-128 GB RAM) · ~197 GB (Tier 1 + 5 items)</strong></summary>

Includes everything in Tier 1 plus:

| Model ID | Model | Params | Size | RAM | Origin | Why It Made the Cut |
| --- | --- | --- | --- | --- | --- | --- |
| `qwen4-35b-stock` | **Qwen4-35B-A3B** (Stock) | 35B MoE (3B active) + 20.5B PLE | ~31 GB | 16-48 GB | CN · Apache 2.0 | Pristine unmodified weights for strict JSON &amp; LoRA fine-tuning |
| `gemma4-31b-ablit` | **Gemma-4-31B** (Abliterated) | 31B dense | ~20 GB | 32-48 GB | US · Gemma | Dense flagship multimodal reasoning and OCR without refusal tax |
| `gemma4-31b-stock` | **Gemma-4-31B** (Stock) | 31B dense | ~20 GB | 32-48 GB | US · Gemma | Reference UI-to-code, chart reading, and document model |
| `qwen38-27b-ablit` | **Qwen3.8-27B** (Abliterated) | 27B dense | ~17 GB | 24-32 GB | CN · Apache 2.0 | Battle-tested dense single-GPU fallback with native vision |
| `devstral2-stock` | **Devstral Small 2** (Stock) | 24B dense | ~15 GB | 24-32 GB | EU · Apache 2.0 | European coding-agent specialist tuned for multi-file diffs |

</details>

<details>
<summary><strong>Tier 3: 8-GPU Home Rig &amp; Cold Sovereign Archive (256 GB-2 TB+) · ~2.86 TB (4 frontier models)</strong></summary>

> **Honest caveat before pulling 2.86 TB:**
> 1. **"Fast" is a hosted API serving tier, not separate weights** (`GLM-5.3 Fast`, `Kimi K3.1 Pro Fast`, `DeepSeek V4.1 Flash Fast` serve the underlying weights below).
> 2. **If download KYC arrives, commercial cloud GPU hosts may restrict serving these weights too.** Do not archive Tier 3 assuming you can casually spin it up on a rented cloud cluster later. Pull Tier 3 specifically for an **8-GPU home rig**, **private colocation**, or **cold sovereign archive insurance** (`~$3.44/mo` in encrypted GCS Archive).

| Model ID | Model | Params | Est. Size | Hardware Needed | License | Role |
| --- | --- | --- | --- | --- | --- | --- |
| `glm-53-flash` | **GLM-5.3-Flash** | 320B MoE (18B active) | ~328 GB FP8 (~170 GB 4-bit) | 256 GB+ Mac Studio or 4-8x GPU | MIT | Natively multimodal (text, image, video), 1M ctx |
| `deepseek-v41-flash` | **DeepSeek-V4.1-Flash** | 552B MoE + 196B Engram (~748B total, 8-16B active) | ~380 GB 4-bit (~200 GB 2-bit) | 8-GPU home rig or 512 GB unified RAM | MIT | Fast build &amp; reasoning workhorse, native vision, 1M ctx |
| `glm-53-flagship` | **GLM-5.3 Flagship** | 753B MoE (38-40B active) | ~756 GB FP8 (~380 GB 4-bit) | 8-GPU home rig (8x 96 GB / 8x H100) | Custom Open | Frontier open coding, engineering &amp; security discovery |
| `kimi-k31-pro` | **Kimi K3.1 Pro** | 2.8T MoE (104B active) | ~1,400 GB MXFP4 | Multi-node / 8-GPU+ rig | Open-weight | Strongest open-weight frontier model (`MoonViT-V2`, 1M ctx) |

</details>

Want to pick individual models instead of a whole tier, or also archive pre-built Ollama and `llama.cpp` release binaries for zero-compiler air-gapped installs?

```bash
./scripts/vault-backup.sh --models "qwen4-35b-ablit,gemma4-31b-ablit,offline-glue" --with-binaries --dest local --target /Volumes/AI-VAULT
```

---

## Hardware Guide: Mac mini vs. Mac Studio

For local open-weight LLMs, **memory bandwidth (GB/s)** sets token generation speed and **unified RAM (GB)** caps the largest model you can run:

| Machine | Chip | Max RAM | Bandwidth | What It Runs From Model Bunker |
| --- | --- | --- | --- | --- |
| **Mac mini** | M5 Pro | 64 GB | 307 GB/s | Tier 1 + most of Tier 2 (`Qwen4-35B` Q4/Q6, `Gemma-4-31B` Q4). Good 24/7 headless server; skip if you already own a 48 GB M4 Pro laptop. |
| **Mac Studio** | **M5 Max** | **128 GB** | **~614 GB/s** | **Best value sweet spot:** ~2x faster tok/s than Mac mini; runs Tier 1 &amp; 2 at `Q8_0` with 64k-128k coding contexts simultaneously. |
| **Mac Studio** | **M5 Ultra** | **256-512 GB** | **1,200 GB/s** | **Crosses into Tier 3:** runs `GLM-5.3-Flash` (320B), `DeepSeek-V4.1-Flash` (748B 4-bit), and `GLM-5.3` (753B 4-bit) silently on a desk. |

**Rule of thumb:** spend your budget on unified RAM and chip bandwidth, not Apple's internal SSD upgrades. Keep internal storage at 1-2 TB and park your archive on an external **Thunderbolt 4/5 NVMe SSD**. Interactive bandwidth &amp; model-fit comparator: [saschaheyer.com/log/vault-offline-open-weight-models](https://saschaheyer.com/log/vault-offline-open-weight-models).

---

## The Cloud Privacy Trap: Does Google Know What Is in Your Bucket?

<p align="center">
  <img src="assets/cloud-blindness.gif" alt="Default GCS / S3 exposed glass crate transforming into a zero-knowledge sealed cipher monolith with rclone crypt" width="100%" />
</p>

People hear "Google Cloud Storage encrypts all data at rest with AES-256" and assume Google cannot see what is inside. **That is false.**

Default server-side encryption (SSE) protects against someone stealing a hard drive out of a data center. It does **not** blind Google, AWS, or Cloudflare:

| Encryption Mode | Filenames Hidden? | SHA-256 Masked? | Provider Locked Out? | Verdict |
| --- | --- | --- | --- | --- |
| **Default GCS / S3 (SSE)** | No (plaintext) | No (matches HF) | No (provider holds keys) | Not private from provider |
| **CMEK (Cloud KMS)** | No (plaintext) | No (matches HF) | No (key lives in KMS) | Key lifecycle control only |
| **CSEK (header key)** | No (plaintext) | Yes at rest | Partial (plaintext in cloud RAM) | Metadata still exposed |
| **Client-side `rclone crypt`** | **Yes (encrypted)** | **Yes (random noise)** | **Yes (keys stay local)** | **True zero-knowledge** |

With `rclone crypt`, both filenames and file chunks are encrypted locally on your machine using **NaCl SecretBox (`XSalsa20` + `Poly1305`)** before a single byte hits the wire. Your cloud bucket sees only opaque blobs with scrambled names.

### 5-Minute Zero-Knowledge Cloud Setup

1. Create a cold-storage bucket (GCS `ARCHIVE`, Cloudflare R2, Backblaze B2, or S3):

```bash
gcloud storage buckets create gs://your-private-ai-vault \
  --location=europe-west3 \
  --default-storage-class=ARCHIVE \
  --uniform-bucket-level-access
```

2. Create the raw remote (`gcs-raw`, `r2-raw`, `b2-raw`, or `s3-raw`) in `rclone config`. On a headless GCP VM or machine using `gcloud auth application-default login`, you can skip browser OAuth with:

```bash
rclone config create gcs-raw "google cloud storage" \
  project_number=<YOUR_PROJECT_NUMBER> \
  bucket_policy_only=true \
  env_auth=true \
  --non-interactive
```
3. Wrap it with local 256-bit zero-knowledge encryption:

```bash
./scripts/setup-rclone-crypt.sh
```

4. Stream encrypted chunks straight into the cloud (no double local disk usage, and built-in guard refuses non-`crypt` remotes unless explicitly confirmed):

```bash
./scripts/vault-backup.sh --tier laptop --dest rclone --target vault-crypt:model-bunker
```

5. **Prove your cloud provider is blind:**

```bash
./scripts/verify-vault.sh blindness vault-crypt:model-bunker
```

Output shows your local decrypted view (`Qwen4-35B-A3B-OBLITERATED.gguf`) right above the raw cloud bucket view (`9k3f8v2m1p7q4z0x6n8w5c2b1r`).

> **Critical recovery rule:** Save the two generated 256-bit passphrases (and `rclone.conf`) in an offline password manager or printed recovery sheet. Because Google cannot decrypt your bunker, neither can you if you lose those two keys.

---

## Restore, Tooling & Air-Gapped Survival

Backups are useless if you archive `.gguf` weights without the software required to load and run them offline. Passing `offline-glue` (included in Tier 1 & Tier 2) plus `--with-binaries` archives the entire runnable stack alongside your models:

| Layer | Included Automatically | Bundle / Flag | Why You Need It Air-Gapped |
| --- | --- | --- | --- |
| **GGUF Inference** | `ggml-org/llama.cpp` (+ pre-built release binary) | `offline-glue` + `--with-binaries` | Universal CPU/Metal/CUDA runner for every `.gguf` file |
| **Model Server** | `ollama/ollama` (+ `.dmg` / `.tar.zst` installer) | `offline-glue` + `--with-binaries` | Drop-in local OpenAI-compatible API server |
| **Apple Silicon MLX** | `ml-explore/mlx-lm` + `Blaizzy/mlx-vlm` | `offline-glue` + `offline-pro-tools` | Native high-bandwidth text &amp; vision inference on Mac mini / Mac Studio |
| **Coding Agent Harness** | `earendil-works/pi` | `offline-glue` | A raw model only chats; a harness gives it tools, bash, and file edits |
| **Vision, Voice &amp; RAG** | `mmproj-BF16.gguf`, `whisper.cpp` + `large-v3-turbo-q5_0`, `nomic-embed-text-v1.5`, `Kokoro-82M` TTS | `offline-glue` + `offline-pro-tools` | Complete offline vision, speech-to-text, text-to-speech, and vector search |
| **8-GPU &amp; Cluster Serving** | `vllm-project/vllm`, `sgl-project/sglang`, `exo-explore/exo` | `offline-pro-tools` | Runs Tier 3 FP8/MXFP4 safetensors on 8-GPU rigs or Thunderbolt 5 Mac Studio clusters |
| **Offline Fine-Tune &amp; Abliteration** | `unslothai/unsloth`, `p-e-w/heretic` | `offline-pro-tools` | Lets you LoRA fine-tune or abliterate archived stock base weights offline |
| **Local Browser UI** | `open-webui/open-webui` | `offline-pro-tools` | Full offline ChatGPT-style browser UI with RAG and voice |
| **Crypto &amp; Recovery Binaries** | Pre-built `rclone` + `age` binaries + `OFFLINE-RUNBOOK.md` + `SHA256SUMS` | `--with-binaries` | Decrypt and verify your vault on a fresh machine with zero internet access |

Every Model Bunker sync writes:

```text
/Volumes/AI-VAULT/
├── OFFLINE-RUNBOOK.md          # Exact air-gapped llama.cpp, Whisper, embeddings, Ollama & restore commands
├── SHA256SUMS                  # Verifiable checksums for every weight, .tar.gz repo archive, and binary
├── manifest.json               # Snapshot of exact repos, licenses, and hardware tiers
├── models/                     # Archived LLM weights + mmproj + whisper-large-v3-turbo + nomic-embed + kokoro-82m-tts
└── tools/
    ├── binaries/               # Pre-built air-gapped installers (--with-binaries)
    │   ├── macos-arm64/        # Ollama, llama.cpp, rclone, age (Apple Silicon)
    │   └── linux-amd64/        # Ollama (.tar.zst), llama.cpp, rclone, age (Linux x64)
    ├── llama.cpp.tar.gz        # Core (offline-glue): GGUF inference engine
    ├── whisper.cpp.tar.gz      # Core (offline-glue): local speech-to-text engine
    ├── ollama.tar.gz           # Core (offline-glue): local model server
    ├── mlx-lm.tar.gz           # Core (offline-glue): Apple Silicon MLX text runner
    ├── pi.tar.gz               # Core (offline-glue): open local coding-agent harness
    ├── vllm.tar.gz             # Pro (offline-pro-tools): multi-GPU Tier 3 serving
    ├── sglang.tar.gz           # Pro (offline-pro-tools): multi-GPU Tier 3 serving
    ├── mlx-vlm.tar.gz          # Pro (offline-pro-tools): Apple Silicon MLX vision runner
    ├── exo.tar.gz              # Pro (offline-pro-tools): Thunderbolt 5 Mac Studio clustering
    ├── unsloth.tar.gz          # Pro (offline-pro-tools): offline LoRA fine-tuning
    ├── heretic.tar.gz          # Pro (offline-pro-tools): offline abliteration
    └── open-webui.tar.gz       # Pro (offline-pro-tools): local ChatGPT-style browser UI
```

### Restore from encrypted cloud + verify SHA-256 in one command

```bash
./scripts/verify-vault.sh restore vault-crypt:model-bunker /Volumes/AI-VAULT-RESTORED
```

### Fix Ollama's context window for coding agents

Ollama defaults to a small context limit that silently breaks multi-file agent loops. Serve your archived weights with 64k context and quantized KV cache:

```bash
OLLAMA_CONTEXT_LENGTH=64000 OLLAMA_KV_CACHE_TYPE=q8_0 ollama serve
```

### The 3-2-1 Sovereign Setup

1. **Copy 1 (Fast Local):** External 1-4 TB USB NVMe SSD or home NAS for instant offline loading.
2. **Copy 2 (Offsite Cold Blind):** `rclone crypt` in GCS Archive (`~$0.11/mo` for Tier 1) or Cloudflare R2 (`$0` egress).
3. **Keys Offline:** Printed recovery card + offline password manager (never stored inside the cloud bucket).

---

## Companion Deep Dives

- **Interactive Vault Configurator & Full Guide:** [saschaheyer.com/log/vault-offline-open-weight-models](https://saschaheyer.com/log/vault-offline-open-weight-models)
- **Why Now (TRACE Act `H.R. 11301` & Open-Weight KYC):** [saschaheyer.com/log/trace-act-kyc-for-open-weights](https://saschaheyer.com/log/trace-act-kyc-for-open-weights)
- **Qwen 4 35B A3B Abliterated Architecture Deep Dive:** [saschaheyer.com/log/qwen-4-35b-uncensored-local](https://saschaheyer.com/log/qwen-4-35b-uncensored-local)

## Contributing & Disclaimer

PRs adding verified open-weight checkpoints, quantization globs, or new local runtimes to `manifest.json` are welcome. All archived weights remain subject to their upstream open-weight licenses (Apache 2.0, MIT, Gemma, or model-specific terms).

## License

MIT License. See [LICENSE](LICENSE).
