#if canImport(UIKit)
import SwiftUI
import UIKit
import TimeStoreCore

/// The time-travel overlay content: a capsule docked to the right edge that
/// expands into a floating inspector card (scrubber + status + state diff).
struct TimeTravelSlider<State>: View {
  @Bindable var recorder: TimeTravelRecorder<State>
  let onScrub: (Int) -> Void
  let onResumeLive: () -> Void

  // Auto-fade: full-ish while interacting, faint after a few idle seconds.
  @SwiftUI.State private var isActive = true
  @SwiftUI.State private var idleTask: Task<Void, Never>?
  private let idleThreshold: Duration = .seconds(4)

  init(
    recorder: TimeTravelRecorder<State>,
    onScrub: @escaping (Int) -> Void,
    onResumeLive: @escaping () -> Void
  ) {
    self.recorder = recorder
    self.onScrub = onScrub
    self.onResumeLive = onResumeLive
  }

  var body: some View {
    // NB: no scale/move transition here — a geometry-transforming transition
    // makes the hosting controller's intrinsic-size measurement latch onto a
    // shrunken size, so the wide card overflows the screen after expanding.
    Group {
      if recorder.isExpanded {
        ExpandedInspector(recorder: recorder, onScrub: onScrub, onResumeLive: onResumeLive)
          .padding(.trailing, 8)
      } else {
        DockedCapsule(recorder: recorder)
      }
    }
    // Semi-transparent so the app shows through; 0.8 while interacting, fading
    // to 0.5 after `idleThreshold` of no interaction.
    .opacity(isActive ? 0.8 : 0.5)
    .animation(.easeInOut(duration: 0.4), value: isActive)
    // Any touch counts as activity (keeps the overlay bright). Repositioning
    // (drag up/down) is handled by a UIKit pan on the host controller — see
    // `PassthroughHostingController` — because a SwiftUI long-press-then-drag
    // was too finicky to trigger inside an intrinsic-sized hosting view.
    .simultaneousGesture(
      DragGesture(minimumDistance: 0).onChanged { _ in registerActivity() }
    )
    .onChange(of: recorder.selectedIndex) { registerActivity() }
    .onChange(of: recorder.isExpanded) { registerActivity() }
    .onChange(of: recorder.isDiffExpanded) { registerActivity() }
    .onChange(of: recorder.isTimeTraveling) { registerActivity() }
    .onAppear { registerActivity() }
  }

  /// Marks the overlay active (opacity 0.8) and restarts the idle countdown;
  /// after `idleThreshold` with no further activity it fades to 0.5.
  private func registerActivity() {
    isActive = true
    idleTask?.cancel()
    idleTask = Task { @MainActor in
      try? await Task.sleep(for: idleThreshold)
      guard !Task.isCancelled else { return }
      isActive = false
    }
  }
}

// MARK: - Collapsed: right-edge capsule

private struct DockedCapsule<State>: View {
  @Bindable var recorder: TimeTravelRecorder<State>

  var body: some View {
    Button {
      recorder.isExpanded = true
    } label: {
      VStack(spacing: 6) {
        Image(systemName: "clock.arrow.circlepath")
          .font(.system(size: 18, weight: .semibold))
        Text("\(recorder.selectedIndex + 1)")
          .font(.caption2.monospaced().weight(.semibold))
        Text("/\(recorder.snapshots.count)")
          .font(.system(size: 9).monospaced())
          .foregroundStyle(.secondary)
      }
      .foregroundStyle(recorder.isTimeTraveling ? Color.orange : Color.accentColor)
      .frame(width: 46)
      .padding(.vertical, 12)
      .background(.ultraThinMaterial)
      .clipShape(
        .rect(
          topLeadingRadius: 20, bottomLeadingRadius: 20,
          bottomTrailingRadius: 0, topTrailingRadius: 0
        )
      )
      .shadow(color: .black.opacity(0.18), radius: 10, x: -4, y: 4)
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("TimeStoreCapsule")
  }
}

// MARK: - Expanded: floating inspector card

private struct ExpandedInspector<State>: View {
  @Bindable var recorder: TimeTravelRecorder<State>
  let onScrub: (Int) -> Void
  let onResumeLive: () -> Void

  var body: some View {
    let count = recorder.snapshots.count
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Label(
          recorder.isTimeTraveling ? "Time traveling" : "Live",
          systemImage: recorder.isTimeTraveling ? "pause.circle.fill" : "circle.fill"
        )
        .font(.caption.weight(.semibold))
        .foregroundStyle(recorder.isTimeTraveling ? .orange : .green)

        Spacer()

        Button("Live") { onResumeLive() }
          .font(.caption.weight(.semibold))
          .buttonStyle(.borderedProminent)
          .controlSize(.mini)
          .tint(.orange)
          .disabled(!recorder.isTimeTraveling)

        Button {
          shareSession()
        } label: {
          Image(systemName: "square.and.arrow.up")
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .disabled(recorder.snapshots.isEmpty)

        Button {
          recorder.isExpanded = false
        } label: {
          Image(systemName: "chevron.forward.circle.fill")
            .font(.title3)
            .foregroundStyle(.secondary)
            .symbolRenderingMode(.hierarchical)
        }
        .buttonStyle(.plain)
      }

      if count > 1 {
        VStack(spacing: 6) {
          // Step one action at a time.
          HStack(spacing: 12) {
            Button {
              onScrub(recorder.selectedIndex - 1)
            } label: {
              Image(systemName: "minus.circle.fill").font(.title3)
            }
            .buttonStyle(.plain)
            .disabled(recorder.selectedIndex <= 0)

            Text("Step \(recorder.selectedIndex + 1) of \(count)")
              .font(.caption2.monospaced())
              .foregroundStyle(.secondary)
              .frame(maxWidth: .infinity)

            Button {
              onScrub(recorder.selectedIndex + 1)
            } label: {
              Image(systemName: "plus.circle.fill").font(.title3)
            }
            .buttonStyle(.plain)
            .disabled(recorder.selectedIndex >= count - 1)
          }
          .tint(recorder.isTimeTraveling ? .orange : .accentColor)

          Slider(
            value: Binding(
              get: { Double(recorder.selectedIndex) },
              set: { onScrub(Int($0.rounded())) }
            ),
            in: 0...Double(count - 1),
            step: 1
          )
          .tint(recorder.isTimeTraveling ? .orange : .accentColor)
          .accessibilityIdentifier("TimeStoreScrubber")

          Button {
            recorder.isDiffExpanded.toggle()
          } label: {
            Label(
              recorder.isDiffExpanded ? "Hide diff" : "Show diff",
              systemImage: recorder.isDiffExpanded ? "chevron.up" : "chevron.down"
            )
            .font(.caption2.monospaced())
            .frame(maxWidth: .infinity, alignment: .trailing)
          }
          .buttonStyle(.plain)
          .foregroundStyle(.secondary)
        }
      } else {
        Text("\(count) snapshot\(count == 1 ? "" : "s") recorded")
          .font(.caption2.monospaced())
          .foregroundStyle(.secondary)
      }

      if let label = recorder.snapshots[safe: recorder.selectedIndex]?.label {
        Text(label)
          .font(.caption.monospaced())
          .lineLimit(1)
          .truncationMode(.middle)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.horizontal, 10)
          .padding(.vertical, 6)
          .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
      }

      if recorder.isDiffExpanded, let diff = recorder.diff(at: recorder.selectedIndex) {
        DiffPanel(diff: diff)
          .transition(.opacity.combined(with: .move(edge: .bottom)))
      }
    }
    .animation(.spring(duration: 0.3), value: recorder.isDiffExpanded)
    .padding(14)
    .frame(width: 320)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: 26, style: .continuous)
        .strokeBorder(.white.opacity(0.12))
    )
    .shadow(color: .black.opacity(0.22), radius: 22, x: 0, y: 10)
  }

  /// Writes the session report to a temp `.txt` and presents a share sheet.
  ///
  /// The share sheet is presented from the app's own key window — NOT from
  /// this overlay's `PassthroughWindow`. The passthrough window swallows every
  /// touch that misses the small inspector card and can never become key, so a
  /// sheet presented there would be dead on arrival. The app's main window has
  /// a normal responder chain, so the share sheet is fully interactive there.
  private func shareSession() {
    let text = recorder.exportText()
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("TimeTravel.txt")
    guard (try? text.write(to: url, atomically: true, encoding: .utf8)) != nil,
      let presenter = Self.keyWindowTopViewController()
    else { return }

    let activity = UIActivityViewController(
      activityItems: [url], applicationActivities: nil
    )
    // iPad presents `UIActivityViewController` in a popover, which requires an
    // anchor or it crashes. Anchor to the presenter's view center; iPhone
    // ignores this and slides up the standard sheet.
    if let popover = activity.popoverPresentationController {
      popover.sourceView = presenter.view
      popover.sourceRect = CGRect(
        x: presenter.view.bounds.midX, y: presenter.view.bounds.midY,
        width: 0, height: 0
      )
      popover.permittedArrowDirections = []
    }
    presenter.present(activity, animated: true)
  }

  /// The frontmost view controller of the app's key window. The overlay's
  /// `PassthroughWindow` returns `false` from `canBecomeKey`, so the key window
  /// is always the app's main window — never the overlay.
  private static func keyWindowTopViewController() -> UIViewController? {
    let keyWindow = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first(where: \.isKeyWindow)
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }
}

/// Shows the result of `TimeTravelRecorder.diff(at:)` for the currently
/// selected snapshot: a scrollable, line-colored diff, or an explanatory
/// placeholder when there's nothing to compare.
private struct DiffPanel: View {
  let diff: SnapshotDiff

  var body: some View {
    switch diff {
    case .initial:
      placeholder("Initial state — nothing to compare")
    case .unchanged:
      placeholder("No state changes")
    case let .changed(text):
      let lines = Self.focused(text)
      ScrollView([.vertical, .horizontal]) {
        VStack(alignment: .leading, spacing: 2) {
          ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
            Text(line.isEmpty ? " " : line)
              .foregroundStyle(color(forLine: line))
              .fixedSize(horizontal: true, vertical: false)
          }
        }
        .padding(12)
      }
      .frame(height: min(240, CGFloat(lines.count) * 16 + 24))
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 12))
      .font(.caption2.monospaced())
    }
  }

  private func placeholder(_ text: String) -> some View {
    Text(text)
      .font(.caption2)
      .foregroundStyle(.secondary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.vertical, 4)
  }

  /// Collapses the (usually huge) unchanged context of a whole-state diff down
  /// to the changed lines plus a couple of context lines around each change,
  /// replacing large gaps with an ellipsis — so the panel shows *what changed*.
  private static func focused(_ text: String, context: Int = 2) -> [String] {
    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    var keep = Set<Int>()
    for (i, line) in lines.enumerated() where line.hasPrefix("-") || line.hasPrefix("+") {
      for j in max(0, i - context)...min(lines.count - 1, i + context) { keep.insert(j) }
    }
    guard !keep.isEmpty else { return lines }
    var result: [String] = []
    var previous = -1
    for i in lines.indices where keep.contains(i) {
      if previous != -1 && i > previous + 1 { result.append("  ⋯") }
      result.append(lines[i])
      previous = i
    }
    return result
  }

  private func color(forLine line: String) -> Color {
    if line.hasPrefix("-") {
      return Color(red: 1.0, green: 0.55, blue: 0.55)
    } else if line.hasPrefix("+") {
      return Color(red: 0.5, green: 0.9, blue: 0.6)
    } else {
      return Color(white: 0.72)
    }
  }
}

extension Array {
  subscript(safe index: Int) -> Element? {
    indices.contains(index) ? self[index] : nil
  }
}
#endif
