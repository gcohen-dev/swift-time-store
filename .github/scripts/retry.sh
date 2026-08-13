#!/usr/bin/env bash
# Retries a command up to 3 times with a short linear backoff.
#
# Why this exists: two transient SwiftPM checkout races were observed during
# cold-cache `xcodebuild` package resolution in this project, and both were
# cleared by a bare retry with no code change. This script exists to absorb
# exactly that class of known-benign flake so CI isn't noisy about it.
#
# Only wrap package *resolution* (swift package resolve/update/edit,
# xcodebuild -resolvePackageDependencies) in this. Never wrap a *test*
# invocation (swift test, xcodebuild test) in a retry: a flaky test result
# must fail loudly and immediately, not get laundered into a pass on attempt
# 2 or 3.
set -euo pipefail

max_attempts=3
attempt=1
until "$@"; do
  status=$?
  if [ "$attempt" -ge "$max_attempts" ]; then
    echo "::error::Command failed after ${max_attempts} attempts (exit ${status}): $*"
    exit "$status"
  fi
  wait_seconds=$((attempt * 5))
  echo "Attempt ${attempt}/${max_attempts} failed (exit ${status}): $*"
  echo "Retrying in ${wait_seconds}s..."
  sleep "$wait_seconds"
  attempt=$((attempt + 1))
done
