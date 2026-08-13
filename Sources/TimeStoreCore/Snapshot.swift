public struct Snapshot<State> {
  /// The absolute step number assigned at recording time. Stable across the
  /// ring buffer trimming older entries, unlike this snapshot's position in
  /// `TimeTravelRecorder.snapshots` (which shifts once `maxCount` is exceeded).
  public let index: Int
  /// Consumers reading the recorded history off `recorder.snapshots` need the
  /// action label to display or log a timeline, without restoring anything.
  public let label: String
  /// A public `.timeTravel(recorder:onScrub:onResumeLive:)` consumer restores
  /// state itself from `onScrub`'s index into `recorder.snapshots`, so this
  /// must be readable outside the package — there is no other way to
  /// implement that callback.
  public let state: State

  // Only `TimeTravelRecorder.record(label:state:)` may mint a `Snapshot`, so
  // the `index` invariant (monotonic, assigned once, never reused) can't be
  // violated from outside the package.
  init(index: Int, label: String, state: State) {
    self.index = index
    self.label = label
    self.state = state
  }
}
