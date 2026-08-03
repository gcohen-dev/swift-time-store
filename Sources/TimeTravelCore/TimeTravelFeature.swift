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

  public func reduce(into state: inout State, action: Action) -> Effect<Action> {
    switch action {
    case let .app(appAction):
      let effect = base.reduce(into: &state, action: appAction)
      let label = Self.label(for: appAction)
      nonisolated(unsafe) let snapshot = state
      let recorder = recorder
      MainActor.assumeIsolated {
        recorder.record(label: label, state: snapshot)
      }
      return effect.map(Action.app)

    case .timeTravel, .resumeLive:
      // Handled in Task 4.
      return .none
    }
  }

  static func label(for action: Base.Action) -> String {
    var out = ""
    customDump(action, to: &out)
    return out
  }
}
