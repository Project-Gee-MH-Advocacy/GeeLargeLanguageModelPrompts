#!/usr/bin/env bash
# Print one model instruction verbatim. No model, credentials or network required.
set -euo pipefail
cd "$(dirname "$0")/.."
usage() {
  printf '%s\n' 'Usage: bash scripts/render.sh v1 {answer|audit}' \
    '       bash scripts/render.sh v2 {single|multiple|audit|audit-form}' \
    '       bash scripts/render.sh preview {single|multiple}' \
    '       bash scripts/render.sh dev {selection|library|probe}' >&2
  exit 2
}
[[ $# == 2 ]] || usage
case "$1/$2" in
  v1/answer|v1/audit)
    bash scripts/catalogue.sh ask-gee/v1 |
      jq -erj --arg name "$2" 'if $name == "answer" then .generate.system else .audit.system end'
    ;;
  v2/single|v2/multiple|preview/single|preview/multiple)
    base=$(bash scripts/catalogue.sh ask-gee/v2)
    generation=$base
    if [[ $1 == preview ]]; then generation=$(bash scripts/catalogue.sh development/answer-preview); fi
    printf '%s\n' "$base" "$generation" | jq -esrj --arg mode "$2" '
      .[0] as $base | .[1] as $selected |
      if ($selected.baseVersion // $selected.version) != $base.version then error("version mismatch") else . end |
      ($selected.generate.system | split("{citation}")) as $parts |
      if ($parts | length) != 2 then error("expected one citation slot")
      else $parts | join($base.generate.citation[$mode] | select(type == "string" and length > 0)) end
    '
    ;;
  v2/audit)
    bash scripts/catalogue.sh ask-gee/v2 | jq -erj '.audit.system'
    ;;
  v2/audit-form)
    bash scripts/catalogue.sh ask-gee/v2 |
      jq -erj '.audit | .form as $form | .system | split($form.match) |
        if length != 2 then error("expected one form insertion point") else join($form.replacement) end'
    ;;
  dev/selection|dev/library|dev/probe)
    bash scripts/catalogue.sh development/fixtures |
      jq -erj --arg name "$2" 'if $name == "probe" then .probe.user else .[$name].system end'
    ;;
  *) usage ;;
esac
