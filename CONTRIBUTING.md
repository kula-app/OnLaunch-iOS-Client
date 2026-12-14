# Welcome to the OnLaunch contributing guide for the iOS Client

Thank you for taking your time to contribute to our project!

## New contributor guide

To get an overview of the project, please read the [README](https://github.com/kula-app/OnLaunch-iOS-Client/blob/main/README.md). There you can find the instructions on how to get started with the code.

## Set up your environment

Use macOS with a Swift 6-capable Xcode selected through `xcode-select` or the per-command `DEVELOPER_DIR` environment variable, including an installed iOS Simulator runtime.

Run `just verify-toolchain` to inspect the selected Xcode, Swift compiler, simulator SDK, and available devices. Pass exact expected versions to validate the toolchain, for example `just verify-toolchain 26.2 26.2`.

CI selects exact Xcode installations through `DEVELOPER_DIR` and validates the compiler and simulator SDK before verification. The [test matrix](.github/workflows/test.yml) and [Release build workflow](.github/workflows/build.yml) define the supported CI combinations. Check the [GitHub runner inventories](https://github.com/actions/runner-images/tree/main/images/macos) when updating those selections. Simulator runtimes are selected independently of the SDK and must support the configured test destination.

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

| Command                        | Purpose                                           |
| ------------------------------ | ------------------------------------------------- |
| `just build`                   | Build the SDK for the iOS Simulator.              |
| `just docs`                    | Generate the static DocC site.                    |
| `just test`                    | Build and test the SDK with code coverage.        |
| `just example Example-SwiftUI` | Build the SwiftUI example.                        |
| `just example Example-UIKit`   | Build the UIKit example.                          |
| `just format`                  | Apply Swift and dprint formatting.                |
| `just analyze`                 | Run SwiftLint, actionlint, and formatting checks. |

Tests default to the iPhone 17 Pro simulator. Select another installed simulator using `DESTINATION`:

```bash
DESTINATION='platform=iOS Simulator,name=iPhone 16 Pro' just test
```

Build, test, and example recipes treat Swift and C-family compiler warnings as errors and forward additional arguments to Xcode. Build output and test results are written to `DerivedData`, matching CI.

CI runs SDK tests in Debug across the configured simulator platforms through `test.yml`. A separate `build.yml` lane builds the SDK and both examples in Release without enabling testability. The existing required check requires both workflows to succeed.

Test recipes explicitly enable testability for `@testable` imports. Verify production compilation locally when changing compiler settings or configuration-sensitive behavior:

```bash
just build -configuration Release
just example Example-SwiftUI -configuration Release
just example Example-UIKit -configuration Release
```

## Documentation

`just docs` builds the DocC catalog in `Sources/OnLaunch/OnLaunch.docc` together with the public symbol graphs for the iOS Simulator. It treats DocC warnings as errors and writes the static site to `.build/documentation`. Pass the hosting base path when publishing beneath a URL path, for example `just docs OnLaunch-iOS-Client`.

Keep API contracts in source comments and organize related symbols in the catalog's Topics sections. DocC catalog Markdown is excluded from dprint to preserve double-backtick symbol links.

The documentation workflow validates pull requests and publishes version tags matching `*.*.*` to GitHub Pages. Configure the repository's Pages source as **GitHub Actions** and allow version tags to deploy to the `github-pages` environment.

## Run checks

Run focused tests first, then the full checks:

```bash
just test
just analyze
just build
just example Example-SwiftUI
just example Example-UIKit
```

For Swift changes, run `just format` before the final `just analyze`. If a check cannot run locally, say which one and why in your pull request.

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
