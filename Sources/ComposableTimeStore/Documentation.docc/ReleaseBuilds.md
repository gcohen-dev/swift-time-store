# Release Builds

`ComposableTimeStore`'s recording and overlay only exist in `DEBUG` builds.
This is the single most likely source of "it's not working" reports, so read
this before filing one — and read the two warnings below, because the
guarantee is narrower than "it can't ship."

## The gate is `DEBUG`, not "release"

Everything on this page is controlled by `#if DEBUG`, which is set by the
`SWIFT_ACTIVE_COMPILATION_CONDITIONS` build setting in *your* project, not by
anything this package can see. "Release build" is shorthand for "a
configuration without `DEBUG`" throughout this article. Those are usually the
same thing. They are not always.

> Warning: A configuration that inherits `DEBUG` records, whatever it is
> called. Xcode's standard way to make a Staging, Beta, QA, or Internal
> configuration is to duplicate the Debug configuration, which carries
> `DEBUG` over with it. In such a build this package captures a full value
> copy of your root app state after **every** action into a 1000-snapshot
> ring buffer and installs the overlay window (hidden until revealed). If
> you distribute a build from a `DEBUG`-inheriting configuration, it is
> recording your users' state in memory.
>
> To check, select the configuration in your target's build settings and
> confirm `DEBUG` is absent from `SWIFT_ACTIVE_COMPILATION_CONDITIONS`. If
> your state is large or sensitive and you want the buffer smaller anyway,
> pass ``TimeStore(initialState:maxCount:reducer:)`` a lower `maxCount`.

## The gate covers `ComposableTimeStore`, not `TimeStoreCore`

> Warning: `TimeStoreCore` contains no `#if DEBUG` at all.
> `TimeTravelRecorder`, `record(label:state:)`, `diff(at:)` and `exportText()`
> are public and fully functional in every configuration, because
> `TimeStoreCore` is a plain library you drive yourself rather than something
> that installs itself into your app. If you construct a recorder and call
> `record()` — the manual integration described in <doc:WithoutTCA> — you are
> recording in whatever configuration you called it in, release included.
> Nothing strips those calls for you.

The `#if DEBUG` gating described below applies to the `ComposableTimeStore`
path: the wrapper reducer that records automatically, and the overlay that
installs itself into a window. That is the path most apps use, and on that
path the guarantee holds.

## What's compiled out

- ``TimeTravelFeature``'s `reduce(into:action:)` has two implementations
  behind `#if DEBUG`. In DEBUG, it records a snapshot after every action and
  handles `.timeTravel(to:)` / `.resumeLive` by restoring state. Outside
  DEBUG, it collapses to a pass-through: `.app(_:)` runs your base reducer and
  nothing else, and `.timeTravel`/`.resumeLive` are inert no-ops. No state is
  ever captured, and no restore is attempted.
- The `.timeTravel(_:)` view modifier is a pass-through outside DEBUG: it
  returns its content unchanged. In the recorder-based overload in
  `TimeStoreUI` the modifier is still attached, but the installer body it
  calls is `#if DEBUG`-gated, so no overlay window is ever created and the `t`
  keyboard shortcut is never registered (that shortcut is additionally gated
  to the Simulator, so it is unavailable on a physical device even in DEBUG —
  see <doc:GettingStarted> for the launch argument that reveals the overlay
  there).

## Why this matters to you

**Public types and signatures are identical across configurations.** The
return types of ``TimeStore(initialState:maxCount:reducer:)`` and
`.timeTravel(_:)` do not change between DEBUG and release — both stay
`StoreOf<TimeTravelFeature<Base>>` and `some View` respectively in every
configuration. This means your code compiles exactly the same way whether you
build for debug or release; there is no conditional-compilation burden on your
app, and nothing to `#if DEBUG` around at your call sites.

**In a build without `DEBUG`, the `ComposableTimeStore` path produces no
overlay and no snapshots. This is intentional, not a bug.** The `t` shortcut
and the `-TimeStoreShowOverlay` launch argument will both do nothing, the
recorder that ``TimeStore(initialState:maxCount:reducer:)`` owns internally
stays empty, and an `exportText()` of it would report zero recorded steps.
None of that indicates a broken integration — it indicates the build correctly
stripped a debug-only tool. If you need to verify the time-travel behavior
itself, do it in a build whose configuration defines `DEBUG`.

Note the scope of that paragraph once more: it is about the recorder
`TimeStore` creates and drives for you. A recorder *you* create and call
`record()` on yourself is not covered by it.

## Why it's built this way

Recording every action's full state and running a UIKit overlay window are
not something you want shipping to end users — the memory cost of the ring
buffer and the private-API keyboard shortcut swizzling in particular have no
place in a release binary. Compiling them out entirely (rather than gating
them behind a runtime flag) means there is no code path, no memory overhead,
and no swizzled method left in a `DEBUG`-free build to reason about, audit, or
accidentally trigger.

The corollary is the one in the second warning above: that reasoning applies
to code this package installs on your behalf. It cannot apply to a library
function you call directly, which is why `TimeStoreCore` doesn't try.
