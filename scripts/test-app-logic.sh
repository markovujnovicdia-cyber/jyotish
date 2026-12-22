#!/usr/bin/env bash
# Linux harness for app calculations and persistence. SwiftUI needs Apple's SDK.
set -euo pipefail
cd "$(dirname "$0")/.."
work="$PWD/.validation/logic"
mkdir -p "$work/Sources/Jyotish" "$work/Tests/JyotishTests"
sed -e '/^import Combine/d' -e 's/: ObservableObject//g' -e 's/@Published //g' iPhoneSwiftUI/EphemerisClient.swift > "$work/Sources/Jyotish/Client.swift"
cp iPhoneSwiftUI/AstroMath.swift "$work/Sources/Jyotish/"
sed -E 's/(func test[A-Za-z0-9_]+\(\)) throws/\1 async throws/' JyotishTests/NativeCalculationTests.swift > "$work/Tests/JyotishTests/AppTests.swift"
cat > "$work/Package.swift" <<'SWIFT'
// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "Jyotish", platforms: [.macOS(.v13)],
    dependencies: [.package(path: "../../Packages/JyotishCore")],
    targets: [.target(name: "Jyotish", dependencies: ["JyotishCore"]),
              .testTarget(name: "JyotishTests", dependencies: ["Jyotish", "JyotishCore"])])
SWIFT
export CLANG_MODULE_CACHE_PATH="$PWD/.validation/clang"
swift test --package-path "$work" --cache-path "$PWD/.validation/cache/swiftpm" --jobs 4
