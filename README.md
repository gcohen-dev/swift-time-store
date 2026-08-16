# TimeStore

[![CI](https://github.com/gcohen-dev/swift-time-store/actions/workflows/ci.yml/badge.svg)](https://github.com/gcohen-dev/swift-time-store/actions/workflows/ci.yml)
[![Swift](https://img.shields.io/badge/Swift-6.1%2B-fa7343.svg?logo=swift&logoColor=white)](https://swift.org)
[![Platforms](https://img.shields.io/badge/Platforms-iOS%20%7C%20macOS-1a7fd6.svg?logo=apple&logoColor=white)](#platforms)
[![License](https://img.shields.io/badge/License-MIT-lightgrey.svg)](LICENSE)

**Have you ever wanted to control time?**

Time has been mocking us for our entire careers. It runs in one direction, keeps no
receipts, and by the moment you notice something is wrong the state that caused it is
already gone — overwritten by whatever replaced it. You saw the bug. You cannot prove
it. You certainly cannot reproduce it.

TimeStore makes time negotiable. Every action your app dispatches leaves a snapshot
behind, so you can go back and stand inside the exact moment before things broke — not
a log of it, not a screenshot of it, but the app itself, in that state, again.

Time-travel debugging for [Composable Architecture](https://github.com/pointfreeco/swift-composable-architecture) apps. Scrub backward and forward through your app's recorded state, inspect the diff between any two steps, and export a session report.

## Demo

<video src="https://github.com/user-attachments/assets/53e265d2-3c16-42d7-89be-a700373dcd33" controls width="100%"></video>

▶︎ [Watch the demo](https://github.com/user-attachments/assets/53e265d2-3c16-42d7-89be-a700373dcd33) — the player above renders on GitHub; elsewhere, use this link.

## Installation

```swift
.package(url: "https://github.com/gcohen-dev/swift-time-store", from: "0.1.0")
```

Then add `ComposableTimeStore` to your target.

## Usage

Build your root store with `TimeStore` and install the overlay with `.timeTravel(_:)`:

```swift
import ComposableTimeStore

@main
struct MyApp: App {
  @State private var store: StoreOf<TimeTravelFeature<AppFeature>> =
    TimeStore(initialState: AppFeature.State()) { AppFeature() }

  var body: some Scene {
    WindowGroup {
      ContentView(store: store.scope(state: \.self, action: \.app))
        .timeTravel(store)
    }
  }
}
```

The overlay window is installed hidden. To reveal it:

- **In the Simulator**, press `t`. (This intercepts the key event via private API and works only in the Simulator.)
- **On a physical device**, pass the launch argument `-TimeStoreShowOverlay`, which starts the overlay visible. Set it in **Product ▸ Scheme ▸ Edit Scheme… ▸ Run ▸ Arguments ▸ Arguments Passed On Launch**. There is no `t` shortcut on a device, so without this the tool is inert on hardware.

`TimeStore` also takes `maxCount:` (default 1000) if a thousand full copies of your root state is more memory than you want a debug build holding.

**On a fresh Xcode 26 project**, building your root store like this can fail
with `error: circular reference` pointing at a `@Reducer` macro expansion.
That's a Swift compiler / TCA interaction triggered by Xcode 26's new
"Default Actor Isolation = MainActor" default for new targets — not a
TimeStore bug, and not specific to this package. See
[Troubleshooting](Sources/ComposableTimeStore/Documentation.docc/Troubleshooting.md)
for the fix (one build setting) and why annotating individual reducers is
not the way to work around it.

## `DEBUG` builds only

On the `ComposableTimeStore` path above, recording and the overlay are compiled out unless `DEBUG` is defined: the wrapper reducer becomes a pass-through and the overlay is never installed. Public types and signatures are identical in every configuration, so your code compiles the same way — you just get no snapshots and no overlay. If you test in a release configuration and see nothing, that is why.

Two things that guarantee is *not*:

- **It is not "release builds".** The gate is `#if DEBUG`, which your project controls. Duplicating the Debug configuration to make a Staging/Beta/QA/Internal one — Xcode's normal way to add a configuration — carries `DEBUG` along with it, and such a build records a full copy of your root state after every action. Check `SWIFT_ACTIVE_COMPILATION_CONDITIONS` for the configurations you distribute.
- **It does not cover `TimeStoreCore`.** That target contains no `#if DEBUG` at all. `TimeTravelRecorder.record(label:state:)`, `diff(at:)` and `exportText()` are public and work in every configuration, because it's a plain library you call rather than something that installs itself. If you drive the recorder by hand, you are recording wherever you called it.

See the "Release builds" DocC article for the full picture.

## Example app

`Examples/TimeStoreDemo` is a runnable iOS app that consumes this package by local path: a navigation stack over a counter demo and a todos demo, the latter with a search bar carrying a **deliberately planted bug** — every keystroke fires an un-cancelled request and slower earlier responses overwrite newer results, so the list ends up showing stale data. Scrubbing back through the recorded steps is how you see it happen. It's the fastest way to understand what the tool is for.

Open `Examples/TimeStoreDemo/TimeStoreDemo.xcodeproj` and run; press `t` in the Simulator to reveal the overlay.

## Products

| Product | TCA | Contents |
|---|---|---|
| `ComposableTimeStore` | yes | `TimeStore`, the wrapper reducer, `.timeTravel(_:)` — what most apps want |
| `TimeStoreCore` | no | snapshots, diffing, the recorder, `exportText()` |
| `TimeStoreUI` | no | the overlay, driven by a recorder and two closures |

`TimeStoreCore` and `TimeStoreUI` do not depend on TCA, so the recorder and overlay can be driven by hand from another architecture. That path is available but not a documented, supported one — automatic recording and restore are inherently reducer-based.

## Platforms

iOS 17+ and macOS 14+. The overlay is UIKit-based and iOS-only; on macOS the recorder, diffing, and export work, and the overlay entry points are marked unavailable with a message pointing at them.

`ComposableTimeStore` requires Composable Architecture 1.25.0 or later, the release that introduced `Reducer._reduce(into:action:)` — the entry point TCA's own composing reducers use to run a child, and the only form that runs your reducer without a deprecation warning. `TimeStoreCore` and `TimeStoreUI` have no TCA dependency at all.

## Documentation

Full guides are available via DocC: `swift package generate-documentation --target ComposableTimeStore`. See "Getting started", "How it works", "Using it without TCA", and "Release builds".

## License

MIT
