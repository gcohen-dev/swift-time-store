public struct Snapshot<State> {
  public let index: Int
  public let label: String
  public let state: State

  public init(index: Int, label: String, state: State) {
    self.index = index
    self.label = label
    self.state = state
  }
}
