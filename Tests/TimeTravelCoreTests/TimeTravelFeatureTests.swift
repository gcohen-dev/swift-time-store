import ComposableArchitecture
import Testing
@testable import TimeTravelCore

@Reducer struct Counter {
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
@Suite struct TimeTravelFeatureTests {
  @Test func forwardsAndRecords() async {
    let recorder = TimeTravelRecorder<Counter.State>()
    let store = TestStore(initialState: Counter.State()) {
      TimeTravelFeature<Counter>(recorder: recorder) { Counter() }
    }
    await store.send(.app(.increment)) { $0.count = 1 }
    await store.send(.app(.increment)) { $0.count = 2 }
    #expect(recorder.snapshots.map(\.state.count) == [1, 2])
  }
}
