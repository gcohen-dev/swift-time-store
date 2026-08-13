import ComposableArchitecture
import Testing
import TimeStoreCore
@testable import ComposableTimeStore

// This entire suite asserts recording/scrubbing behavior that only exists in
// DEBUG (see TimeTravelFeature.swift's `#if DEBUG` gating). None of it is
// meaningful in release, so the whole file is gated rather than leaving
// assertions that fail an unfiltered `swift test -c release`.
#if DEBUG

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

  @Test func scrubRestoresStateAndFreezes() async {
    let recorder = TimeTravelRecorder<Counter.State>()
    let store = TestStore(initialState: Counter.State()) {
      TimeTravelFeature<Counter>(recorder: recorder) { Counter() }
    }
    await store.send(.app(.increment)) { $0.count = 1 }
    await store.send(.app(.increment)) { $0.count = 2 }

    // Scrub back to index 0 (count == 1).
    await store.send(.timeTravel(to: 0)) { $0.count = 1 }
    #expect(recorder.isTimeTraveling)
    #expect(recorder.selectedIndex == 0)

    // Frozen: app actions are dropped, no state change, nothing recorded.
    await store.send(.app(.increment))
    #expect(recorder.snapshots.count == 2)

    // Resume live returns to latest snapshot (count == 2).
    await store.send(.resumeLive) { $0.count = 2 }
    #expect(!recorder.isTimeTraveling)
  }

  // Regression: a wholesale time-travel restore must bump the observable
  // identity (`_$id`), otherwise `Store` de-duplicates the change on `_$id` and
  // observing SwiftUI views never re-render (the counter would appear frozen).
  @Test func timeTravelRefreshesObservationIdentity() async {
    let recorder = TimeTravelRecorder<Counter.State>()
    let store = TestStore(initialState: Counter.State()) {
      TimeTravelFeature<Counter>(recorder: recorder) { Counter() }
    }
    await store.send(.app(.increment)) { $0.count = 1 }
    await store.send(.app(.increment)) { $0.count = 2 }

    let idBeforeScrub = store.state._$id
    await store.send(.timeTravel(to: 0)) { $0.count = 1 }
    #expect(store.state._$id != idBeforeScrub)

    let idBeforeResume = store.state._$id
    await store.send(.resumeLive) { $0.count = 2 }
    #expect(store.state._$id != idBeforeResume)
  }
}

#endif
