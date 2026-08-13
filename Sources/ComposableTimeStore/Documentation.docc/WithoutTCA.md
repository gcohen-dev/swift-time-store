# Using It Without TCA

`ComposableTimeStore` — the ``TimeStore(initialState:maxCount:reducer:)`` factory, the
wrapper reducer, and the store-based `.timeTravel(_:)` overlay — is built on
top of two lower-level, TCA-independent products: `TimeStoreCore` and
`TimeStoreUI`. If your app isn't built on TCA, or you want the recorder and
overlay without the reducer wrapper, you can drive them directly.

> Important: this path is available, but it is **not** a documented,
> supported integration the way the TCA path is. Automatic recording (capture
> a snapshot after every action) and automatic restore (assign old state back
> through a reducer) are both inherently reducer-based — without a reducer in
> the loop, you're responsible for both halves yourself, as described below.

> Warning: **On this path, nothing is compiled out in release builds.**
> `TimeStoreCore` contains no `#if DEBUG` whatsoever: `TimeTravelRecorder`,
> `record(label:state:)`, `diff(at:)` and `exportText()` are public and fully
> functional in every configuration. The `#if DEBUG` guarantee described in
> <doc:ReleaseBuilds> covers `ComposableTimeStore` — the wrapper reducer that
> records automatically and the overlay that installs itself — because those
> are things the package does on your behalf and can therefore choose not to
> do. A `record()` call you wrote is a call you made, and it records in
> whatever configuration it runs in. If you don't want a release build
> retaining full copies of your app state, `#if DEBUG` your own recorder and
> your own `record()` calls. (The overlay *window* is still gated: the
> installer body in `TimeStoreUI` is `#if DEBUG`, so no overlay appears in a
> release build even here. It's the recording that isn't.)

## Recording

Construct a `TimeTravelRecorder<State>` (from `TimeStoreCore`) yourself and
call `record(label:state:)` at whatever points in your own architecture
correspond to "an action happened, here's the resulting state":

```swift
import TimeStoreCore

let recorder = TimeTravelRecorder<MyState>()

func handle(_ action: MyAction) {
  // ... your own dispatch logic mutates `state` ...
  recorder.record(label: "\(action)", state: state)
}
```

There's no reducer to intercept for you, so `record` has to be called
explicitly at every point you want captured.

## Installing the overlay

`TimeStoreUI` exposes a recorder-driven overload of the overlay that doesn't
know about TCA at all:

```swift
import TimeStoreUI

someRootView
  .timeTravel(
    recorder: recorder,
    onScrub: { index in /* restore state at index — see below */ },
    onResumeLive: { /* resume live — see below */ }
  )
```

## Restore is the caller's responsibility

This is the key difference from the TCA path. `onScrub` hands you the index
the user scrubbed to; it does not restore anything for you. You read the
snapshot yourself and apply it however your architecture updates state:

```swift
onScrub: { index in
  let snapshot = recorder.snapshots[index].state
  apply(snapshot)  // however your app assigns/publishes new state
}
```

Likewise, `onResumeLive` only tells you the user asked to stop time-traveling
— restoring the latest state (if you want to snap back to it) and clearing any
"frozen" flag you maintain are also on you. Nothing in `TimeStoreCore` or
`TimeStoreUI` will pause your own action handling while scrubbing, either;
if you want a read-only freeze like the TCA integration provides, implement it
in your own dispatch path.
