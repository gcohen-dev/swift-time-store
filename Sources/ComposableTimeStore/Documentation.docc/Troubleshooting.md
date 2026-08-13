# Troubleshooting

Diagnose the error you're most likely to hit integrating this package into a
fresh Xcode project, and why it isn't this package's fault.

## Symptom

Your app target fails to build with something like:

```
error: circular reference
extension AppFeature: ComposableArchitecture.Reducer {}
...
note: while resolving type 'ReducerOf<`Self`>'
note: in expansion of macro 'Reducer' on struct 'AppFeature' here
```

The error points at a macro expansion, not at any line you wrote, and there
is no obvious construct in your reducer to blame — no matter how simple the
reducer is, the cycle can still appear.

## Cause

Xcode 26 sets **Default Actor Isolation** to `MainActor` for new projects.
Under that setting, TCA's `@Reducer` macro currently trips a circular
reference in the Swift compiler while resolving the opaque `some
ReducerOf<Self>` return type for a reducer's `body`. Default isolation alone
is sufficient to reproduce it — no particular reducer shape and no
concurrency upcoming-feature flag is required.

**This is not a TimeStore bug.** It affects any TCA app built with Default
Actor Isolation set to `MainActor`, whether or not it uses this package —
`ComposableTimeStore` merely wraps your reducer, so the first `@Reducer` type
your app target compiles under that isolation setting is enough to surface
it.

## Fix

In the affected target's build settings, set **Default Actor Isolation**
(`SWIFT_DEFAULT_ACTOR_ISOLATION`) to **`nonisolated`** (Xcode's picker shows
this as "Nonisolated"; the raw build setting value is `Unspecified`). This is
the isolation regime Swift Package Manager targets already build under by
default, so package code — this one included — is unaffected either way.

## Scope warning

Two things that look like narrower workarounds are not:

- **It is not limited to reducers with a nested `@Reducer enum`.** A bare
  `@Reducer struct` whose entire body is a single built-in reducer (e.g.
  `BindingReducer()`) can cycle too.
- **Manifestation is compile-order dependent.** Annotating one type
  `nonisolated` to silence its cycle has been observed to move the cycle onto
  a *different* type in the same module, rather than resolving it. Don't
  chase this by annotating individual declarations — fix it once, at the
  target level, with the build setting above.

## Provenance

Reproduced with TCA 1.26.1, Xcode 26.6, Swift 6.3.3. Upstream tracking:
[pointfreeco/swift-composable-architecture discussion #3714](https://github.com/pointfreeco/swift-composable-architecture/discussions/3714)
and
[issue #3768](https://github.com/pointfreeco/swift-composable-architecture/issues/3768).
