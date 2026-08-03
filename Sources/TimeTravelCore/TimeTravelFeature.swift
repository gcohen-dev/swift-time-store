import ComposableArchitecture
import CustomDump

public struct TimeTravelFeature<Base: Reducer>: Reducer {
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
  public func reduce(into state: inout State, action: Action) -> Effect<Action> {
    switch action {
    case let .app(appAction):
      let recorder = recorder
      // Freeze: drop live actions while time-traveling.
      if MainActor.assumeIsolated({ recorder.isTimeTraveling }) {
        return .none
      }
      let effect = base.reduce(into: &state, action: appAction)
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
      }
      return .none
    }
  }

  static func label(for action: Base.Action) -> String {
    var out = ""
    customDump(action, to: &out)
    return out
  }
}
