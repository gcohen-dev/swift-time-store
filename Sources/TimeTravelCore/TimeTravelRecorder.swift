import ComposableArchitecture

@MainActor
@Observable
public final class TimeTravelRecorder<State> {
  public private(set) var snapshots: [Snapshot<State>] = []
  public var isTimeTraveling = false
  public var selectedIndex = 0
  public let maxCount: Int
  private var nextIndex = 0

  public init(maxCount: Int = 1000) {
    self.maxCount = maxCount
  }

  public func record(label: String, state: State) {
    snapshots.append(Snapshot(index: nextIndex, label: label, state: state))
    nextIndex += 1
    if snapshots.count > maxCount {
      snapshots.removeFirst(snapshots.count - maxCount)
    }
    if !isTimeTraveling {
      selectedIndex = snapshots.count - 1
    }
  }
}
