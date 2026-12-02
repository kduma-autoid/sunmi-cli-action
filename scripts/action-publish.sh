#!/usr/bin/env bash
# Run `sunmi appstore publish` for the publish composite action and expose its outputs.
set -euo pipefail
# shellcheck source=scripts/action-common.sh
source "$(dirname "$0")/action-common.sh"

args=(--json appstore publish --manifest "$INPUT_MANIFEST")
[[ -n "${INPUT_APK:-}" ]] && args+=(--apk "$INPUT_APK")
[[ -n "${INPUT_UPDATE_CONTENT:-}" ]] && args+=(--update-content "$INPUT_UPDATE_CONTENT")
[[ -n "${INPUT_UPDATE_CONTENT_FILE:-}" ]] && args+=(--update-content-file "$INPUT_UPDATE_CONTENT_FILE")
[[ -n "${INPUT_REMARKS:-}" ]] && args+=(--remarks "$INPUT_REMARKS")
[[ -n "${INPUT_DEPLOYMENT:-}" ]] && args+=(--deployment "$INPUT_DEPLOYMENT")
[[ -n "${INPUT_NOTIFY_URL:-}" ]] && args+=(--notify-url "$INPUT_NOTIFY_URL")
[[ -n "${INPUT_POND:-}" ]] && args+=(--pond "$INPUT_POND")
[[ -n "${INPUT_GRAY_PERCENT:-}" ]] && args+=(--gray-percent "$INPUT_GRAY_PERCENT")
while IFS= read -r msn; do
  args+=(--gray-msn "$msn")
done < <(split_list "${INPUT_GRAY_MSN:-}")
[[ "${INPUT_DRY_RUN:-false}" == "true" ]] && args+=(--dry-run)
while IFS= read -r extra; do
  [[ -n "$extra" ]] && args+=("$extra")
done <<<"${INPUT_ARGS:-}"

out="${RUNNER_TEMP:-/tmp}/sunmi-publish.json"
set +e
sunmi "${args[@]}" > "$out"
code=$?
set -e
cat "$out"

if [[ "${INPUT_DRY_RUN:-false}" != "true" ]] && jq -e . "$out" >/dev/null 2>&1; then
  field() { jq -r --arg k "$1" '.[$k] // empty | tostring' "$out"; }
  set_output action "$(field action)"
  set_output package-name "$(field package_name)"
  set_output version-code "$(field version_code)"
  set_output version-name "$(field version_name)"
  set_output apk-uuid "$(field apk_uuid)"
  set_output result "$(jq -c . "$out")"
  {
    echo "### Sunmi App Store"
    echo ""
    echo "| | |"
    echo "|---|---|"
    echo "| Action | $(field action) |"
    echo "| Package | \`$(field package_name)\` |"
    echo "| Version | $(field version_name) ($(field version_code)) |"
    echo "| Status | $(field status) |"
    echo ""
    echo "The version is now in Sunmi review. Check it with \`sunmi appstore audit status $(field package_name)\` or the \`audit\` action."
  } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
fi
exit "$code"
