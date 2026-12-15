# Agent Instructions

## Workflow

- Read [CONTRIBUTING.md](CONTRIBUTING.md) for environment setup, development commands, and documentation publishing.
- Use the repository's Just recipes rather than reconstructing their underlying commands.
- For behavior changes and bug fixes, add a focused failing test before changing production code.
- Keep SDK, example, and infrastructure changes scoped to the requested task. Avoid unrelated refactoring.
- Preserve the SDK's declared deployment target when changing build or verification settings.
- Keep public API contracts in source comments and conceptual documentation in the DocC catalog. Preserve DocC double-backtick symbol links.
- Do not edit generated output in `.build/` or `DerivedData/`.
- Do not weaken checks, add baselines, or remove or skip tests to make verification pass. Changes to quality gates or lint/formatter suppressions require explicit human review. Keep approved exceptions scoped to the affected declaration and explain why.
- Do not add speculative abstractions, unused APIs, or compatibility code without a demonstrated requirement. Verify unfamiliar framework contracts against official documentation and compile their actual usage.

## Verification

- Run the narrowest relevant check first. Forward Xcode test filters through `just test-ios`, `just test-macos`, or `just test-tvos`, for example `just test-ios -only-testing:OnLaunchTests/SomeTestClass` with an existing test class.
- After Swift edits, run `just format` before the final `just lint`.
- Before handing back SDK or build changes, run:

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
  ```

- Use `DESTINATION` to select an installed simulator when the default is unavailable. Report the destination used.
- Verify Release configuration with `-configuration Release` when changing compiler settings or configuration-sensitive behavior.
- Run `just docs` after public API documentation or DocC build changes.
- Run `just test --sanitize` for memory ownership or unsafe-code changes.
- For documentation-only or workflow-only changes, run `just lint` and any directly affected command that can run locally.
- Report the checks run and distinguish failures from checks blocked by missing tools, runtimes, or credentials. Do not claim CI results from local checks.
