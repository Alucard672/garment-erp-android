#!/usr/bin/env bash
set -euo pipefail

project=$(cd "$(dirname "$0")/.." && pwd)
sdk=${ANDROID_SDK_ROOT:-${ANDROID_HOME:-"$HOME/Library/Android/sdk"}}
adb_bin=${ADB_BIN:-"$sdk/platform-tools/adb"}
package=com.wutongpuli.garment_erp_android
build_tools=${ANDROID_BUILD_TOOLS:-"$sdk/build-tools/36.0.0"}
update_url=${ERP_TEST_UPDATE_URL:-https://erp.jansknit.com/android-updates/latest.json}

if (( $# > 1 )); then
  echo "Usage: $0 [SIGNED_TEST_APK]" >&2
  exit 2
fi

serial=${ANDROID_SERIAL:-}
if [[ -z $serial ]]; then
  serial=$("$adb_bin" devices | awk '$1 ~ /^emulator-/ && $2 == "device" { print $1 }')
fi
if [[ ! $serial =~ ^emulator-[0-9]+$ ]]; then
  echo "Start one emulator or set ANDROID_SERIAL to the target emulator." >&2
  exit 2
fi
adb=("$adb_bin" -s "$serial")
[[ $("${adb[@]}" get-state) == device ]]

if (( $# == 1 )); then
  apk=$1
else
  stage=$(mktemp -d "${TMPDIR:-/tmp}/erp-emulator.XXXXXX")
  trap 'rm -r -- "$stage"' EXIT
  apk="$stage/update.apk"
  python3 - "$project" "$update_url" "$apk" "$build_tools" <<'PY'
import json
import subprocess
import sys
from pathlib import Path
from urllib.parse import urljoin

project, manifest_url, apk, build_tools = sys.argv[1:]
sys.path.insert(0, str(Path(project) / "tools"))
from publish_update import matches, validate, verify_download

curl = ["curl", "--fail", "--silent", "--show-error", "--proto", "=https",
        "--connect-timeout", "15", "--max-time", "300"]
manifest = json.loads(subprocess.check_output([*curl, "-H", "Cache-Control: no-cache", manifest_url]))
validate(manifest, manifest_url)
apk_url = urljoin(manifest_url, manifest["apk"])
verify_download(apk_url, manifest["bytes"])
subprocess.run([*curl, "--output", apk, apk_url], check=True)
if Path(apk).stat().st_size != manifest["bytes"] or not matches(Path(apk), manifest["sha256"]):
    raise SystemExit("The test APK does not match the update manifest.")
certs = subprocess.check_output([Path(build_tools) / "apksigner", "verify", "--print-certs", apk], text=True)
if f"Signer #1 certificate SHA-256 digest: {manifest['signerSha256']}" not in certs.splitlines():
    raise SystemExit("The test APK signer does not match the update manifest.")
print(f"Verified test channel {manifest['versionName']} ({manifest['versionCode']}).")
PY
fi

metadata=$("$build_tools/aapt" dump badging "$apk")
apk_id=$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<< "$metadata")
if [[ $apk_id != "$package" || $metadata == *application-debuggable* ]]; then
  echo "Expected the signed test-channel package $package." >&2
  exit 1
fi
"${adb[@]}" install -r "$apk"
"${adb[@]}" shell am start -W -n "$package/com.wutongpuli.garment_erp_android.MainActivity"
