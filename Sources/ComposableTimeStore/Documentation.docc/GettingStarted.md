# Getting Started

Add TimeStore to your app and get a scrubbable, exportable recording of every
state change with two changes to your root view.

## Installation

Add the package to your `Package.swift` (or via Xcode's "Add Package
Dependency"):

```swift
.package(url: "https://github.com/<owner>/swift-time-store", from: "0.1.0")
```

Then add `ComposableTimeStore` as a dependency of your app target. If you don't
use TCA, or only want the recording/export pieces without the reducer wrapper,
see <doc:WithoutTCA> instead — this article assumes a normal TCA app.

## Build your store with `TimeStore`

Wherever you currently create your root store, replace `Store(initialState:
reducer:)` with ``TimeStore(initialState:reducer:)``. It builds and owns a
`TimeTravelRecorder` internally, so there's no separate object to manage:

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

Two things changed from a plain TCA app:

- The store's `Action` is now ``TimeTravelAction`` rather than
  `AppFeature.Action` — your feature's actions are still there, wrapped under
  `.app(_:)`. That's why the child view is handed
  `store.scope(state: \.self, action: \.app)`: the scope narrows the action
  case path back down to your original action type, so `ContentView` doesn't
  need to know time-travel exists.
- `.timeTravel(store)` installs the overlay. It reads the recorder that
  ``TimeTravelFeature`` bound to the store, so you don't pass a recorder or
  wire up callbacks yourself — everything is derived from the store you just
  built.

## Show the overlay

In the iOS Simulator, press **t** to show or hide the overlay. (This uses a
private API to intercept the key event and only works in the Simulator — see
<doc:ReleaseBuilds> for why it, and everything else here, has no effect at all
in a release build.) The overlay docks a small capsule to the right edge that
shows your current step out of the total recorded; tap it to expand into a
full inspector with a scrubber, a live/frozen indicator, a state diff, and a
share button that exports the whole session as text.

From here, <doc:HowItWorks> explains what's actually happening on each scrub,
and <doc:ReleaseBuilds> explains what to expect (and not expect) outside of
DEBUG builds.
