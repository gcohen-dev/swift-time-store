public struct Snapshot<State> {
  let index: Int
  // `package`: read cross-target by `TimeStoreUI` (label preview in the slider).
  package let label: String
  // `package`: read cross-target by `ComposableTimeStore` (state restore on scrub/resume).
  package let state: State

  init(index: Int, label: String, state: State) {
    self.index = index
    self.label = label
    self.state = state
  }
}
