#!/usr/bin/env bash
# Run negative controls in a private copy. The checked-in baseline must never be rewritten.
set -euo pipefail
[[ $# == 0 ]] || exit 2
cd "$(dirname "$0")/.."
bash scripts/verify.sh
tmp=$(mktemp -d "${TMPDIR:-/tmp}/gee prompts.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
cp -R scripts prompts evaluations work-orders "$tmp/"
root=$PWD
cd "$tmp"

reject() {
  local path=$1 mutation=$2
  shift 2
  jq -e "$mutation" "$path" > candidate.json
  mv candidate.json "$path"
  if bash "$@" > log 2>&1; then
    printf 'Unexpected acceptance for %s\n' "$path" >&2
    exit 1
  fi
  cp "$root/$path" "$path"
}

release=prompts/ask-gee/v2.json
reject "$release" '.generate.system += " {citation}"' scripts/render.sh v2 single
reject "$release" '.generate.system = "No slot"' scripts/render.sh v2 multiple
reject "$release" '.audit.form.match = "NO SUCH MARKER"' scripts/render.sh v2 audit-form
reject prompts/development/answer-preview.json '.baseVersion = "0.0.0"' scripts/render.sh preview single
reject prompts/ask-gee/question.json '.intents |= reverse' scripts/verify.sh
reject "$release" '.audit.system += " Added text."' scripts/verify.sh
bash scripts/verify.sh > log
echo 'Rejected six incompatible edits and verified recovery.'
