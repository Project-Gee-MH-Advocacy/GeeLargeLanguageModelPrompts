#!/usr/bin/env bash
# Resolve one versioned manifest. Prompt text never supplies filesystem paths.
set -euo pipefail
[[ $# == 1 ]] || exit 2
case "$1" in
  ask-gee/question|ask-gee/v1|ask-gee/v2|development/answer-preview|development/fixtures) ;;
  *) echo 'Unknown prompt catalogue' >&2; exit 2 ;;
esac
cd "$(dirname "$0")/../prompts/${1%/*}"
edition=${1##*/}
[[ ! -L $edition && ! -L $edition.json ]] || exit 1
files=()
for file in "$edition"/*.md; do
  [[ -f $file && ! -L $file ]] || { echo "Invalid Markdown resource in $edition" >&2; exit 1; }
  files+=(--rawfile "$file" "$file")
done

jq -e "${files[@]}" '
  # Only structural fields are literals. All other values must reference a file
  # already loaded from this edition, optionally followed by a paragraph number.
  def metadata:
    . == ["version"] or . == ["baseVersion"] or . == ["separator"] or
    . == ["probe","expected"] or
    (length == 3 and .[0] == "focus" and (.[2] == "source" or .[2] == "passage")) or
    (length == 4 and .[:2] == ["library","examples"] and .[3] == "requiredWord");

  def resolve($path):
    if type != "string" or (test("^[a-z0-9-]+/[a-z0-9-]+[.]md(#[1-9][0-9]*)?$") | not)
    then error("Expected Markdown reference at \($path)") else . end
    | split("#") as $ref
    | ($ARGS.named[$ref[0]] // error("Missing Markdown at \($path)"))
    | rtrimstr("\n")
    | if $ref[1] then split("\n\n")[($ref[1] | tonumber) - 1]
      elif $path[:2] == ["library","examples"] then split("\n\n") | join(" ")
      else . end
    | if type == "string" and test("\\S") then . else error("Missing text at \($path)") end;

  reduce (paths(scalars) | select(metadata | not)) as $path
    (.; setpath($path; getpath($path) | resolve($path)))
' "$edition.json"
