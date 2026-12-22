#!/usr/bin/env bash
# Compile the app, execute hosted/unit/UI tests, and retain the actual xcresult.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin ]] || ! command -v xcodebuild >/dev/null; then
  echo 'iOS validation requires macOS with full Xcode and an installed iOS 17+ simulator.' >&2
  exit 2
fi
# Running without arguments performs all phases in one fresh directory.
stage="${1:-all}"
if [[ "$stage" == all || "$stage" == prepare ]]; then
  python3 scripts/validate_xcode_project.py
  xcodebuild -version
  validation_dir="${JYOTISH_VALIDATION_DIR:-$PWD/.validation/ios}"
  mkdir -p "$validation_dir"
  # A new result path prevents an older successful run from being mistaken for this run.
  run_dir="$(mktemp -d "$validation_dir/run.XXXXXX")"
  if [[ "$stage" == prepare ]]; then
    echo "JYOTISH_IOS_RUN_DIR=$run_dir" >> "${GITHUB_ENV:?}"
    exit 0
  fi
else
  run_dir="${JYOTISH_IOS_RUN_DIR:?Missing iOS run directory}"
  case "$stage" in core|boot|build|JyotishTests|JyotishUITests) ;; *) exit 2 ;; esac
fi

run_logged() {
  local name="$1"
  shift
  local log="$run_dir/$name.log"
  if "$@" 2>&1 | tee "$log"; then
    return 0
  else
    local status=$?
    python3 scripts/report-ci-errors.py "$log" "$name"
    exit "$status"
  fi
}

if [[ "$stage" == all || "$stage" == core ]]; then
  run_logged swift-test swift test --package-path Packages/JyotishCore
fi

if [[ "$stage" == all || "$stage" == boot ]]; then
  # simctl may list runtimes installed for a different version of Xcode.
  xcrun simctl list devices available --json > "$run_dir/devices.json"
  xcodebuild -showdestinations -project Jyotish.xcodeproj -scheme Jyotish > "$run_dir/destinations.txt"
  simulator_id="$(python3 scripts/select-ios-simulator.py "$run_dir/devices.json" "${JYOTISH_SIMULATOR_UDID:-}" "$run_dir/destinations.txt")"
  printf 'Selected iPhone simulator: %s\n' "$simulator_id"
  xcrun simctl bootstatus "$simulator_id" -b
  echo "$simulator_id" > "$run_dir/udid"
fi
if [[ "$stage" == core || "$stage" == boot ]]; then exit 0; fi
simulator_id="$(cat "$run_dir/udid")"
xcode_args=(
  -project Jyotish.xcodeproj
  -scheme Jyotish
  -configuration Debug
  -destination "platform=iOS Simulator,id=$simulator_id"
  -derivedDataPath "$run_dir/DerivedData"
)
if [[ "$stage" == all || "$stage" == build ]]; then
  run_logged xcodebuild xcodebuild build-for-testing "${xcode_args[@]}" CODE_SIGNING_ALLOWED=NO
fi
for bundle in JyotishTests JyotishUITests; do
  if [[ "$stage" != all && "$stage" != "$bundle" ]]; then continue; fi
  result="$run_dir/$bundle.xcresult"
  run_logged "$bundle" xcodebuild test-without-building "${xcode_args[@]}" \
    -only-testing:"$bundle" -resultBundlePath "$result" \
    -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
  python3 scripts/check-test-results.py "$result" "$bundle"
done
