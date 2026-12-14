#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ "$(uname -s)" == Linux ]]; then
    runtime_library_path="$(swiftc -print-target-info | jq -er '.paths.runtimeLibraryPaths[] | select(endswith("/swift/linux"))')"
    export LINUX_SOURCEKIT_LIB_PATH="$(dirname "$(dirname "$runtime_library_path")")"
    test -f "$LINUX_SOURCEKIT_LIB_PATH/libsourcekitdInProc.so"
fi
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
cp "$root/.swiftlint.yml" "$fixture/.swiftlint.yml"
mkdir "$fixture/Sources"

cat > "$fixture/Sources/Probe.swift" <<'SWIFT'
/// Validated input for a request.
public struct RequestInput {
    /// Returns the validated value.
    public func value(_ input: String?) -> String {
        guard let input else { return "default" }
        return input
    }
}
SWIFT

swiftlint lint --config "$fixture/.swiftlint.yml" --no-cache --quiet > "$fixture/clean.log" 2>&1
if [[ -s "$fixture/clean.log" ]]; then
    echo "SwiftLint emitted warnings for the configuration or clean fixture." >&2
    cat "$fixture/clean.log" >&2
    exit 1
fi

cat > "$fixture/Sources/Probe.swift" <<'SWIFT'
public struct RequestInput {
    public var value: String!

    public func unwrap(_ input: String?) -> String {
        input!
    }

    public func ignore(_ input: String) -> String {
        "ignored"
    }

    public func cast(_ input: Any) -> String {
        input as! String
    }

    public func forceTry(_ action: () throws -> Void) {
        try! action()
    }

    public func discardTask(_ action: @escaping () async throws -> Void) {
        Task { try await action() }
    }

    // swiftlint:disable:next identifier_name
    public let validName = "value"
}
SWIFT

status=0
swiftlint lint --config "$fixture/.swiftlint.yml" --no-cache --quiet --reporter json \
    > "$fixture/violations.json" 2> "$fixture/lint.log" || status=$?
if [[ "$status" == 0 ]]; then
    echo "SwiftLint must reject unsafe code without requiring --strict." >&2
    cat "$fixture/violations.json" >&2
    exit 1
fi

for rule in force_unwrapping force_cast force_try implicitly_unwrapped_optional unused_parameter missing_docs unhandled_throwing_task superfluous_disable_command; do
    if ! jq --exit-status --arg rule "$rule" 'any(.[]; .rule_id == $rule)' "$fixture/violations.json" > /dev/null; then
        echo "SwiftLint did not enforce $rule." >&2
        cat "$fixture/violations.json" "$fixture/lint.log" >&2
        exit 1
    fi
done

# SourceKit failures otherwise let SwiftLint silently skip some rules on Linux.
cat > "$fixture/sourcekit.yml" <<'YAML'
only_rules: [custom_rules]
custom_rules:
  sourcekit_probe:
    regex: sourceKitProbe
    match_kinds: [identifier]
YAML
printf 'let sourceKitProbe = 1\n' > "$fixture/Sources/SourceKit.swift"
swiftlint lint --config "$fixture/sourcekit.yml" --no-cache --quiet --reporter json \
    "$fixture/Sources/SourceKit.swift" > "$fixture/sourcekit.json" 2> "$fixture/sourcekit.log" || true
if ! jq --exit-status 'any(.[]; .rule_id == "sourcekit_probe")' "$fixture/sourcekit.json" > /dev/null; then
    echo "SwiftLint did not execute its SourceKit-dependent rule." >&2
    cat "$fixture/sourcekit.json" "$fixture/sourcekit.log" >&2
    exit 1
fi

echo "SwiftLint rejects unsafe patterns, accepts safe code, and executes SourceKit rules."
