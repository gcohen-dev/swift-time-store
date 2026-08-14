# Getting Started

Add TimeStore to your app and get a scrubbable, exportable recording of every
state change with two changes to your root view.

## Installation

Add the package to your `Package.swift` (or via Xcode's "Add Package
Dependency"):

```swift
.package(url: "https://github.com/gcohen-dev/swift-time-store", from: "0.1.0")
```

Then add `ComposableTimeStore` as a dependency of your app target. If you don't
use TCA, or only want the recording/export pieces without the reducer wrapper,
see <doc:WithoutTCA> instead — this article assumes a normal TCA app.

## Build your store with `TimeStore`

Wherever you currently create your root store, replace `Store(initialState:
reducer:)` with ``TimeStore(initialState:maxCount:reducer:)``. It builds and owns a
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

The overlay window is installed hidden, so there is always a step that reveals
it. Which one depends on where you're running.

### In the Simulator: press `t`

Press **t** to show or hide the overlay. This uses a private API to intercept
the key event, and it works only in the Simulator — the Simulator translates
your Mac's keyboard into the private `UIEvent` properties the interception
reads, which a real device's hardware keyboard does not populate the same way.

### On a physical device: the `-TimeStoreShowOverlay` launch argument

There is no `t` shortcut on a device, so pass the launch argument
`-TimeStoreShowOverlay` instead. It starts the overlay visible rather than
hidden:

1. **Product ▸ Scheme ▸ Edit Scheme…** (or ⌘<).
2. Select **Run** in the sidebar, then the **Arguments** tab.
3. Under **Arguments Passed On Launch**, click **+** and enter
   `-TimeStoreShowOverlay`.

Run on the device and the overlay is on screen from launch. Uncheck the
argument to go back to hidden.

Without this, the tool is silently inert on hardware — worth knowing precisely
because a bug that only reproduces on a device is exactly when you reach for a
time-travel debugger. The argument also works in the Simulator, and is how the
package's own UI tests reveal the overlay.

### What you get

The overlay docks a small capsule to the right edge that shows your current
step out of the total recorded; tap it to expand into a full inspector with a
scrubber, a live/frozen indicator, a state diff, and a share button that
exports the whole session as text.

Both reveal mechanisms, and the recording behind them, exist only in builds
that define `DEBUG` — see <doc:ReleaseBuilds>, which also covers the two ways
that is narrower than "release builds": a Staging or Beta configuration
duplicated from Debug still records, and `TimeStoreCore` is not gated at all.

From here, <doc:HowItWorks> explains what's actually happening on each scrub.
