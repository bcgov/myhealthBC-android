#!/usr/bin/env bash
# Signs the debug APK of each flavor given as argument with apksigner.
# Writes "<flavor>=<signed apk path>" to GITHUB_OUTPUT.
# Env: KEYSTORE_BASE64, KEYSTORE_ALIAS, KEYSTORE_PASSWORD, BUILD_TOOLS_VERSION,
#      ANDROID_HOME; KEY_PASSWORD is optional (apksigner then reuses the store password).
set -euo pipefail

apksigner="${ANDROID_HOME}/build-tools/${BUILD_TOOLS_VERSION}/apksigner"
keystore="$(mktemp "${RUNNER_TEMP:-/tmp}/signing-XXXXXX")"
trap 'rm -f "${keystore}"' EXIT

tr -d '[:space:]' <<<"${KEYSTORE_BASE64}" | base64 --decode >"${keystore}"

key_pass_args=()
if [[ -n "${KEY_PASSWORD:-}" ]]; then
  key_pass_args=(--key-pass env:KEY_PASSWORD)
fi

for flavor in "$@"; do
  unsigned="app/build/outputs/apk/${flavor}/debug/app-${flavor}-debug.apk"
  signed="${unsigned%.apk}-signed.apk"
  "${apksigner}" sign \
    --ks "${keystore}" \
    --ks-key-alias "${KEYSTORE_ALIAS}" \
    --ks-pass env:KEYSTORE_PASSWORD \
    ${key_pass_args[@]+"${key_pass_args[@]}"} \
    --out "${signed}" \
    "${unsigned}"
  "${apksigner}" verify "${signed}"
  echo "${flavor}=${signed}" >>"${GITHUB_OUTPUT}"
done
