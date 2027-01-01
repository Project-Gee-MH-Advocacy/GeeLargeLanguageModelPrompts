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
  local path=$1
  shift
  if bash "$@" > log 2>&1; then
    printf 'Unexpected acceptance for %s\n' "$path" >&2
    exit 1
  fi
  rm -f "$path"
  cp "$root/$path" "$path"
}

reject_json() {
  local path=$1 mutation=$2
  shift 2
  jq -e "$mutation" "$path" > candidate.json
  mv candidate.json "$path"
  reject "$path" "$@"
}

release=prompts/ask-gee/v2
printf '{citation}\n' >> "$release/answer.md"
reject "$release/answer.md" scripts/render.sh v2 single
sed 's/{citation}//' "$root/$release/answer.md" > "$release/answer.md"
reject "$release/answer.md" scripts/render.sh v2 multiple
sed '1s/^/missing-/' "$root/$release/audit-form.md" > "$release/audit-form.md"
reject "$release/audit-form.md" scripts/render.sh v2 audit-form
reject_json prompts/development/answer-preview.json '.baseVersion = "0.0.0"' scripts/render.sh preview single
reject_json prompts/ask-gee/question.json '.intents |= reverse' scripts/verify.sh
printf 'x\n' >> "$release/audit.md"
reject "$release/audit.md" scripts/verify.sh

# Missing, empty, out-of-tree and inline text must never reach any prompt.
rm "$release/answer.md"
reject "$release/answer.md" scripts/render.sh v2 single
printf ' \n' > "$release/audit.md"
reject "$release/audit.md" scripts/render.sh v2 audit
rm "$release/audit.md"
ln -s "$root/$release/audit.md" "$release/audit.md"
reject "$release/audit.md" scripts/render.sh v2 audit
reject_json "$release.json" '.generate.system = "inline"' scripts/catalogue.sh ask-gee/v2
reject_json "$release.json" '.audit.system = "../v1/audit.md"' scripts/catalogue.sh ask-gee/v2
reject_json "$release.json" '.audit.form.match = "v2/audit-form.md#3"' scripts/catalogue.sh ask-gee/v2
reject_json prompts/ask-gee/question.json '.styles.plain = "inline"' scripts/catalogue.sh ask-gee/question
reject_json prompts/development/fixtures.json '.library.examples.book.user = "inline"' scripts/catalogue.sh development/fixtures
bash scripts/verify.sh > log
echo 'Rejected fourteen incompatible edits and verified recovery.'
