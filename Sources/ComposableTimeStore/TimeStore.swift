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
/// // The explicit type is required: `Base` can't be inferred from the
/// // `@ReducerBuilder` closure alone.
/// @State private var store: StoreOf<TimeTravelFeature<AppFeature>> =
///   TimeStore(initialState: AppFeature.State()) { AppFeature() }
/// // …
/// ContentView(store: store.scope(state: \.self, action: \.app))
///   .timeTravel(store)
/// ```
///
/// The returned store's `Action` is ``TimeTravelAction`` (the restore actions
/// have to live in the domain — TCA state can only change via an action), which
/// is why the child view is still handed a `store.scope(state:action:)`.
///
/// - Parameters:
///   - initialState: Your feature's initial state.
///   - maxCount: How many snapshots the internally-owned `TimeTravelRecorder`
///     retains before dropping the oldest. Defaults to `1000`, matching
///     `TimeTravelRecorder.init(maxCount:)`. Each snapshot is a full value copy
///     of your root state, so lower this if your state is large enough that a
///     thousand copies is more memory than you want a debug build holding.
///   - reducer: Your feature's reducer.
///
/// If you need to reach the recorder itself — to call `exportText()` or
/// `diff(at:)` from your own code — build the pieces yourself instead of using
/// this factory: ``TimeTravelFeature``'s `init(recorder:base:)` takes a recorder
/// you own, which you can hand to a plain `Store`. See <doc:HowItWorks> for that
/// construction.
@MainActor
public func TimeStore<Base: TimeTravelBaseReducer>(
  initialState: @autoclosure () -> Base.State,
  maxCount: Int = 1000,
  @ReducerBuilder<Base.State, Base.Action> reducer: () -> Base
) -> StoreOf<TimeTravelFeature<Base>> {
  let recorder = TimeTravelRecorder<Base.State>(maxCount: maxCount)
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
