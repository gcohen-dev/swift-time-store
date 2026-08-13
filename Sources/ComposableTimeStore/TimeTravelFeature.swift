import ComposableArchitecture
import CustomDump
import TimeStoreCore

public struct TimeTravelFeature<Base: TimeTravelBaseReducer>: Reducer {
  public typealias State = Base.State
  public typealias Action = TimeTravelAction<Base>

  let recorder: TimeTravelRecorder<Base.State>
  let base: Base

  public init(
    recorder: TimeTravelRecorder<Base.State>,
    @ReducerBuilder<Base.State, Base.Action> base: () -> Base
  ) {
    self.recorder = recorder
    self.base = base()
  }

  /// - Important: This reducer must be run on the main actor. It reaches the
  ///   `@MainActor` `TimeTravelRecorder` via `MainActor.assumeIsolated`, which
  ///   traps if invoked off the main actor. TCA's `Store`/`TestStore` process
  ///   actions on the main actor, so this holds for a normal root store; do not
  ///   call `reduce(into:action:)` directly from a non-main-actor context.
  ///
  /// - Note: The base reducer is run via `_reduce(into:action:)`, not
  ///   `reduce(into:action:)`. TCA 1.25.0 deprecated the latter ("Don't invoke a
  ///   reducer directly") and introduced `_reduce` as the entry point its own
  ///   composing reducers — `Reduce`, `Scope`, `ifLet`, `forEach` — use to run a
  ///   child. This reducer is a wrapper in exactly that sense, so `_reduce` is
  ///   the correct call and the only form that compiles without a deprecation
  ///   warning. `_reduce` is underscore-prefixed and carries no source-stability
  ///   promise, which is why `Package.swift` pins a TCA floor of 1.25.0 (the
  ///   release that introduced it) and why CI's non-blocking `tca-compatibility`
  ///   leg against TCA `main` watches for it changing upstream.
  public func reduce(into state: inout State, action: Action) -> Effect<Action> {
    #if DEBUG
      switch action {
      case let .app(appAction):
        let recorder = recorder
        // Freeze: drop live actions while time-traveling.
        if MainActor.assumeIsolated({ recorder.isTimeTraveling }) {
          return .none
        }
        let effect = base._reduce(into: &state, action: appAction)
        let label = Self.label(for: appAction)
        nonisolated(unsafe) let snapshot = state
        MainActor.assumeIsolated {
          recorder.record(label: label, state: snapshot)
        }
        return effect.map(Action.app)

      case let .timeTravel(to: index):
        let recorder = recorder
        nonisolated(unsafe) var restoredState: State?
        MainActor.assumeIsolated {
          guard recorder.snapshots.indices.contains(index) else { return }
          recorder.isTimeTraveling = true
          recorder.selectedIndex = index
          restoredState = recorder.snapshots[index].state
        }
        if let restoredState {
          state = restoredState
          Self.refreshObservationIdentity(&state)
        }
        return .none

      case .resumeLive:
        let recorder = recorder
        nonisolated(unsafe) var restoredState: State?
        MainActor.assumeIsolated {
          recorder.isTimeTraveling = false
          if let last = recorder.snapshots.last {
            recorder.selectedIndex = recorder.snapshots.count - 1
            restoredState = last.state
          }
        }
        if let restoredState {
          state = restoredState
          Self.refreshObservationIdentity(&state)
        }
        return .none
      }
    #else
      // Release: the wrapper is a pass-through. Types are unchanged so consumer
      // code compiles identically, but no state is captured and the scrub
      // actions are inert.
      switch action {
      case let .app(appAction):
        return base._reduce(into: &state, action: appAction).map(Action.app)
      case .timeTravel, .resumeLive:
        return .none
      }
    #endif
  }

  static func label(for action: Base.Action) -> String {
    var out = ""
    customDump(action, to: &out)
    return out
  }

  /// Bumps the observable identity of `state` (when it is `@ObservableState`) so
  /// the store notifies SwiftUI after a wholesale time-travel restore.
  ///
  /// `Store` de-duplicates its view-notification publisher on the state's `_$id`
  /// (`Store.swift`: `core.didSet` → `map(_$id)` → `removeDuplicates`). A restored
  /// snapshot is a value copy that carries the *same* `_$id`, so without this the
  /// update is swallowed and observing views never re-render. `_$willModify()` is
  /// the same mechanism `@ObservableState`'s macro uses when replacing a nested
  /// observable value. No-ops for non-observable state.
  static func refreshObservationIdentity(_ state: inout State) {
    // Prefer a deep refresh when the state opts in (handles nested/pushed child
    // screens); otherwise fall back to a shallow, root-only identity bump.
    if var refreshable = state as? any TimeTravelIdentityRefreshing {
      refreshable.refreshTimeTravelIdentity()
      if let refreshed = refreshable as? State { state = refreshed }
    } else if var observable = state as? any ObservableState {
      observable._$willModify()
      if let refreshed = observable as? State { state = refreshed }
    }
  }
}
