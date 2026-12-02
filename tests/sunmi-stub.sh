#!/usr/bin/env bash
# Stand-in for the sunmi CLI used by CI: logs its arguments and prints canned JSON.
set -euo pipefail
{
  echo "ARGS: $*"
  echo "SUNMI_APP_ID=${SUNMI_APP_ID:-}"
} >> "${SUNMI_STUB_LOG:-/dev/null}"

case "$*" in
  --version) echo "sunmi 0.0.0-stub" ;;
  *"appstore publish"*)
    echo '{"action":"upgrade","status":"submitted","package_name":"com.example.app","version_code":5,"version_name":"1.1","apk_uuid":"uuid-1","audit":"approved"}' ;;
  *"audit wait"*)
    echo '{"package_name":"com.example.app","audit":"approved"}' ;;
  *"audit status"*)
    echo '[{"package_name":"com.example.app","ResultList":[]}]' ;;
  *"sync-listing"*)
    echo "dry run" >&2 ;;
  *)
    echo "stub: unexpected arguments: $*" >&2
    exit 64 ;;
esac
