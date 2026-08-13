import ComposableArchitecture
import Testing
import TimeStoreCore
@testable import ComposableTimeStore

@Reducer struct GatingCounter {
  @ObservableState struct State: Equatable { var count = 0 }
  enum Action { case increment }
  var body: some Reducer<State, Action> {
    Reduce { state, action in
      switch action {
      case .increment: state.count += 1; return .none
      }
    }
  }
}

@MainActor
@Suite struct ReleaseGatingTests {
  /// In DEBUG the wrapper records every forwarded action. In release it must
  /// forward state changes but record nothing, so a shipping app retains no
  /// snapshots of its own state.
  @Test func recordingHappensOnlyInDebug() async {
    let recorder = TimeTravelRecorder<GatingCounter.State>()
    let store = TestStore(initialState: GatingCounter.State()) {
      TimeTravelFeature<GatingCounter>(recorder: recorder) { GatingCounter() }
    }

    await store.send(.app(.increment)) { $0.count = 1 }

    #if DEBUG
      #expect(recorder.snapshots.count == 1)
    #else
      #expect(recorder.snapshots.isEmpty)
    #endif
  }

  /// The base reducer must run in both configurations — gating removes
  /// recording, never the app's own behavior.
  @Test func baseReducerRunsInEveryConfiguration() async {
    let recorder = TimeTravelRecorder<GatingCounter.State>()
    let store = TestStore(initialState: GatingCounter.State()) {
      TimeTravelFeature<GatingCounter>(recorder: recorder) { GatingCounter() }
    }
    await store.send(.app(.increment)) { $0.count = 1 }
    await store.send(.app(.increment)) { $0.count = 2 }
  }
}
