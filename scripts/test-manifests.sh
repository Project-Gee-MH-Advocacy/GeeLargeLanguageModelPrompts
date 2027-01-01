#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
base=$PWD
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
mkdir "$sandbox/scripts"
cp scripts/check-manifests.sh "$sandbox/scripts"
cp -R evaluations prompts work-orders "$sandbox/"
cd "$sandbox"
bash scripts/check-manifests.sh
reject() {
  if bash scripts/check-manifests.sh 2>/dev/null; then
    echo "Unexpected acceptance of $1" >&2
    exit 1
  fi
  cp "$base"/evaluations/*.sha256 evaluations/
}
for file in evaluations/*.sha256; do
  awk 'NR==1 {first=$0} {print first}' "$file" >tmp
  mv tmp "$file"
  reject "duplicates in $file"
  sed -i.bak '1d' "$file"
  reject "omission in $file"
  sed -i.bak '1s/[^ ]*$/unexpected/' "$file"
  reject "unknown entry in $file"
  sed -i.bak '1s/^/x/' "$file"
  reject "malformed digest in $file"
done
echo 'All three manifests passed their twelve negative controls.'
