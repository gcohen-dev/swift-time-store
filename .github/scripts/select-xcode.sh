#!/usr/bin/env bash
# Selects a specific Xcode version if the runner image has it installed,
# otherwise falls back to the newest Xcode actually present under
# /Applications. Always prints which one was selected and the resulting
# toolchain version.
#
# Why this exists: pinning every CI job to one hardcoded, possibly-absent
# Xcode path (e.g. because a runner image predates that release) would fail
# all six jobs identically with an opaque "invalid developer dir" error that
# looks like a repo problem rather than a runner-image problem. Falling back
# and logging the choice turns that into an informative failure instead: if
# the fallback toolchain is too old for this package's
# `swift-tools-version: 6.1`, the build still fails, but on its own, with a
# real diagnostic that names the actual problem (an unsupported tools
# version) rather than a missing path.
set -euo pipefail

preferred_version="${1:-26.6}"
preferred_path="/Applications/Xcode_${preferred_version}.app"

if [ -d "$preferred_path" ]; then
  selected="$preferred_path"
else
  # GitHub-hosted macOS runners install multiple Xcode versions side by side
  # as /Applications/Xcode_<version>.app. Find the newest by version sort.
  newest=""
  newest_version=""
  for candidate in /Applications/Xcode_*.app; do
    [ -d "$candidate" ] || continue
    version="${candidate#/Applications/Xcode_}"
    version="${version%.app}"
    if [ -z "$newest_version" ]; then
      newest_version="$version"
      newest="$candidate"
    else
      higher=$(printf '%s\n%s\n' "$newest_version" "$version" | sort -V | tail -n1)
      if [ "$higher" = "$version" ]; then
        newest_version="$version"
        newest="$candidate"
      fi
    fi
  done

  if [ -n "$newest" ]; then
    selected="$newest"
  elif [ -d "/Applications/Xcode.app" ]; then
    # No versioned installs found at all; fall back to whatever Xcode.app
    # itself resolves to (some images only carry this unversioned copy).
    selected="/Applications/Xcode.app"
  else
    echo "::error::No Xcode installation found under /Applications."
    exit 1
  fi
fi

if [ "$selected" = "$preferred_path" ]; then
  echo "Requested Xcode ${preferred_version}, and it is present: selecting ${selected}"
else
  echo "Requested Xcode ${preferred_version}, but ${preferred_path} is not on this runner."
  echo "Falling back to the newest Xcode actually installed: ${selected}"
fi

sudo xcode-select -s "${selected}"
echo "xcode-select -p: $(xcode-select -p)"
xcodebuild -version
swift --version
