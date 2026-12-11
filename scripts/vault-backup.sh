#!/usr/bin/env bash
set -euo pipefail

# vault-backup.sh
# Archive open-weight AI models from manifest.json, write SHA256SUMS + OFFLINE-RUNBOOK.md,
# and mirror to Local USB SSD, Home NAS (rsync/SSH), or Zero-Knowledge Cloud (rclone crypt).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="${VAULT_MANIFEST:-$SCRIPT_DIR/../manifest.json}"
[[ ! -f "$MANIFEST" && -f "$SCRIPT_DIR/manifest.json" ]] && MANIFEST="$SCRIPT_DIR/manifest.json"

TIER="laptop"
MODELS=""
QUANT_OVERRIDE=""
DEST="local"
TARGET=""
STAGE_DIR="${VAULT_STAGE_DIR:-$HOME/model-bunker-stage}"
WITH_BINARIES=0
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage:
  vault-backup.sh --tier <laptop|workstation|cluster|all> --dest <local|nas|rclone> --target <dest>
  vault-backup.sh --models <id1,id2,...> --dest <local|nas|rclone> --target <dest>

Options:
  --tier           Preset hardware cluster from manifest.json (default: laptop)
  --models         Comma-separated model IDs from manifest.json (overrides --tier)
  --quant          Override Hugging Face include glob for GGUF repos (e.g. "*Q8_0*" or "*IQ3_S*")
  --with-binaries  Also download latest pre-built Ollama, llama.cpp, rclone & age binaries for current OS
  --dest           local | nas | rclone
  --target         Destination path, user@nas:/path, or rclone crypt remote (e.g. vault-crypt:model-bunker)
  --stage          Local staging folder (default: ~/model-bunker-stage)
  --dry-run        Print planned downloads, disk footprint, and sync command without downloading
  --list           Print all available tiers and model IDs from manifest.json
EOF
  exit 1
}

list_manifest() {
  python3 - "$MANIFEST" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
print("=== TIERS ===")
for k, t in m["tiers"].items():
    ids = set(t["models"])
    gb = sum(x["size_gb"] for x in m["models"] if x["id"] in ids)
    gcs = gb * 0.0012
    print(f"  {k:12s} (~{gb:4d} GB | ~${gcs:4.2f}/mo GCS Archive)  {t['label']}")
print("\n=== MODELS ===")
for x in m["models"]:
    print(f"  {x['id']:20s} {x['size_gb']:4d} GB  [{x['tier']:11s}] [{x['kind']:11s}]  {x['name']}  ({x['repo']})")
PY
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --tier) TIER="$2"; shift 2 ;;
    --models) MODELS="$2"; shift 2 ;;
    --quant) QUANT_OVERRIDE="$2"; shift 2 ;;
    --dest) DEST="$2"; shift 2 ;;
    --target) TARGET="$2"; shift 2 ;;
    --stage) STAGE_DIR="$2"; shift 2 ;;
    --with-binaries) WITH_BINARIES=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --list) list_manifest ;;
    -h|--help) usage ;;
    *) usage ;;
  esac
done

[[ ! -f "$MANIFEST" ]] && { echo "ERROR: manifest.json not found at $MANIFEST"; exit 1; }
[[ -z "$TARGET" && "$DRY_RUN" -eq 0 ]] && usage

# Resolve selected models from manifest.json
PLAN_JSON=$(python3 - "$MANIFEST" "$TIER" "$MODELS" "$QUANT_OVERRIDE" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
tier = sys.argv[2]
explicit = [x.strip() for x in sys.argv[3].split(",") if x.strip()]
quant_override = sys.argv[4].strip()
by_id = {x["id"]: x for x in m["models"]}

if explicit:
    ids = explicit
elif tier == "all":
    ids = [x["id"] for x in m["models"]]
elif tier in m["tiers"]:
    ids = m["tiers"][tier]["models"]
else:
    sys.stderr.write(f"Unknown tier: {tier}\n")
    sys.exit(1)

selected = []
for i in ids:
    if i not in by_id:
        sys.stderr.write(f"Unknown model id: {i}\n")
        sys.exit(1)
    item = dict(by_id[i])
    if quant_override and item.get("include") and ("Q4_" in item["include"] or "Q8_" in item["include"] or "GGUF" in item["repo"].upper()):
        item["include"] = quant_override
    selected.append(item)

print(json.dumps(selected))
PY
)

TOTAL_GB=$(python3 -c 'import json,sys; print(sum(x["size_gb"] for x in json.loads(sys.argv[1])))' "$PLAN_JSON")
GCS_COST=$(python3 -c 'import sys; print(f"{int(sys.argv[1]) * 0.0012:.2f}")' "$TOTAL_GB")
echo "==> Model Bunker Plan"
echo "    Target:      $DEST -> ${TARGET:-<dry-run>}"
echo "    Staging:     $STAGE_DIR"
echo "    Est size:    ~${TOTAL_GB} GB (GCS Archive ~\$${GCS_COST}/mo at rest)"
python3 - "$PLAN_JSON" <<'PY'
import json, sys
for x in json.loads(sys.argv[1]):
    if x["repo"].startswith("bundle:"):
        tools = ", ".join(r["name"] for r in x.get("git_repos", []))
        models = ", ".join(b["id"] for b in x.get("hf_bundles", []))
        print(f"    - {x['id']:20s} ~{x['size_gb']:4d} GB  tools:[{tools}] + models:[{models}]")
    else:
        print(f"    - {x['id']:20s} ~{x['size_gb']:4d} GB  {x['repo']} ({x['include'] or 'git'})")
PY

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "==> Dry run complete. Re-run without --dry-run to execute."
  exit 0
fi

# Verify Hugging Face CLI (support both new 'hf' and legacy 'huggingface-cli')
HF_BIN=""
if command -v hf >/dev/null 2>&1; then
  HF_BIN="hf"
elif command -v huggingface-cli >/dev/null 2>&1; then
  HF_BIN="huggingface-cli"
else
  echo "ERROR: huggingface_hub CLI ('hf') not found. Install: uv tool install huggingface_hub"
  exit 1
fi

# Verify cross-platform SHA-256 tool
if command -v sha256sum >/dev/null 2>&1; then
  SHA_CMD=(sha256sum)
elif command -v shasum >/dev/null 2>&1; then
  SHA_CMD=(shasum -a 256)
else
  echo "ERROR: Neither sha256sum nor shasum found."
  exit 1
fi

# Enforce zero-knowledge check for rclone targets
if [[ "$DEST" == "rclone" ]]; then
  command -v rclone >/dev/null 2>&1 || { echo "ERROR: rclone not found. Install: brew install rclone"; exit 1; }
  REMOTE_NAME="${TARGET%%:*}"
  REMOTE_TYPE=$(rclone config dump | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('$REMOTE_NAME',{}).get('type',''))" 2>/dev/null || true)
  if [[ "$REMOTE_TYPE" != "crypt" ]]; then
    echo "WARNING: rclone remote '$REMOTE_NAME' has type '${REMOTE_TYPE:-unknown}', NOT 'crypt'!"
    echo "         Uploading without a crypt remote exposes plaintext filenames and hashes to the cloud provider."
    echo "         Run ./scripts/setup-rclone-crypt.sh first for zero-knowledge storage."
    read -r -p "Continue anyway? [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]] || exit 1
  fi
fi

mkdir -p "$STAGE_DIR/models" "$STAGE_DIR/tools"

# Execute downloads
python3 - "$PLAN_JSON" "$STAGE_DIR" "$HF_BIN" <<'PY'
import json, os, subprocess, sys

items = json.loads(sys.argv[1])
stage = sys.argv[2]
hf_bin = sys.argv[3]

def pull_hf(folder, repo, pattern):
    out_dir = os.path.join(stage, "models", folder)
    os.makedirs(out_dir, exist_ok=True)
    cmd = [hf_bin, "download", repo, "--local-dir", out_dir, "--include", "README.md", "--include", "LICENSE*"]
    patterns = pattern if isinstance(pattern, list) else ([pattern] if pattern else [])
    for p in patterns:
        cmd.extend(["--include", p])
    print(f"==> Downloading {folder}: {repo} ({', '.join(patterns) or 'all'})")
    subprocess.run(cmd, check=True)

for x in items:
    if x["repo"].startswith("bundle:"):
        for repo_info in x.get("git_repos", []):
            tar_dst = os.path.join(stage, "tools", f"{repo_info['name']}.tar.gz")
            if not os.path.exists(tar_dst):
                tmp_clone = os.path.join(stage, "tools", f".tmp-{repo_info['name']}")
                if os.path.exists(tmp_clone):
                    subprocess.run(["rm", "-rf", tmp_clone], check=True)
                print(f"==> Archiving tool repo: {repo_info['name']} ({repo_info['url']})")
                subprocess.run(["git", "clone", "--depth", "1", repo_info["url"], tmp_clone], check=True)
                subprocess.run(["tar", "-czf", tar_dst, "-C", os.path.join(stage, "tools"), f".tmp-{repo_info['name']}"], check=True)
                subprocess.run(["rm", "-rf", tmp_clone], check=True)
            else:
                print(f"==> Tool archive already staged: {tar_dst}")
        for bundle in x.get("hf_bundles", []):
            pull_hf(bundle["id"], bundle["repo"], bundle["include"])
    else:
        pull_hf(x["id"], x["repo"], x.get("include", ""))
        if x.get("companion_repo"):
            pull_hf(f"{x['id']}-companion", x["companion_repo"], x.get("companion_include", ""))
PY

if [[ "$WITH_BINARIES" -eq 1 ]]; then
  echo "==> Downloading latest pre-built Ollama, llama.cpp, rclone & age binaries for $(uname -s)/$(uname -m)"
  mkdir -p "$STAGE_DIR/tools/binaries"
  python3 - "$STAGE_DIR/tools/binaries" <<'PY'
import json, os, platform, sys, urllib.request

out_dir = sys.argv[1]
sys_os = platform.system().lower()
arch = platform.machine().lower()

def fetch_latest_asset(repo, match_fn):
    url = f"https://api.github.com/repos/{repo}/releases?per_page=10"
    req = urllib.request.Request(url, headers={"User-Agent": "model-bunker/1.0"})
    with urllib.request.urlopen(req, timeout=20) as r:
        releases = json.loads(r.read().decode())
    for rel in releases:
        for a in rel.get("assets", []):
            name = a["name"]
            if match_fn(name.lower()):
                dst = os.path.join(out_dir, name)
                if not os.path.exists(dst):
                    print(f"    -> {repo} ({rel.get('tag_name')}): {name}")
                    urllib.request.urlretrieve(a["browser_download_url"], dst)
                else:
                    print(f"    -> {repo}: already staged ({name})")
                return name
    print(f"    -> {repo}: no matching prebuilt asset for {sys_os}/{arch}")
    return None

if sys_os == "darwin":
    fetch_latest_asset("ollama/ollama", lambda n: n == "ollama.dmg" or n == "ollama-darwin.tgz")
    fetch_latest_asset("ggml-org/llama.cpp", lambda n: "bin-macos-arm64" in n and (n.endswith(".tar.gz") or n.endswith(".zip")))
    fetch_latest_asset("rclone/rclone", lambda n: "osx-arm64.zip" in n)
    fetch_latest_asset("FiloSottile/age", lambda n: "darwin-arm64.tar.gz" in n and not n.endswith(".proof"))
elif sys_os == "linux":
    if arch in ("aarch64", "arm64"):
        fetch_latest_asset("ollama/ollama", lambda n: n in ("ollama-linux-arm64.tar.zst", "ollama-linux-arm64.tgz"))
        fetch_latest_asset("ggml-org/llama.cpp", lambda n: "bin-ubuntu-arm64" in n and (n.endswith(".tar.gz") or n.endswith(".zip")))
        fetch_latest_asset("rclone/rclone", lambda n: "linux-arm64.zip" in n)
        fetch_latest_asset("FiloSottile/age", lambda n: "linux-arm64.tar.gz" in n and not n.endswith(".proof"))
    else:
        fetch_latest_asset("ollama/ollama", lambda n: n in ("ollama-linux-amd64.tar.zst", "ollama-linux-amd64.tgz"))
        fetch_latest_asset("ggml-org/llama.cpp", lambda n: "bin-ubuntu-x64" in n and (n.endswith(".tar.gz") or n.endswith(".zip")))
        fetch_latest_asset("rclone/rclone", lambda n: "linux-amd64.zip" in n)
        fetch_latest_asset("FiloSottile/age", lambda n: "linux-amd64.tar.gz" in n and not n.endswith(".proof"))
PY
fi

echo "==> Generating SHA256SUMS manifest"
(
  cd "$STAGE_DIR"
  if find models tools -type f \( -name "*.gguf" -o -name "*.safetensors" -o -name "*.bin" -o -name "*.pth" -o -name "*.tar.gz" -o -name "*.tar.zst" -o -name "*.dmg" -o -name "*.tgz" -o -name "*.zip" \) | grep -q .; then
    find models tools -type f \( -name "*.gguf" -o -name "*.safetensors" -o -name "*.bin" -o -name "*.pth" -o -name "*.tar.gz" -o -name "*.tar.zst" -o -name "*.dmg" -o -name "*.tgz" -o -name "*.zip" \) -print0 \
      | sort -z \
      | xargs -0 "${SHA_CMD[@]}" > SHA256SUMS
  else
    : > SHA256SUMS
  fi
)

cp "$MANIFEST" "$STAGE_DIR/manifest.json"

# Write self-contained air-gapped runbook right inside the bunker
cat > "$STAGE_DIR/OFFLINE-RUNBOOK.md" <<'EOF'
# Model Bunker: Air-Gapped Offline Runbook

This file lives inside your bunker so you can verify, restore, and run every archived weight with zero internet access.

## 1. Verify file integrity

```bash
# Linux
sha256sum -c SHA256SUMS

# macOS
shasum -a 256 -c SHA256SUMS
```

## 2. Unpack & build llama.cpp offline (from tools/llama.cpp.tar.gz or tools/binaries/)

```bash
mkdir -p tools/llama.cpp && tar -xzf tools/llama.cpp.tar.gz --strip-components=1 -C tools/llama.cpp
cd tools/llama.cpp
cmake -B build
cmake --build build --config Release -j
```

## 3. Serve any archived GGUF model locally

```bash
./tools/llama.cpp/build/bin/llama-server \
  -m models/qwen4-35b-ablit/<model-file>.gguf \
  --mmproj models/qwen4-35b-ablit-companion/mmproj-BF16.gguf \
  -c 65536 -ngl 99 --port 8080
```

## 4. Import a GGUF into Ollama (with safe 64k coding-agent context)

```bash
cat > Modelfile <<'MF'
FROM ./models/qwen4-35b-ablit/<model-file>.gguf
PARAMETER num_ctx 65536
MF

ollama create qwen4-35b-bunker -f Modelfile
OLLAMA_CONTEXT_LENGTH=64000 OLLAMA_KV_CACHE_TYPE=q8_0 ollama serve
```

## 5. Run offline Whisper ASR (voice-to-text)

```bash
cd tools/whisper.cpp && cmake -B build && cmake --build build --config Release -j
./build/bin/whisper-cli -m ../../models/whisper-large-v3-turbo/ggml-large-v3-turbo-q5_0.bin -f audio.wav
```

## 6. Run offline RAG embeddings (nomic-embed-text-v1.5)

```bash
./tools/llama.cpp/build/bin/llama-server \
  -m models/nomic-embed-text-v1.5/nomic-embed-text-v1.5.Q8_0.gguf \
  --embeddings --port 8081
```

## 7. Restore from a zero-knowledge rclone crypt bucket

```bash
rclone copy vault-crypt:model-bunker /Volumes/AI-VAULT --progress
```
EOF

case "$DEST" in
  local)
    mkdir -p "$TARGET"
    echo "==> Syncing to local path: $TARGET"
    rsync -avhP --partial "$STAGE_DIR/" "$TARGET/"
    ;;
  nas)
    echo "==> Syncing to NAS over SSH: $TARGET"
    rsync -avhP --partial -e ssh "$STAGE_DIR/" "$TARGET/"
    ;;
  rclone)
    echo "==> Encrypting locally and streaming to rclone remote: $TARGET"
    rclone copy "$STAGE_DIR/" "$TARGET" \
      --transfers=4 \
      --checkers=8 \
      --progress
    ;;
  *)
    echo "Unsupported --dest: $DEST"
    exit 1
    ;;
esac

echo "==> Model Bunker sync complete: $DEST -> $TARGET"
echo "    Tip: verify integrity with ./scripts/verify-vault.sh"
