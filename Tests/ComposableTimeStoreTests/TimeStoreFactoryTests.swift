import ComposableArchitecture
import Testing
import TimeStoreCore
@testable import ComposableTimeStore

/// `TimeStore` owns the recorder it creates, so the only way a consumer can
/// influence the snapshot bound is the `maxCount:` parameter. These tests
/// exist because that plumbing is otherwise invisible: `timeTravelRecorderBox`
/// is `package`, so nothing outside this package can observe whether the
/// argument was actually applied.
///
/// Deliberately not `#if DEBUG`-gated: `TimeStore` builds and binds a recorder
/// in every configuration (only *recording* is gated), so this holds in release
/// too and is worth asserting there.
@MainActor
@Suite struct TimeStoreFactoryTests {
  private func boundRecorder(
    _ store: StoreOf<TimeTravelFeature<GatingCounter>>
  ) -> TimeTravelRecorder<GatingCounter.State>? {
    store.timeTravelRecorderBox as? TimeTravelRecorder<GatingCounter.State>
  }

  @Test func maxCountIsForwardedToTheOwnedRecorder() {
    let store: StoreOf<TimeTravelFeature<GatingCounter>> =
      TimeStore(initialState: GatingCounter.State(), maxCount: 7) { GatingCounter() }
    #expect(boundRecorder(store)?.maxCount == 7)
  }

  /// Guards the two independent `1000` literals — `TimeStore`'s default argument
  /// and `TimeTravelRecorder.init(maxCount:)`'s — against drifting apart, which
  /// would quietly make the documented "1000 snapshots by default" wrong on the
  /// primary path.
  @Test func defaultMaxCountMatchesTheRecordersOwnDefault() {
    let store: StoreOf<TimeTravelFeature<GatingCounter>> =
      TimeStore(initialState: GatingCounter.State()) { GatingCounter() }
    #expect(
      boundRecorder(store)?.maxCount
        == TimeTravelRecorder<GatingCounter.State>().maxCount
    )
    #expect(boundRecorder(store)?.maxCount == 1000)
  }
}
