import CustomDump

/// The result of comparing a snapshot's state against the one recorded right
/// before it.
public enum SnapshotDiff: Equatable {
  /// There is no prior snapshot to compare against (this is the first one).
  case initial
  /// The action produced no observable change in state.
  case unchanged
  /// A pretty-printed, line-oriented diff (as produced by `CustomDump.diff`),
  /// with `-`/`+`/` ` prefixes for removed/added/unchanged lines.
  case changed(String)
}

extension TimeTravelRecorder {
  /// Diffs the state at `index` against the state at `index - 1`.
  ///
  /// Returns `nil` if `index` is out of bounds. `CustomDump.diff` requires no
  /// protocol conformance on `State` (it works via reflection), so this is
  /// available for any recorder regardless of what it stores.
  public func diff(at index: Int) -> SnapshotDiff? {
    guard snapshots.indices.contains(index) else { return nil }
    guard index > 0 else { return .initial }
    if let text = CustomDump.diff(snapshots[index - 1].state, snapshots[index].state) {
      return .changed(text)
    } else {
      return .unchanged
    }
  }
}
