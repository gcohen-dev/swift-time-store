#if canImport(UIKit)
import SwiftUI
import UIKit
import TimeTravelCore

/// A controller whose hosted content occupies only part of the screen, so the
/// window can pass through touches that miss it.
@MainActor
protocol PassthroughContentProviding: AnyObject {
  var passthroughContentView: UIView { get }
}

/// A window that lets touches fall through to the app below, EXCEPT where they
/// land inside its hosted content (the time-travel bar).
///
/// This intentionally does not compare the hit view against
/// `rootViewController?.view`: with a full-screen SwiftUI host, a touch on an
/// actual control can resolve to the host view itself, which that comparison
/// would wrongly treat as empty background and swallow. Instead we capture a
/// touch only when it lands inside the content subtree, which does not depend
/// on whether SwiftUI renders the control as a distinct subview.
final class PassthroughWindow: UIWindow {
  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    guard let hit = super.hitTest(point, with: event) else { return nil }
    guard let content = (rootViewController as? PassthroughContentProviding)?
      .passthroughContentView
    else { return nil }
    return hit.isDescendant(of: content) ? hit : nil
  }

  // The slider has no text input, so it should never take keyboard/status-bar/
  // first-responder control away from the app's main window.
  override var canBecomeKey: Bool { false }
}

/// Transparent, full-screen controller that pins its SwiftUI content to the
/// bottom safe area. Only the content's own frame is interactive.
final class PassthroughHostingController<Content: View>: UIViewController,
  PassthroughContentProviding
{
  private let host: UIHostingController<Content>
  var passthroughContentView: UIView { host.view }

  init(rootView: Content) {
    self.host = UIHostingController(rootView: rootView)
    super.init(nibName: nil, bundle: nil)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

  override func loadView() {
    let view = UIView()
    view.backgroundColor = .clear
    self.view = view
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    addChild(host)
    host.view.backgroundColor = .clear
    host.view.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(host.view)
    NSLayoutConstraint.activate([
      host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      host.view.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
    ])
    host.didMove(toParent: self)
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
    // The overlay is a debug-only tool; make installation a no-op in release
    // builds so it can never ship regardless of which app target consumes it.
    #if DEBUG
    guard let scene = Self.activeScene() else {
      // At the time `onAppear` fires for the root view, the scene has often not yet
      // finished transitioning to `.foregroundActive` (it may still be `.foregroundInactive`
      // or briefly have no connected scenes at all). Retry shortly instead of silently
      // dropping the overlay.
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
        self?.install(recorder: recorder, onScrub: onScrub, onResumeLive: onResumeLive)
      }
      return
    }

    if let window {
      // Reattach to a new scene if the window's own scene went away, e.g. after
      // an iPad multi-window scene change. Leaves `isHidden` untouched so the
      // toggle state chosen via the 't' shortcut survives the reattach.
      if window.windowScene == nil {
        window.windowScene = scene
      }
      return
    }

    let controller = PassthroughHostingController(
      rootView: TimeTravelSlider(
        recorder: recorder, onScrub: onScrub, onResumeLive: onResumeLive
      )
      .padding(.bottom, 8)
    )

    let window = PassthroughWindow(windowScene: scene)
    // Sit just below system alerts (rather than above) so alert dialogs and
    // text-selection callout menus are never covered by the slider.
    window.windowLevel = .alert - 1
    window.rootViewController = controller
    // Hidden by default; toggled on with the 't' shortcut below, mirroring
    // FLEX's default-hidden explorer window.
    window.isHidden = true
    self.window = window

    #if targetEnvironment(simulator)
    TimeTravelKeyboardShortcutManager.shared.register(key: "t") { [weak self] in
      self?.toggleVisibility()
    }
    #endif
    #endif
  }

  private func toggleVisibility() {
    window?.isHidden.toggle()
  }

  #if DEBUG
  private static func activeScene() -> UIWindowScene? {
    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState != .background }
  }
  #endif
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
