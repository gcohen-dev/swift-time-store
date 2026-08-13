#if canImport(UIKit)
import ComposableArchitecture
import SwiftUI
import TimeStoreCore
import TimeStoreUI

extension View {
  /// Installs the time-travel overlay for a store built by ``TimeStore``.
  ///
  /// Reads the recorder bound to the store and wires scrubbing/resume to the
  /// store's `.timeTravel`/`.resumeLive` actions, so the caller supplies neither
  /// a recorder nor callbacks:
  ///
  /// ```swift
  /// ContentView(store: store.scope(state: \.self, action: \.app))
  ///   .timeTravel(store)
  /// ```
  public func timeTravel<Base: TimeTravelBaseReducer>(
    _ store: Store<Base.State, TimeTravelAction<Base>>
  ) -> some View {
    #if DEBUG
      let recorder = store.timeTravelRecorderBox as? TimeTravelRecorder<Base.State>
      if recorder == nil {
        reportIssue(
          """
          `.timeTravel(_:)` was given a store that wasn't created by \
          `TimeStore(initialState:maxCount:reducer:)`, so there is no recorder to \
          display. Build the store with `TimeStore { … }`.
          """
        )
      }
      return self.timeTravel(
        recorder: recorder ?? TimeTravelRecorder<Base.State>(),
        onScrub: { store.send(.timeTravel(to: $0)) },
        onResumeLive: { store.send(.resumeLive) }
      )
    #else
      // Release: the overlay never ships, so this is a pass-through. The
      // return type stays `some View` (never `AnyView`) so it is identical to
      // the DEBUG signature that consumers compile against.
      return self
    #endif
  }
}
#endif

#if !canImport(UIKit) && os(macOS)
  import ComposableArchitecture
  import SwiftUI

  extension View {
    /// See the note on the recorder-based overload: the overlay is UIKit-based
    /// and iOS-only. `TimeStore` itself works on macOS — it records and restores;
    /// only the on-screen inspector is unavailable.
    @available(
      macOS, unavailable,
      message: "The time-travel overlay is iOS-only. Use TimeTravelRecorder and exportText() directly on macOS."
    )
    public func timeTravel<Base: TimeTravelBaseReducer>(
      _ store: Store<Base.State, TimeTravelAction<Base>>
    ) -> some View {
      self
    }
  }
#endif
