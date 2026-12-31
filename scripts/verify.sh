#!/usr/bin/env bash
# Check the catalogue and each exact rendered instruction, without a model call.
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/check-manifests.sh
if command -v sha256sum >/dev/null; then
  digest=(sha256sum)
else
  digest=(shasum -a 256)
fi
jq -e '
  .version == "1.0.0" and
  .template == "{intent} {topics} in B.C.?" and .separator == ", " and
  (.intents | length == 9 and (unique | length) == 9) and
  (.styles | keys == ["next","plain","words","written"]) and
  ([.intents[],.styles[]] | all(type == "string" and length > 0))
' prompts/ask-gee/question.json >/dev/null
jq -e '.version == "1.0.0" and (.generate.system | contains("{citation}") | not)' prompts/ask-gee/v1.json >/dev/null
jq -e '
  .version == "2.0.0" and (.focus | length == 13) and
  (.focus | all(.[];
    (.source | type == "string" and length > 0) and
    (.passage | type == "number" and . > 0 and floor == .) and
    (.hint | type == "string" and length > 0) and (.ask | endswith("?"))))
' prompts/ask-gee/v2.json >/dev/null
jq -e '
  .version == "1.0.0" and .probe.expected == "4" and
  (.selection.examples | length == 6 and all(.[];
    (.options | length >= 2 and (unique | length) == length))) and
  (.library.examples | length == 3 and all(.[]; .requiredWord as $word | .user | contains($word)))
' prompts/development/fixtures.json >/dev/null
count=0
while read -r expected edition mode; do
  actual=$(bash scripts/render.sh "$edition" "$mode" | "${digest[@]}")
  if [[ ${actual%% *} != "$expected" ]]; then
    printf 'Prompt mismatch for %s %s\n' "$edition" "$mode" >&2
    exit 1
  fi
  count=$((count + 1))
done < evaluations/instructions.sha256
[[ $count == 11 ]]
if bash scripts/render.sh preview audit >/dev/null 2>&1; then
  printf '%s\n' 'An undefined prompt mode was accepted.' >&2
  exit 1
fi
"${digest[@]}" -c evaluations/catalogue.sha256
printf 'Verified %s rendered instructions and all catalogue files.\n' "$count"
