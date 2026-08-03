#if canImport(UIKit)
import SwiftUI
import UIKit
import TimeTravelCore

final class PassthroughWindow: UIWindow {
  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    guard let hit = super.hitTest(point, with: event) else { return nil }
    // Only capture touches that land on actual content, not the transparent host.
    return hit == rootViewController?.view ? nil : hit
  }
}

@MainActor
final class TimeTravelWindowInstaller<RootState> {
  private var window: PassthroughWindow?

  func install(
    recorder: TimeTravelRecorder<RootState>,
    onScrub: @escaping (Int) -> Void,
    onResumeLive: @escaping () -> Void
  ) {
    guard window == nil,
          let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
    else { return }

    let root = UIHostingController(
      rootView: VStack {
        Spacer()
        TimeTravelSlider(recorder: recorder, onScrub: onScrub, onResumeLive: onResumeLive)
          .padding(.bottom, 24)
      }
    )
    root.view.backgroundColor = .clear

    let window = PassthroughWindow(windowScene: scene)
    window.windowLevel = .alert + 1
    window.rootViewController = root
    window.isHidden = false
    self.window = window
  }
}

private struct TimeTravelInstallModifier<RootState>: ViewModifier {
  let recorder: TimeTravelRecorder<RootState>
  let onScrub: (Int) -> Void
  let onResumeLive: () -> Void
  @State private var installer = TimeTravelWindowInstaller<RootState>()

  func body(content: Content) -> some View {
    content.onAppear {
      installer.install(recorder: recorder, onScrub: onScrub, onResumeLive: onResumeLive)
    }
  }
}

extension View {
  public func timeTravel<RootState>(
    recorder: TimeTravelRecorder<RootState>,
    onScrub: @escaping (Int) -> Void,
    onResumeLive: @escaping () -> Void
  ) -> some View {
    modifier(TimeTravelInstallModifier(
      recorder: recorder, onScrub: onScrub, onResumeLive: onResumeLive
    ))
  }
}
#endif
