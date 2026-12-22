#!/usr/bin/env bash
# Build Catalyst and run the hosted unit tests. iPhone navigation tests run separately.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin ]] || ! command -v xcodebuild >/dev/null; then
  echo 'Mac Catalyst validation requires macOS with full Xcode.' >&2
  exit 2
fi
python3 scripts/validate_xcode_project.py
mkdir -p .validation/mac
task_run_dir="$(mktemp -d "$PWD/.validation/mac/run.XXXXXX")"
xcodebuild -version
set +e
xcodebuild test \
  -project Jyotish.xcodeproj -scheme Jyotish -configuration Debug \
  -destination 'platform=macOS,variant=Mac Catalyst' \
  -derivedDataPath "$task_run_dir/DerivedData" \
  -resultBundlePath "$task_run_dir/Jyotish.xcresult" \
  -only-testing:JyotishTests -parallel-testing-enabled NO \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- 2>&1 | tee "$task_run_dir/xcodebuild.log"
status=${PIPESTATUS[0]}
set -e
if [[ "$status" -ne 0 ]]; then
  python3 scripts/report-ci-errors.py "$task_run_dir/xcodebuild.log" 'Mac Catalyst build or hosted tests'
  exit "$status"
fi
python3 scripts/check-test-results.py "$task_run_dir/Jyotish.xcresult" JyotishTests
