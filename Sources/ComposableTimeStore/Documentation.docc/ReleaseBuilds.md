# Release Builds

Recording and the overlay only exist in `DEBUG` builds. This is the single
most likely source of "it's not working" reports, so read this before filing
one.

## What's compiled out

- ``TimeTravelFeature``'s `reduce(into:action:)` has two implementations
  behind `#if DEBUG`. In DEBUG, it records a snapshot after every action and
  handles `.timeTravel(to:)` / `.resumeLive` by restoring state. Outside
  DEBUG, it collapses to a pass-through: `.app(_:)` runs your base reducer and
  nothing else, and `.timeTravel`/`.resumeLive` are inert no-ops. No state is
  ever captured, and no restore is attempted.
- The `.timeTravel(_:)` view modifier (and the recorder-based overload in
  `TimeStoreUI`) is a pass-through outside DEBUG: it returns its content
  unchanged. The overlay window is never created; the `t` keyboard shortcut is
  never registered (it's additionally gated to the Simulator).

## Why this matters to you

**Public types and signatures are identical across configurations.** The
return types of ``TimeStore(initialState:reducer:)`` and `.timeTravel(_:)` do
not change between DEBUG and release — both stay `StoreOf<TimeTravelFeature<Base>>`
and `some View` respectively in every configuration. This means your code
compiles exactly the same way whether you build for debug or release; there is
no conditional-compilation burden on your app, and nothing to `#if DEBUG`
around at your call sites.

**If you build and run in a release configuration, you will see no overlay
and no snapshots. This is intentional, not a bug.** The `t` shortcut will do
nothing, `recorder.snapshots` (if you're on the `TimeTravelRecorder`-based
path) will stay empty, and `exportText()` will report zero recorded steps.
None of that indicates a broken integration — it indicates the release build
correctly stripped a debug-only tool. If you need to verify the time-travel
behavior itself, do it in a DEBUG (or equivalent non-release) build.

## Why it's built this way

Recording every action's full state and running a UIKit overlay window are
not something you want shipping to end users — the memory cost of the ring
buffer and the private-API keyboard shortcut swizzling in particular have no
place in a release binary. Compiling them out entirely (rather than gating
them behind a runtime flag) means there is no code path, no memory overhead,
and no swizzled method left in a release build to reason about, audit, or
accidentally trigger.
