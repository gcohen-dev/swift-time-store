import ComposableArchitecture
import ObjectiveC
import TimeStoreCore

/// Builds a store wrapped with time-travel recording + scrubbing, creating and
/// owning the `TimeTravelRecorder` internally so callers don't have to.
///
/// Pair it with the `.timeTravel(_:)` view modifier, which reads that recorder
/// back off the returned store — so the whole integration is:
///
/// ```swift
/// @State private var store = TimeStore(initialState: AppFeature.State()) {
///   AppFeature()
/// }
/// // …
/// ContentView(store: store.scope(state: \.self, action: \.app))
///   .timeTravel(store)
/// ```
///
/// The returned store's `Action` is ``TimeTravelAction`` (the restore actions
/// have to live in the domain — TCA state can only change via an action), which
/// is why the child view is still handed a `store.scope(state:action:)`.
@MainActor
public func TimeStore<Base: TimeTravelBaseReducer>(
  initialState: @autoclosure () -> Base.State,
  @ReducerBuilder<Base.State, Base.Action> reducer: () -> Base
) -> StoreOf<TimeTravelFeature<Base>> {
  let recorder = TimeTravelRecorder<Base.State>()
  let store = Store<Base.State, TimeTravelAction<Base>>(initialState: initialState()) {
    TimeTravelFeature(recorder: recorder, base: reducer)
  }
  store.timeTravelRecorderBox = recorder
  return store
}

private nonisolated(unsafe) var timeTravelRecorderKey: UInt8 = 0

extension Store {
  /// The ``TimeTravelRecorder`` bound to a store created by ``TimeStore``.
  ///
  /// Held as an associated object so the store's public generic surface stays
  /// unchanged and the recorder shares the store's lifetime. Read by
  /// `.timeTravel(_ store:)` to recover the recorder bound to a store; kept
  /// out of the public surface so it stays invisible to consumers of the
  /// package.
  package var timeTravelRecorderBox: AnyObject? {
    get { objc_getAssociatedObject(self, &timeTravelRecorderKey) as AnyObject? }
    set { objc_setAssociatedObject(self, &timeTravelRecorderKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
  }
}
