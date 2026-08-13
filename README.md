# TimeStore

Time-travel debugging for [Composable Architecture](https://github.com/pointfreeco/swift-composable-architecture) apps. Scrub backward and forward through your app's recorded state, inspect the diff between any two steps, and export a session report.

## Installation

```swift
.package(url: "https://github.com/<owner>/swift-time-store", from: "0.1.0")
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

Press `t` in the simulator to show or hide the overlay.

## Release builds

Recording and the overlay are compiled out in release builds: the wrapper reducer becomes a pass-through and the overlay modifier returns its content unchanged. Public types and signatures are identical in every configuration, so your code compiles the same way — you just get no snapshots and no overlay in a release build. If you test in a release configuration and see nothing, that is why.

## Products

| Product | TCA | Contents |
|---|---|---|
| `ComposableTimeStore` | yes | `TimeStore`, the wrapper reducer, `.timeTravel(_:)` — what most apps want |
| `TimeStoreCore` | no | snapshots, diffing, the recorder, `exportText()` |
| `TimeStoreUI` | no | the overlay, driven by a recorder and two closures |

`TimeStoreCore` and `TimeStoreUI` do not depend on TCA, so the recorder and overlay can be driven by hand from another architecture. That path is available but not a documented, supported one — automatic recording and restore are inherently reducer-based.

## Platforms

iOS 17+ and macOS 14+. The overlay is UIKit-based and iOS-only; on macOS the recorder, diffing, and export work, and the overlay entry points are marked unavailable with a message pointing at them.

## Documentation

Full guides are available via DocC: `swift package generate-documentation --target ComposableTimeStore`. See "Getting started", "How it works", "Using it without TCA", and "Release builds".

## License

MIT
