set positional-arguments := true

# List available commands.
default:
    @just --list

# Install development tools and resolve dependencies (macOS with Homebrew).
setup:
    brew bundle
    swift package resolve

# Print the selected toolchain and optionally require exact Xcode and simulator SDK versions.
verify-toolchain xcode-version="" simulator-sdk-version="":
    #!/usr/bin/env bash
    set -euo pipefail
    version="$(xcodebuild -version)"
    printf '%s\n' "$version"
    if [[ -n "$1" && "${version%%$'\n'*}" != "Xcode $1" ]]; then
        echo "error: expected Xcode $1" >&2
        exit 1
    fi
    sdk_version="$(xcrun --sdk iphonesimulator --show-sdk-version)"
    printf 'iOS Simulator SDK: %s\n' "$sdk_version"
    if [[ -n "$2" && "$sdk_version" != "$2" ]]; then
        echo "error: expected iOS Simulator SDK $2" >&2
        exit 1
    fi
    xcrun swift --version
    xcrun simctl list devices available

# Build the SDK for the iOS Simulator with warnings as errors. Pass -configuration Release to verify optimized builds.
build *args:
    just _xcode -workspace . -scheme OnLaunch-iOS-Client -destination 'generic/platform=iOS Simulator' build "$@"

# Generate a static DocC site. Pass the Pages base path when publishing.
docs hosting-base-path="" *args:
    #!/usr/bin/env bash
    set -euo pipefail
    sdk_path="$(xcrun --sdk iphonesimulator --show-sdk-path)"
    target_triple="$(uname -m)-apple-ios15.0-simulator"
    swift build --build-system native --scratch-path .build/documentation-build --sdk "$sdk_path" --triple "$target_triple" --target OnLaunch
    binary_dir="$(swift build --build-system native --scratch-path .build/documentation-build --sdk "$sdk_path" --triple "$target_triple" --show-bin-path)"
    # Extract only the SDK; SwiftPM's package-wide command also visits unbuilt test runners.
    symbol_graph_dir="$(mktemp -d)"
    trap 'rm -rf "$symbol_graph_dir"' EXIT
    xcrun swift-symbolgraph-extract -module-name OnLaunch -target "$target_triple" -sdk "$sdk_path" -I "$binary_dir/Modules" -minimum-access-level public -emit-extension-block-symbols -output-dir "$symbol_graph_dir"
    xcrun docc convert Sources/OnLaunch/OnLaunch.docc --additional-symbol-graph-dir "$symbol_graph_dir" --fallback-display-name OnLaunch --fallback-bundle-identifier OnLaunch --fallback-default-module-kind Library --warnings-as-errors --transform-for-static-hosting --hosting-base-path "$1" --output-path .build/documentation "${@:2}"
    # DocC keeps module pages under /documentation; the site root is only an entry point.
    printf '%s\n' '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta http-equiv="refresh" content="0; url=./documentation/onlaunch/"><title>OnLaunch Documentation</title></head><body><a href="./documentation/onlaunch/">OnLaunch Documentation</a></body></html>' > .build/documentation/index.html

# Run SDK tests. Override DESTINATION to select an installed simulator.
test *args:
    just _xcode -workspace . -scheme OnLaunch-iOS-Client -destination "${DESTINATION:-platform=iOS Simulator,name=iPhone 17 Pro}" -enableCodeCoverage YES ENABLE_TESTABILITY=YES build test "$@"

# Build an example, e.g. just example Example-SwiftUI.
example name *args:
    just _xcode -project Examples/Examples.xcodeproj -scheme "$1" -destination 'generic/platform=iOS Simulator' build "${@:2}"

# Apply Swift and dprint formatting, including examples.
format:
    #!/usr/bin/env bash
    set -euo pipefail
    paths=(Sources Tests Package.swift Dangerfile.swift)
    if [[ -d Examples ]]; then paths+=(Examples); fi
    swift format format --configuration .swift-format.json --in-place --recursive --parallel "${paths[@]}"
    dprint fmt

# Check formatting without modifying files.
format-check:
    #!/usr/bin/env bash
    set -euo pipefail
    paths=(Sources Tests Package.swift Dangerfile.swift)
    if [[ -d Examples ]]; then paths+=(Examples); fi
    swift format lint --configuration .swift-format.json --recursive --parallel --strict "${paths[@]}"
    dprint check

# Check Swift code and GitHub Actions workflows.
lint:
    swiftlint lint --strict --config .swiftlint.yml
    actionlint

# Run all static quality checks.
analyze: lint format-check

# Use the same build output and log formatting locally and in CI.
[private]
_xcode +args:
    #!/usr/bin/env bash
    set -euo pipefail
    env NSUnbufferedIO=YES xcodebuild -sdk iphonesimulator -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES GCC_TREAT_WARNINGS_AS_ERRORS=YES "$@" 2>&1 | xcbeautify --preserve-unbeautified
