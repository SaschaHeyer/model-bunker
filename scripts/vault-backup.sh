#!/usr/bin/env bash
set -euo pipefail

# vault-backup.sh
# Archive open-weight AI models from manifest.json, write SHA256SUMS,
# and mirror to Local USB SSD, Home NAS (rsync/SSH), or Zero-Knowledge Cloud (rclone crypt).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="${VAULT_MANIFEST:-$SCRIPT_DIR/../manifest.json}"
[[ ! -f "$MANIFEST" && -f "$SCRIPT_DIR/manifest.json" ]] && MANIFEST="$SCRIPT_DIR/manifest.json"

TIER="laptop"
MODELS=""
DEST="local"
TARGET=""
STAGE_DIR="${VAULT_STAGE_DIR:-$HOME/model-bunker-stage}"
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage:
  vault-backup.sh --tier <laptop|workstation|cluster|all> --dest <local|nas|rclone> --target <dest>
  vault-backup.sh --models <id1,id2,...> --dest <local|nas|rclone> --target <dest>

Options:
  --tier      Preset hardware cluster from manifest.json (default: laptop)
  --models    Comma-separated model IDs from manifest.json (overrides --tier)
  --dest      local | nas | rclone
  --target    Destination path, user@nas:/path, or rclone crypt remote (e.g. gcs-crypt:model-bunker)
  --stage     Local staging folder (default: ~/model-bunker-stage)
  --dry-run   Print planned downloads, disk footprint, and sync command without downloading
  --list      Print all available tiers and model IDs from manifest.json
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
    print(f"  {k:12s} (~{gb:4d} GB)  {t['label']}")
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
    --dest) DEST="$2"; shift 2 ;;
    --target) TARGET="$2"; shift 2 ;;
    --stage) STAGE_DIR="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --list) list_manifest ;;
    -h|--help) usage ;;
    *) usage ;;
  esac
done

[[ ! -f "$MANIFEST" ]] && { echo "ERROR: manifest.json not found at $MANIFEST"; exit 1; }
[[ -z "$TARGET" && "$DRY_RUN" -eq 0 ]] && usage

# Resolve selected models from manifest.json
PLAN_JSON=$(python3 - "$MANIFEST" "$TIER" "$MODELS" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
tier = sys.argv[2]
explicit = [x.strip() for x in sys.argv[3].split(",") if x.strip()]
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
    selected.append(by_id[i])

print(json.dumps(selected))
PY
)

TOTAL_GB=$(python3 -c 'import json,sys; print(sum(x["size_gb"] for x in json.loads(sys.argv[1])))' "$PLAN_JSON")
echo "==> Model Bunker Plan"
echo "    Target:  $DEST -> ${TARGET:-<dry-run>}"
echo "    Staging: $STAGE_DIR"
echo "    Est size: ~${TOTAL_GB} GB"
python3 - "$PLAN_JSON" <<'PY'
import json, sys
for x in json.loads(sys.argv[1]):
    print(f"    - {x['id']:20s} ~{x['size_gb']:4d} GB  {x['repo']} ({x['include'] or 'git'})")
PY

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "==> Dry run complete. Re-run without --dry-run to execute."
  exit 0
fi

# Verify dependencies
command -v hf >/dev/null 2>&1 || { echo "ERROR: huggingface_hub CLI ('hf') not found. Install: uv tool install huggingface_hub"; exit 1; }
if [[ "$DEST" == "rclone" ]]; then
  command -v rclone >/dev/null 2>&1 || { echo "ERROR: rclone not found. Install: brew install rclone"; exit 1; }
  REMOTE_NAME="${TARGET%%:*}"
  REMOTE_TYPE=$(rclone config dump | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('$REMOTE_NAME',{}).get('type',''))" 2>/dev/null || true)
  if [[ "$REMOTE_TYPE" != "crypt" ]]; then
    echo "WARNING: rclone remote '$REMOTE_NAME' has type '${REMOTE_TYPE:-unknown}', NOT 'crypt'!"
    echo "         Uploading without a crypt remote exposes filenames and hashes to the cloud provider."
    read -r -p "Continue anyway? [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]] || exit 1
  fi
fi

mkdir -p "$STAGE_DIR/models" "$STAGE_DIR/tools"

# Execute downloads
python3 - "$PLAN_JSON" "$STAGE_DIR" <<'PY'
import json, os, subprocess, sys

items = json.loads(sys.argv[1])
stage = sys.argv[2]

def pull_hf(folder, repo, pattern):
    out_dir = os.path.join(stage, "models", folder)
    os.makedirs(out_dir, exist_ok=True)
    cmd = ["hf", "download", repo, "--local-dir", out_dir, "--include", "README.md", "--include", "LICENSE*"]
    if pattern:
        cmd.extend(["--include", pattern])
    print(f"==> Downloading {folder}: {repo} ({pattern})")
    subprocess.run(cmd, check=True)

for x in items:
    if x["repo"] == "git:llama.cpp+pi":
        for name, url in [
            ("llama.cpp", "https://github.com/ggml-org/llama.cpp.git"),
            ("pi", "https://github.com/earendil-works/pi.git"),
        ]:
            dst = os.path.join(stage, "tools", name)
            if not os.path.exists(dst):
                print(f"==> Cloning {name}")
                subprocess.run(["git", "clone", "--depth", "1", url, dst], check=True)
    else:
        pull_hf(x["id"], x["repo"], x.get("include", ""))
        if x.get("companion_repo"):
            pull_hf(f"{x['id']}-companion", x["companion_repo"], x.get("companion_include", ""))
PY

echo "==> Generating SHA256SUMS manifest"
(
  cd "$STAGE_DIR"
  find models -type f \( -name "*.gguf" -o -name "*.safetensors" -o -name "*.bin" \) -print0 \
    | sort -z \
    | xargs -0 shasum -a 256 > SHA256SUMS
)
cp "$MANIFEST" "$STAGE_DIR/manifest.json"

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
      --gcs-chunk-size=64M \
      --s3-chunk-size=64M \
      --progress
    ;;
  *)
    echo "Unsupported --dest: $DEST"
    exit 1
    ;;
esac

echo "==> Model Bunker sync complete: $DEST -> $TARGET"
