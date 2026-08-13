import ComposableArchitecture
import CoreGraphics

@MainActor
@Observable
public final class TimeTravelRecorder<State> {
  public private(set) var snapshots: [Snapshot<State>] = []
  public var isTimeTraveling = false
  public var selectedIndex = 0
  /// Whether the docked capsule is expanded into the full inspector. Lives here
  /// (rather than local view state) so the overlay's show/hide toggle can reset
  /// it back to the collapsed capsule.
  public var isExpanded = false
  /// Whether the inline state-diff panel is expanded. Lives here (rather than as
  /// local view state) so the overlay's show/hide toggle can collapse it.
  public var isDiffExpanded = false
  /// User-chosen vertical offset from the overlay's default docked position;
  /// persists across collapse/expand so a repositioned overlay stays put.
  public var dragOffsetY: CGFloat = 0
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
