# Changelog

## 0.1.0

First public release.

### Added
- `ComposableTimeStore`: `TimeStore(initialState:maxCount:reducer:)` wraps your
  root reducer so every action's resulting state is recorded, and
  `.timeTravel(_:)` installs an on-screen overlay to scrub through it. Scrubbing
  to step N is an O(1) state assignment, not an action replay, so no effects
  re-fire.
- `TimeStoreCore`: snapshots, the `TimeTravelRecorder` ring buffer (1000 steps by
  default, configurable), state diffing, and session export via `exportText()`.
- `TimeStoreUI`: the overlay itself — a docked capsule that expands into a
  scrubber, live/frozen indicator, inline state diff, and share sheet — driven by
  a recorder and two closures.
- `TimeStoreCore` and `TimeStoreUI` have no dependency on the Composable
  Architecture, so the recorder and overlay can be driven from another
  architecture by hand. A CI job enforces that layering.
- Drag-to-reposition for the overlay, with the position persisted across
  collapse/expand.
- `-TimeStoreShowOverlay` launch argument to start the overlay visible, which is
  the only way to reveal it on a physical device (the `t` shortcut is
  Simulator-only).
- macOS support for the recording, diffing, and export layers. The overlay is
  UIKit-based and iOS-only; its macOS entry points are marked unavailable with a
  message pointing at the alternative.
- `Examples/TimeStoreDemo`, a runnable iOS app consuming the package by local
  path, with a deliberately planted out-of-order-search bug to find by scrubbing.
- CI (`.github/workflows/ci.yml`): package tests on iOS and macOS (debug and
  release), the `TimeStoreCore`/`TimeStoreUI` layering guard, a TCA
  compatibility matrix (the declared floor, latest, and a non-blocking `main`),
  the Examples unit and UI test jobs, and a DocC build. Every test job asserts
  an exact test count rather than trusting exit status alone, since this package
  has previously shipped a broken overlay behind a green suite.

### Requirements
- iOS 17+, macOS 14+.
- `ComposableTimeStore` requires Composable Architecture 1.25.0 or later — the
  release that introduced `Reducer._reduce(into:action:)`, which is how a
  wrapper reducer runs its base without tripping the deprecation TCA 1.25.0 put
  on `reduce(into:action:)`.
- Recording and the overlay are compiled out unless `DEBUG` is defined. Note
  that this is `DEBUG`, not "release": a configuration duplicated from Debug
  inherits it. `TimeStoreCore` is not gated at all, because it is a library you
  call rather than one that installs itself.
