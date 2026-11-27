#!/usr/bin/env bash
# Research comparison only. No candidate yoga code is linked into the app.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -n "${JYOTISH_SWIFT_BIN:-}" ]]; then
  task_swift="$JYOTISH_SWIFT_BIN"
elif command -v swift >/dev/null; then
  task_swift="$(command -v swift)"
else
  task_swift=/workspace/toolchains/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin/swift
fi
task_compiler="$(dirname "$task_swift")/swiftc"
task_input="${1:-Packages/JyotishCore/Tests/JyotishCoreTests/Fixtures/PL9TajikaPublished.json}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/.validation/clang}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$PWD/.validation/cache}"
"$task_swift" build --package-path Packages/JyotishCore --cache-path "$XDG_CACHE_HOME/swiftpm" --jobs "${JYOTISH_BUILD_JOBS:-4}" >&2
task_binary_dir="$("$task_swift" build --package-path Packages/JyotishCore --show-bin-path)"
task_audit_dir="$(mktemp -d "${TMPDIR:-/tmp}/jyotish-tajika-audit.XXXXXX")"
trap 'rm -rf "$task_audit_dir"' EXIT
# Use the current output map, so removed experimental sources cannot leak in
# through orphaned object files left by an earlier incremental build.
task_objects=()
while IFS= read -r -d '' task_object; do
  task_objects+=("$task_object")
done < <(python3 - "$task_binary_dir/JyotishCore.build/output-file-map.json" <<'PY'
import json, sys
for value in json.load(open(sys.argv[1])).values():
    if 'object' in value:
        sys.stdout.buffer.write(value['object'].encode() + b'\0')
PY
)
"$task_compiler" -module-cache-path "$CLANG_MODULE_CACHE_PATH" \
  -I "$task_binary_dir/Modules" \
  -Xcc "-fmodule-map-file=$task_binary_dir/CSwissEphemeris.build/module.modulemap" \
  -Xcc -I -Xcc Packages/JyotishCore/Sources/CSwissEphemeris/include \
  research/PL9Tajika/ParasharaLightTajika.swift \
  research/PL9Tajika/ParasharaLightTransfers.swift research/PL9Tajika/main.swift \
  "${task_objects[@]}" "$task_binary_dir"/CSwissEphemeris.build/*.o -lm \
  -o "$task_audit_dir/compare"
"$task_audit_dir/compare" "$task_input"
