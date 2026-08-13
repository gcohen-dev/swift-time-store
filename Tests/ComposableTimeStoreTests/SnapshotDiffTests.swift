import ComposableArchitecture
import Testing
import TimeStoreCore

@testable import ComposableTimeStore

// `recorder.diff(at:)` is only ever populated by recording, which is DEBUG-only
// (see TimeTravelFeature.swift). Every assertion below depends on that, and
// this file also references `Counter`, which is itself gated in
// TimeTravelFeatureTests.swift — so the whole suite is gated to match.
#if DEBUG

@MainActor
@Suite struct SnapshotDiffTests {
  @Test func firstSnapshotHasNoPriorToDiff() async {
    let recorder = TimeTravelRecorder<Counter.State>()
    let store = TestStore(initialState: Counter.State()) {
      TimeTravelFeature<Counter>(recorder: recorder) { Counter() }
    }
    await store.send(.app(.increment)) { $0.count = 1 }

    #expect(recorder.diff(at: 0) == .initial)
  }

  @Test func changedSnapshotProducesNonEmptyDiffText() async {
    let recorder = TimeTravelRecorder<Counter.State>()
    let store = TestStore(initialState: Counter.State()) {
      TimeTravelFeature<Counter>(recorder: recorder) { Counter() }
    }
    await store.send(.app(.increment)) { $0.count = 1 }
    await store.send(.app(.increment)) { $0.count = 2 }

    let diff = recorder.diff(at: 1)
    guard case let .changed(text) = diff else {
      Issue.record("expected .changed, got \(String(describing: diff))")
      return
    }
    #expect(!text.isEmpty)
    #expect(text.contains("count"))
  }

  @Test func outOfBoundsReturnsNil() async {
    let recorder = TimeTravelRecorder<Counter.State>()
    #expect(recorder.diff(at: 5) == nil)
  }
}

#endif
