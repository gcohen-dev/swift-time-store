# How It Works

TimeStore doesn't replay actions to reconstruct old state — it records the
state itself. That one decision shapes everything else described here.

## Snapshots, not action replay

A conventional "time travel" implementation replays your app's actions from
the start to reach step N. TimeStore instead takes a full value-copy snapshot
of `State` after every action and keeps it in a `TimeTravelRecorder`.
Scrubbing to step N is then just reading `recorder.snapshots[N].state` and
assigning it — an O(1) operation with no effects re-firing, no re-running of
side effects that already happened, and no risk of an effect firing twice.
The cost is memory (bounded — see below), not time.

## The wrapper action

``TimeTravelFeature`` wraps your reducer's `Action` in ``TimeTravelAction``:

```swift
public enum TimeTravelAction<Base: Reducer> {
  case app(Base.Action)
  case timeTravel(to: Int)
  case resumeLive
}
```

Every one of your app's actions arrives as `.app(_:)`; `TimeTravelFeature` runs
your original reducer against it and then records the resulting state. The
scrub and resume-live operations are cases of the *same* action enum, not a
side channel — TCA state can only change via an action reaching a reducer, so
restoring old state has to go through `reduce(into:action:)` like anything
else. There is deliberately no private setter that pokes state directly from
outside the reducer.

## Freezing while scrubbing

While `recorder.isTimeTraveling` is true, `.app(_:)` actions are dropped
without being run. This makes the scrubbed state read-only: your feature's
effects can't overwrite what you're inspecting, and nothing advances the
recording, until you resume live (which also restores the most recent
snapshot).

## The ring buffer

`TimeTravelRecorder` keeps at most `maxCount` snapshots (1000 by default).
Once that many are recorded, the oldest are dropped from the front. Each
`Snapshot` carries an `index` assigned once at record time and never reused,
so it stays a stable identifier for a step even as older snapshots are
trimmed and the array's own positions shift.

## Observation identity: why `_$willModify()` matters

This is the part that isn't obvious from reading the restore code, and the
part most likely to bite a custom integration.

TCA's `Store` deduplicates its view-notification publisher on the state's
`_$id` (the `@ObservableState` macro's identity token) — internally, it's
`core.didSet` mapped through `_$id` and piped into `removeDuplicates()`. That
dedup is what makes cheap, frequent state assignment safe: if nothing
observable actually changed, SwiftUI isn't asked to re-render.

But a restored snapshot is a *value copy* of state that was itself produced by
running your reducer — it carries the **same** `_$id` the live state already
has. A plain `state = restoredState` assignment is, from the dedup's point of
view, indistinguishable from a no-op update: the `_$id` didn't change, so the
notification is swallowed and observing views never re-render, even though the
values inside `state` are now completely different.

`TimeTravelFeature` fixes this by calling `_$willModify()` on the state after
every restore — the same mechanism `@ObservableState`'s macro generates when
replacing a nested observable value. That bumps the identity token so the next
notification isn't deduplicated away.

There's a wrinkle: `_$willModify()` on a struct only bumps *that struct's* own
identity, it doesn't recurse into nested state. For a feature whose on-screen
view observes the whole state directly, that shallow bump is enough. But if
your state has pushed/presented child screens (a navigation stack, an
`@Presents` child) that observe their own slice, restoring the parent alone
won't refresh them. Conform your state to `TimeTravelIdentityRefreshing` and
implement `refreshTimeTravelIdentity()` to call `_$willModify()` on `self` and
then recurse into each nested `@ObservableState` value; `TimeTravelFeature`
prefers that deep refresh when the state opts in, and falls back to the
shallow bump otherwise.
