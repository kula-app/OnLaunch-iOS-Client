set positional-arguments := true

# List available commands.
default:
    @just --list

# Install development tools and resolve dependencies (macOS with Homebrew).
setup:
    brew bundle
    swift package resolve

# Build the SDK for iOS, macOS, tvOS, and visionOS. Pass -configuration Release to verify optimized builds.
build *args:
    just build-ios "$@"
    just build-macos "$@"
    just build-tvos "$@"
    just build-visionos "$@"

# Build the SDK for the iOS Simulator with warnings as errors.
build-ios *args:
    just _xcode build-sdk-ios -workspace . -scheme OnLaunch-iOS-Client -destination 'generic/platform=iOS Simulator' build "$@"

# Build the SDK for macOS with warnings as errors.
build-macos *args:
    just _xcode build-sdk-macos -workspace . -scheme OnLaunch-iOS-Client -destination 'generic/platform=macOS' build "$@"

# Build the SDK for the tvOS Simulator with warnings as errors.
build-tvos *args:
    just _xcode build-sdk-tvos -workspace . -scheme OnLaunch-iOS-Client -destination 'generic/platform=tvOS Simulator' build "$@"

# Build the SDK for the visionOS Simulator with warnings as errors.
build-visionos *args:
    just _xcode build-sdk-visionos -workspace . -scheme OnLaunch-iOS-Client -destination 'generic/platform=visionOS Simulator' build "$@"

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

# Run SDK tests on iOS, macOS, tvOS, and visionOS. Pass --sanitize for AddressSanitizer.
test *args:
    just test-ios "$@"
    just test-macos "$@"
    just test-tvos "$@"
    just test-visionos "$@"

# Run iOS SDK tests. Override DESTINATION to select an installed simulator.
test-ios *args:
    just _test test-sdk-ios "${DESTINATION:-platform=iOS Simulator,name=iPhone 17 Pro}" "$@"

# Run macOS SDK tests.
test-macos *args:
    just _test test-sdk-macos 'platform=macOS' "$@"

# Run tvOS SDK tests. Override DESTINATION to select an installed simulator.
test-tvos *args:
    just _test test-sdk-tvos "${DESTINATION:-platform=tvOS Simulator,name=Apple TV 4K (3rd generation)}" "$@"

# Run visionOS SDK tests. Override DESTINATION to select an installed simulator.
test-visionos *args:
    just _test test-sdk-visionos "${DESTINATION:-platform=visionOS Simulator,name=Apple Vision Pro}" "$@"

# Run SDK tests with coverage, testability, and optional AddressSanitizer.
[private]
_test log-name destination *args:
    #!/usr/bin/env bash
    set -euo pipefail
    log_name="$1"
    destination="$2"
    shift 2
    xcode_args=(-workspace . -scheme OnLaunch-iOS-Client -destination "$destination" -enableCodeCoverage YES ENABLE_TESTABILITY=YES build test)
    for arg in "$@"; do
        case "$arg" in
            --sanitize) xcode_args+=(-enableAddressSanitizer YES) ;;
            *) xcode_args+=("$arg") ;;
        esac
    done
    just _xcode "$log_name" "${xcode_args[@]}"

# Generate the example project from its XcodeGen specification.
generate:
    xcodegen generate --spec Examples/project.yml

# Build both iOS examples.
build-example-ios *args:
    just build-example-ios-swiftui "$@"
    just build-example-ios-uikit "$@"

# Build the iOS SwiftUI example.
build-example-ios-swiftui *args:
    just _build-example iOS-SwiftUI "$@"

# Build the iOS UIKit example.
build-example-ios-uikit *args:
    just _build-example iOS-UIKit "$@"

# Build both macOS examples.
build-example-macos *args:
    just build-example-macos-swiftui "$@"
    just build-example-macos-appkit "$@"

# Build the macOS SwiftUI example.
build-example-macos-swiftui *args:
    just _build-example macOS-SwiftUI "$@"

# Build the macOS AppKit example.
build-example-macos-appkit *args:
    just _build-example macOS-AppKit "$@"

# Build both tvOS examples.
build-example-tvos *args:
    just build-example-tvos-swiftui "$@"
    just build-example-tvos-uikit "$@"

# Build the tvOS SwiftUI example.
build-example-tvos-swiftui *args:
    just _build-example tvOS-SwiftUI "$@"

# Build the tvOS UIKit example.
build-example-tvos-uikit *args:
    just _build-example tvOS-UIKit "$@"

# Build both visionOS examples.
build-example-visionos *args:
    just build-example-visionos-swiftui "$@"
    just build-example-visionos-uikit "$@"

# Build the visionOS SwiftUI example.
build-example-visionos-swiftui *args:
    just _build-example visionOS-SwiftUI "$@"

# Build the visionOS UIKit example.
build-example-visionos-uikit *args:
    just _build-example visionOS-UIKit "$@"

# Build an example with its platform destination.
[private]
_build-example name *args: generate
    #!/usr/bin/env bash
    set -euo pipefail
    case "$1" in
        macOS-*) destination='generic/platform=macOS' ;;
        tvOS-*) destination='generic/platform=tvOS Simulator' ;;
        visionOS-*) destination='generic/platform=visionOS Simulator' ;;
        *) destination='generic/platform=iOS Simulator' ;;
    esac
    just _xcode "build-$1" -project Examples/Examples.xcodeproj -scheme "$1" -destination "${DESTINATION:-$destination}" build "${@:2}"

# Apply Swift and dprint formatting, including examples.
format:
    #!/usr/bin/env bash
    set -euo pipefail
    swift format format --configuration .swift-format.json --in-place --recursive --parallel Sources Tests Package.swift Examples
    dprint fmt

# Check lint rules, formatting, and GitHub Actions workflows without building the SDK (Linux or macOS).
lint:
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ "$(uname -s)" == Linux ]]; then
        runtime_library_path="$(swiftc -print-target-info | jq -er '.paths.runtimeLibraryPaths[] | select(endswith("/swift/linux"))')"
        export LINUX_SOURCEKIT_LIB_PATH="$(dirname "$(dirname "$runtime_library_path")")"
    fi
    swiftlint lint --strict --config .swiftlint.yml
    actionlint
    swift format lint --configuration .swift-format.json --recursive --parallel --strict Sources Tests Package.swift Examples
    dprint check

# Check unused declarations and imports for all platforms (requires macOS).
analyze:
    just analyze-ios
    just analyze-macos
    just analyze-tvos
    just analyze-visionos

# Analyze the iOS SDK using a fresh compiler log.
analyze-ios:
    just _analyze ios

# Analyze the macOS SDK using a fresh compiler log.
analyze-macos:
    just _analyze macos

# Analyze the tvOS SDK using a fresh compiler log.
analyze-tvos:
    just _analyze tvos

# Analyze the visionOS SDK using a fresh compiler log.
analyze-visionos:
    just _analyze visionos

# Build and analyze one platform in isolation.
[private]
_analyze platform:
    #!/usr/bin/env bash
    set -euo pipefail
    platform="$1"
    log_path="$PWD/.build/compiler-analysis-$platform.log"
    build_dir="$(mktemp -d)"
    trap 'rm -rf "$build_dir"' EXIT
    DERIVED_DATA_PATH="$build_dir" XCODEBUILD_LOG_PATH="$log_path" just "build-$platform" -configuration Debug SWIFT_COMPILATION_MODE=singlefile
    swiftlint analyze --strict --config .swiftlint.yml --compiler-log-path "$log_path"

# Use the same build output and log formatting locally and in CI.
[private]
_xcode log-name +args:
    #!/usr/bin/env bash
    set -euo pipefail
    log_path="${XCODEBUILD_LOG_PATH:-${DERIVED_DATA_PATH:-DerivedData}/$1.log}"
    shift
    mkdir -p "$(dirname "$log_path")"
    env NSUnbufferedIO=YES xcodebuild -derivedDataPath "${DERIVED_DATA_PATH:-DerivedData}" CODE_SIGNING_ALLOWED=NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES GCC_TREAT_WARNINGS_AS_ERRORS=YES "$@" 2>&1 | tee "$log_path" | xcbeautify --preserve-unbeautified
