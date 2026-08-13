#if canImport(UIKit)
import ComposableArchitecture
import SwiftUI
import TimeStoreCore
import TimeStoreUI

extension View {
  /// Installs the time-travel overlay for a store built by ``TimeTravelStore``.
  ///
  /// Reads the recorder bound to the store and wires scrubbing/resume to the
  /// store's `.timeTravel`/`.resumeLive` actions, so the caller supplies neither
  /// a recorder nor callbacks:
  ///
  /// ```swift
  /// ContentView(store: store.scope(state: \.self, action: \.app))
  ///   .timeTravel(store)
  /// ```
  public func timeTravel<Base: Reducer>(
    _ store: Store<Base.State, TimeTravelAction<Base>>
  ) -> some View {
    let recorder = store.timeTravelRecorderBox as? TimeTravelRecorder<Base.State>
    #if DEBUG
      if recorder == nil {
        reportIssue(
          """
          `.timeTravel(_:)` was given a store that wasn't created by \
          `TimeTravelStore(initialState:reducer:)`, so there is no recorder to \
          display. Build the store with `TimeTravelStore { … }`.
          """
        )
      }
    #endif
    return self.timeTravel(
      recorder: recorder ?? TimeTravelRecorder<Base.State>(),
      onScrub: { store.send(.timeTravel(to: $0)) },
      onResumeLive: { store.send(.resumeLive) }
    )
  }
}
#endif
