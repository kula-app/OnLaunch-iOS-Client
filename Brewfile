profile = ENV.fetch("HOMEBREW_PROFILE", "development")
profiles = %w[development analyze build test documentation]
raise "Unknown HOMEBREW_PROFILE: #{profile}" unless profiles.include?(profile)

brew "just"

if %w[development analyze].include?(profile)
  brew "actionlint"
  brew "dprint"
  brew "jq"
end

if %w[development build test].include?(profile)
  brew "xcbeautify"
end

if %w[development build].include?(profile)
  brew "xcodegen"
end

if profile == "development"
  brew "git-cliff"
  brew "pre-commit"
  # CI installs the release pinned in .swiftlint-version on Linux and macOS.
  brew "swiftlint"
end
