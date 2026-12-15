# Welcome to the OnLaunch contributing guide for the iOS Client

Thank you for taking your time to contribute to our project!

## New contributor guide

To get an overview of the project, please read the [README](https://github.com/kula-app/OnLaunch-iOS-Client/blob/main/README.md). There you can find the instructions on how to get started with the code.

## Set up your environment

Use macOS with a Swift 6-capable Xcode selected through `xcode-select`, including installed iOS, tvOS, and visionOS Simulator runtimes.

Install Just, then install the development tools and resolve SwiftPM dependencies:

```bash
brew install just
just setup
```

Optionally enable the formatting and static-analysis hooks:

```bash
pre-commit install
```

## Development commands

Run commands from the repository root. `just` lists the available recipes.

| Command                               | Purpose                                                                         |
| ------------------------------------- | ------------------------------------------------------------------------------- |
| `just build`                          | Build the SDK for iOS Simulator, macOS, tvOS Simulator, and visionOS Simulator. |
| `just build-ios`                      | Build the SDK for iOS Simulator.                                                |
| `just build-macos`                    | Build the SDK for macOS.                                                        |
| `just build-tvos`                     | Build the SDK for tvOS Simulator.                                               |
| `just build-visionos`                 | Build the SDK for visionOS Simulator.                                           |
| `just docs`                           | Generate the static DocC site.                                                  |
| `just test`                           | Build and test the SDK on iOS, macOS, tvOS, and visionOS with code coverage.    |
| `just test-ios`                       | Run iOS SDK tests with code coverage.                                           |
| `just test-macos`                     | Run macOS SDK tests with code coverage.                                         |
| `just test-tvos`                      | Run tvOS SDK tests with code coverage.                                          |
| `just test-visionos`                  | Run visionOS SDK tests with code coverage.                                      |
| `just build-example-ios-swiftui`      | Build the SwiftUI example.                                                      |
| `just build-example-ios-uikit`        | Build the UIKit example.                                                        |
| `just build-example-macos-swiftui`    | Build the macOS SwiftUI example.                                                |
| `just build-example-macos-appkit`     | Build the macOS AppKit example.                                                 |
| `just build-example-ios`              | Build both iOS examples.                                                        |
| `just build-example-macos`            | Build both macOS examples.                                                      |
| `just build-example-tvos-swiftui`     | Build the tvOS SwiftUI example.                                                 |
| `just build-example-tvos-uikit`       | Build the tvOS UIKit example.                                                   |
| `just build-example-tvos`             | Build both tvOS examples.                                                       |
| `just build-example-visionos-swiftui` | Build the visionOS SwiftUI example.                                             |
| `just build-example-visionos-uikit`   | Build the visionOS UIKit example.                                               |
| `just build-example-visionos`         | Build both visionOS examples.                                                   |
| `just format`                         | Apply Swift and dprint formatting.                                              |
| `just lint`                           | Run SwiftLint, actionlint, and formatting checks on Linux or macOS.             |
| `just analyze`                        | Analyze SDK imports and declarations for all platforms on macOS.                |
| `just analyze-ios`                    | Analyze the iOS SDK using a fresh compiler log.                                 |
| `just analyze-macos`                  | Analyze the macOS SDK using a fresh compiler log.                               |
| `just analyze-tvos`                   | Analyze the tvOS SDK using a fresh compiler log.                                |
| `just analyze-visionos`               | Analyze the visionOS SDK using a fresh compiler log.                            |

iOS tests default to the iPhone 17 Pro simulator. visionOS tests default to Apple Vision Pro. Select another installed simulator using `DESTINATION` with `test-ios`, or run `test-macos` for native macOS tests:

```bash
DESTINATION='platform=iOS Simulator,name=iPhone 16 Pro' just test-ios
just test-macos
DESTINATION='platform=tvOS Simulator,name=Apple TV 4K (3rd generation)' just test-tvos
DESTINATION='platform=visionOS Simulator,name=Apple Vision Pro' just test-visionos
```

Build, test, and example recipes treat Swift and C-family compiler warnings as errors and forward additional arguments to Xcode. Build output and test results are written to `DerivedData`, matching CI.

CI runs static checks on Linux through `lint.yml`. The `test.yml` workflow has separate iOS, macOS, tvOS, and visionOS matrix jobs. iOS and tvOS run on versions 18, 26, and 27, visionOS runs on versions 2, 26, and 27, and macOS runs on the `macos-26` and `xcode-27` runners. Every lane builds its platform's SDK and examples in Release without enabling testability and runs Debug SDK tests with AddressSanitizer. Only the Xcode 27 lane for each platform runs compiler-backed SwiftLint analysis of SDK imports and declarations.

Configure the repository ruleset to require Lint, all iOS, macOS, tvOS, and visionOS build-and-test lanes, and documentation checks before merging, together with code-owner approval and dismissal of stale approvals. Changes to checks, test coverage, and lint or formatter suppressions require human review. Keep exceptions narrowly scoped and explain their rationale.

Test recipes explicitly enable testability for `@testable` imports. Verify production compilation locally when changing compiler settings or configuration-sensitive behavior:

```bash
just build -configuration Release
just build-example-ios-swiftui -configuration Release
just build-example-ios-uikit -configuration Release
just build-example-macos -configuration Release
just build-example-tvos -configuration Release
just build-example-visionos -configuration Release
```

## Documentation

`just docs` builds the DocC catalog in `Sources/OnLaunch/OnLaunch.docc` together with the public symbol graphs for the iOS Simulator. It treats DocC warnings as errors and writes the static site to `.build/documentation`. Pass the hosting base path when publishing beneath a URL path, for example `just docs OnLaunch-iOS-Client`.

Keep API contracts in source comments and organize related symbols in the catalog's Topics sections. DocC catalog Markdown is excluded from dprint to preserve double-backtick symbol links.

The documentation workflow validates pull requests and publishes version tags matching `*.*.*` to GitHub Pages. Configure the repository's Pages source as **GitHub Actions** and allow version tags to deploy to the `github-pages` environment.

## Run checks

Run focused tests first, then the full checks:

```bash
just format
just lint
just analyze
just test
just build -configuration Release
just build-example-ios-swiftui -configuration Release
just build-example-ios-uikit -configuration Release
just build-example-macos -configuration Release
just build-example-tvos -configuration Release
just build-example-visionos -configuration Release
```

For Swift changes, run `just format` before the final `just lint`. SwiftLint treats warnings as errors even when invoked directly. Compiler-backed analysis uses a fresh SDK build and retains platform-specific logs at `.build/compiler-analysis-ios.log`, `.build/compiler-analysis-macos.log`, `.build/compiler-analysis-tvos.log`, and `.build/compiler-analysis-visionos.log`. SDK builds and tests retain their latest raw logs at `DerivedData/build-sdk-ios.log`, `DerivedData/build-sdk-macos.log` and `DerivedData/test-sdk-ios.log`, and `DerivedData/test-sdk-macos.log`. Example builds use `DerivedData/build-<scheme>.log`.

Run `just test --sanitize` for changes affecting memory ownership or unsafe code. It enables AddressSanitizer and accepts the same destination overrides and test filters as `just test`. The test workflow requires this sanitizer lane alongside the Debug test matrix.

Do not add baselines, disable rules broadly, or remove or skip tests to make checks pass. If a check cannot run locally, say which one and why in your pull request.

### Issues

#### Create a new issue

If you detect a problem, check if an issue already exists. If not, you can open a new issue and add suiting labels.

#### Solve an issue

Scan through our [existing issues](https://github.com/kula-app/OnLaunch-iOS-Client/issues) to find one that interests you. If you want you can filter the issues by labels. If you find an issue you want to work on, you are welcome to open a PR with a fix.

#### Commit your changes

When you are satisfied with your changes, commit them.

### Pull Request (PR)

Create a pull request once you are finished.

### Your PR got merged?

Good job! We thank you for helping us making OnLaunch great!
