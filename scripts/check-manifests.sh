#!/usr/bin/env bash
# These sets describe the supported interface independently of the digest files.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
check_set() {
  local file=$1 fields=$2
  shift 2
  local actual expected
  actual=$(awk -v n="$fields" '
    NF != n || length($1) != 64 || $1 ~ /[^a-f0-9]/ {exit 1}
    {print (n == 3 ? $2 " " $3 : $2)}
  ' "$file" | sort) || { echo "Malformed manifest $file" >&2; return 1; }
  expected=$(printf '%s\n' "$@" | sort)
  [[ "$actual" == "$expected" ]] || {
    echo "Missing, duplicate or unexpected entries in $file" >&2
    return 1
  }
}
check_set evaluations/instructions.sha256 3 \
  'v1 answer' 'v1 audit' 'v2 single' 'v2 multiple' 'v2 audit' 'v2 audit-form' \
  'preview single' 'preview multiple' 'dev selection' 'dev library' 'dev probe'
check_set evaluations/resolved.sha256 2 \
  prompts/ask-gee/question.json prompts/ask-gee/v1.json prompts/ask-gee/v2.json \
  prompts/development/answer-preview.json prompts/development/fixtures.json
check_set evaluations/catalogue.sha256 2 \
  prompts/*/*.json prompts/*/*/*.md prompts/*.md work-orders/*.md
