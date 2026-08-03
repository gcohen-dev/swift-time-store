#if canImport(UIKit)
import SwiftUI
import TimeTravelCore

public struct TimeTravelSlider<State>: View {
  @Bindable var recorder: TimeTravelRecorder<State>
  let onScrub: (Int) -> Void
  let onResumeLive: () -> Void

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
      HStack {
        Text(recorder.isTimeTraveling ? "⏸ Time traveling" : "● Live")
          .font(.caption.monospaced())
          .foregroundStyle(recorder.isTimeTraveling ? .orange : .green)
        Spacer()
        if let label = recorder.snapshots[safe: recorder.selectedIndex]?.label {
          Text(label.prefix(40))
            .font(.caption2.monospaced())
            .lineLimit(1)
            .foregroundStyle(.secondary)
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

extension Array {
  subscript(safe index: Int) -> Element? {
    indices.contains(index) ? self[index] : nil
  }
}
#endif
