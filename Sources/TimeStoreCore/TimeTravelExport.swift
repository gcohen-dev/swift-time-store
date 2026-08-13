import CustomDump
import Foundation

extension TimeTravelRecorder {
  /// A plain-text report of the whole session for sharing/exporting: every
  /// recorded action with its resulting state — a full state dump for the first
  /// step, then line-oriented diffs for each subsequent action.
  public func exportText() -> String {
    let rule = String(repeating: "=", count: 48)
    let thin = String(repeating: "-", count: 48)

    var out = "TIME TRAVEL SESSION\n"
    out += "\(rule)\n"
    out += "Steps recorded: \(snapshots.count)\n"
    out += "Currently viewing: step \(min(selectedIndex + 1, max(snapshots.count, 1))) of \(snapshots.count)\n"
    out += "\(rule)\n"

    guard !snapshots.isEmpty else {
      out += "\n(no actions recorded yet)\n"
      return out
    }

    for index in snapshots.indices {
      let snapshot = snapshots[index]
      out += "\nSTEP \(index + 1)/\(snapshots.count)  ·  action: \(snapshot.label)\n"
      out += "\(thin)\n"
      switch diff(at: index) {
      case .changed(let text):
        out += text
      case .unchanged:
        out += "(no state changes)"
      case .initial, .none:
        var dump = ""
        customDump(snapshot.state, to: &dump)
        out += "state:\n" + dump
      }
      out += "\n"
    }
    return out
  }
}
