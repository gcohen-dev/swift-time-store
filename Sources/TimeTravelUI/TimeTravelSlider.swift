#if canImport(UIKit)
import SwiftUI
import TimeTravelCore

public struct TimeTravelSlider<State>: View {
  @Bindable var recorder: TimeTravelRecorder<State>
  let onScrub: (Int) -> Void
  let onResumeLive: () -> Void
  // Qualified as `SwiftUI.State` because the generic parameter `State` above
  // shadows SwiftUI's `State` property wrapper in this scope.
  @SwiftUI.State private var isDiffExpanded = false

  public init(
    recorder: TimeTravelRecorder<State>,
    onScrub: @escaping (Int) -> Void,
    onResumeLive: @escaping () -> Void
  ) {
    self.recorder = recorder
    self.onScrub = onScrub
    self.onResumeLive = onResumeLive
  }

  public var body: some View {
    let count = recorder.snapshots.count
    VStack(spacing: 4) {
      if isDiffExpanded, let diff = recorder.diff(at: recorder.selectedIndex) {
        DiffPanel(diff: diff)
      }
      HStack {
        Text(recorder.isTimeTraveling ? "⏸ Time traveling" : "● Live")
          .font(.caption.monospaced())
          .foregroundStyle(recorder.isTimeTraveling ? .orange : .green)
        Spacer()
        if let label = recorder.snapshots[safe: recorder.selectedIndex]?.label {
          Button {
            isDiffExpanded.toggle()
          } label: {
            HStack(spacing: 2) {
              Text(label.prefix(40))
                .font(.caption2.monospaced())
                .lineLimit(1)
                .foregroundStyle(.secondary)
              Image(systemName: isDiffExpanded ? "chevron.down" : "chevron.right")
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
          }
          .buttonStyle(.plain)
        }
        Spacer()
        Button("Live") { onResumeLive() }
          .disabled(!recorder.isTimeTraveling)
          .font(.caption)
      }
      if count > 1 {
        Slider(
          value: Binding(
            get: { Double(recorder.selectedIndex) },
            set: { onScrub(Int($0.rounded())) }
          ),
          in: 0...Double(count - 1),
          step: 1
        )
      }
      Text("\(recorder.selectedIndex + 1) / \(count)")
        .font(.caption2.monospaced())
        .foregroundStyle(.secondary)
    }
    .padding(8)
    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    .padding(.horizontal)
  }
}

/// Shows the result of `TimeTravelRecorder.diff(at:)` for the currently
/// selected snapshot: a scrollable, line-colored diff, or an explanatory
/// placeholder when there's nothing to compare.
private struct DiffPanel: View {
  let diff: SnapshotDiff

  var body: some View {
    Group {
      switch diff {
      case .initial:
        Text("(initial state, nothing to diff)")
          .foregroundStyle(.secondary)
      case .unchanged:
        Text("(no changes)")
          .foregroundStyle(.secondary)
      case let .changed(text):
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        ScrollView {
          VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
              Text(line)
                .foregroundStyle(color(forLine: line))
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        // A `ScrollView` has no intrinsic height, and this panel lives inside the
        // bottom-pinned, content-sized overlay host — a bare `maxHeight` collapses
        // it to zero (a blank panel). Give it a definite height that fits the
        // content, capped so long diffs still scroll.
        .frame(height: min(200, CGFloat(lines.count) * 15 + 8))
      }
    }
    .font(.caption2.monospaced())
    .padding(8)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(.black.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
  }

  private func color(forLine line: Substring) -> Color {
    if line.hasPrefix("-") {
      return .red
    } else if line.hasPrefix("+") {
      return .green
    } else {
      return .secondary
    }
  }
}

extension Array {
  subscript(safe index: Int) -> Element? {
    indices.contains(index) ? self[index] : nil
  }
}
#endif
