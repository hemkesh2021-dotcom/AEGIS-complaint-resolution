#!/usr/bin/env bash
# Download the inference files mounted by docker-compose.yml. No Hub login needed.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/../models/complaint_classifier"
REVISION="459bf1056b7a10e01651b948ec4a161b8fb269ec"
BASE="https://huggingface.co/Hemkesh26/aegis-complaint-classifier/resolve/$REVISION"

digest() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

# Check the entire existing installation before filling any missing files.
missing=()
while read -r expected name; do
  file="$DEST/$name"
  if [[ ! -e "$file" && ! -L "$file" ]]; then
    missing+=("$name:$expected")
  elif [[ ! -f "$file" ]] || [[ "$(digest "$file")" != "$expected" ]]; then
    printf 'Different file at %s. Back up and move the model directory before installing the pinned classifier.\n' "$file" >&2
    exit 1
  fi
done <<'FILES'
f1b3df9b36591d8dbd22dcfb85504986f36f46050c07074770ececfbbd5c683b config.json
b6d346be366a7d1d48332dbc9fdf3bf8960b5d879522b7799ddba59e76237ee3 special_tokens_map.json
8b79639ec74b46604e730f505186eaafb1006d2fd00f2c4930d168bb7f894680 tokenizer.json
77128cb6e818fc57e5d75f305bdc6b7ebf8c7e91228ec9d7f33f4fcb493bc0a7 tokenizer_config.json
07eced375cec144d27c900241f3e339478dec958f92fddbc551f295c992038a3 vocab.txt
83679fec07e790fb9adb6f5e7434ec140ee12f21c27da0f59ac5de6155f06304 model.safetensors
FILES

if (( ${#missing[@]} )); then
  mkdir -p "$DEST"
  for entry in "${missing[@]}"; do
    name="${entry%%:*}"
    expected="${entry#*:}"
    temp="$(mktemp "$DEST/.download.XXXXXX")"
    trap 'rm -f "$temp"' EXIT
    printf 'Downloading %s from Hugging Face...\n' "$name"
    curl --fail --location --proto '=https' --retry 3 --connect-timeout 20 \
      --max-time 1800 --output "$temp" "$BASE/$name"
    if [[ "$(digest "$temp")" != "$expected" ]]; then
      printf 'SHA-256 mismatch for %s; refusing to install.\n' "$name" >&2
      exit 1
    fi
    chmod 644 "$temp"
    mv -n "$temp" "$DEST/$name"
    if [[ -e "$temp" ]]; then
      printf 'Destination changed during download; rerun to verify %s.\n' "$name" >&2
      exit 1
    fi
  done
fi
printf 'Classifier verified in %s. Start or restart the classifier to load it.\n' "$DEST"
