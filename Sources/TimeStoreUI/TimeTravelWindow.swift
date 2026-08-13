#if canImport(UIKit)
import SwiftUI
import UIKit
import TimeStoreCore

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

/// Transparent, full-screen controller that docks its SwiftUI content to the
/// right edge, vertically centered. Only the content's own frame is
/// interactive, so the rest of the screen passes through to the app.
final class PassthroughHostingController<Content: View>: UIViewController,
  PassthroughContentProviding, UIGestureRecognizerDelegate
{
  private let host: UIHostingController<Content>
  private var verticalConstraint: NSLayoutConstraint?
  var passthroughContentView: UIView { host.view }

  /// Called when a drag-to-reposition finishes, with the new vertical offset
  /// (so it can be persisted on the recorder and restored next launch).
  var onOffsetCommitted: ((CGFloat) -> Void)?

  /// How far up/down from center the overlay may be dragged.
  private let maxDragOffset: CGFloat = 320
  /// Offset captured when a pan begins, so `.changed` deltas are relative.
  private var panStartOffset: CGFloat = 0

  /// Moves the docked content up/down from center by `y` points.
  func setVerticalOffset(_ y: CGFloat) {
    verticalConstraint?.constant = y
  }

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
    // Track the SwiftUI content's intrinsic size so the hosting view resizes as
    // the content changes (capsule → wide inspector card, diff open/closed).
    // Without this the view keeps the capsule's size and clips the card.
    host.sizingOptions = [.intrinsicContentSize]
    host.view.backgroundColor = .clear
    host.view.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(host.view)
    // Flush to the screen's right edge (so the collapsed capsule "docks"),
    // vertically centered. `verticalConstraint.constant` is the drag offset.
    // Content sizes to itself, so only the capsule/card captures touches.
    let centerY = host.view.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
    self.verticalConstraint = centerY
    NSLayoutConstraint.activate([
      host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      centerY,
      host.view.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor),
    ])
    host.didMove(toParent: self)

    // Drag-to-reposition via UIKit (not SwiftUI): a pan begins only once the
    // finger actually moves, so a plain tap still falls through to the capsule
    // button (expand) and the buttons/slider inside the card. When the pan does
    // begin, `cancelsTouchesInView` cancels the button, so a drag never also
    // expands the capsule.
    let pan = UIPanGestureRecognizer(target: self, action: #selector(handleReposition))
    pan.delegate = self
    host.view.addGestureRecognizer(pan)
  }

  // SwiftUI's hosting view installs its own `UIKitResponderGestureRecognizer`,
  // which begins as soon as a touch lands on interactive content. UIKit
  // recognition is exclusive by default, so that recognizer would force this
  // pan to fail before `gestureRecognizerShouldBegin` was ever consulted — the
  // overlay simply could not be dragged. Opting in here is what makes both
  // recognizers live: returning `true` from either delegate is documented to
  // guarantee simultaneous recognition, and SwiftUI's delegate does not.
  //
  // The pan still yields correctly once it begins: `cancelsTouchesInView`
  // delivers `touchesCancelled` to the content, so a drag never also triggers
  // the capsule's expand button.
  func gestureRecognizer(
    _ gesture: UIGestureRecognizer,
    shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
  ) -> Bool {
    true
  }

  @objc private func handleReposition(_ pan: UIPanGestureRecognizer) {
    switch pan.state {
    case .began:
      panStartOffset = verticalConstraint?.constant ?? 0
    case .changed:
      let proposed = panStartOffset + pan.translation(in: view).y
      setVerticalOffset(min(maxDragOffset, max(-maxDragOffset, proposed)))
    case .ended, .cancelled:
      onOffsetCommitted?(verticalConstraint?.constant ?? 0)
    default:
      break
    }
  }

  // Begin the reposition pan only for vertical-dominant drags that don't start
  // inside a scroll view. Horizontal drags are left to the scrubber slider, and
  // vertical drags inside the diff panel scroll it rather than moving the overlay.
  func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
    guard let pan = gesture as? UIPanGestureRecognizer else { return true }
    let translation = pan.translation(in: pan.view)
    guard abs(translation.y) > abs(translation.x) else { return false }
    let hit = host.view.hitTest(pan.location(in: host.view), with: nil)
    return hit?.enclosingScrollView == nil
  }
}

private extension UIView {
  /// The nearest ancestor scroll view (including `self`), if any.
  var enclosingScrollView: UIScrollView? {
    sequence(first: self, next: \.superview)
      .compactMap { $0 as? UIScrollView }
      .first
  }
}

@MainActor
final class TimeTravelWindowInstaller<RootState> {
  private var window: PassthroughWindow?
  private var recorder: TimeTravelRecorder<RootState>?
  private var onResumeLive: (() -> Void)?
  private var applyOffset: ((CGFloat) -> Void)?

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
    )
    controller.loadViewIfNeeded()
    // Persist the repositioned offset so it survives collapse/expand and relaunch.
    controller.onOffsetCommitted = { [weak recorder] y in recorder?.dragOffsetY = y }
    self.applyOffset = { [weak controller] y in controller?.setVerticalOffset(y) }
    self.applyOffset?(recorder.dragOffsetY)  // restore any persisted position

    let window = PassthroughWindow(windowScene: scene)
    // Sit just below system alerts (rather than above) so alert dialogs and
    // text-selection callout menus are never covered by the slider.
    window.windowLevel = .alert - 1
    window.rootViewController = controller
    // Hidden by default; toggled on with the 't' shortcut below, mirroring
    // FLEX's default-hidden explorer window.
    window.isHidden = true
    // UI tests drive the real touch/accessibility pipeline and cannot rely on
    // the simulator's hardware-keyboard 't' shortcut to reveal the overlay, so
    // honour a launch argument that starts it visible instead.
    if ProcessInfo.processInfo.arguments.contains("-TimeStoreShowOverlay") {
      window.isHidden = false
    }
    self.window = window
    self.recorder = recorder
    self.onResumeLive = onResumeLive

    #if targetEnvironment(simulator)
    TimeTravelKeyboardShortcutManager.shared.register(key: "t") { [weak self] in
      self?.toggleVisibility()
    }
    #endif
    #endif
  }

  private func toggleVisibility() {
    let willHide = !(window?.isHidden ?? true)
    // Closing the tool while time-traveling would strand the app frozen (all
    // `.app` actions are dropped in read-only mode) with no visible "Live"
    // button to recover. So resume live when hiding.
    if willHide, recorder?.isTimeTraveling == true {
      onResumeLive?()
    }
    // Reset to the collapsed capsule on every toggle, so re-showing the overlay
    // always comes back as the compact docked capsule rather than a previously
    // expanded inspector/diff.
    recorder?.isExpanded = false
    recorder?.isDiffExpanded = false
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

#if !canImport(UIKit) && os(macOS)
  import SwiftUI
  import TimeStoreCore

  extension View {
    /// The time-travel overlay is implemented with UIKit (`UIWindow` passthrough
    /// hit-testing, `UIHostingController` intrinsic sizing, and a
    /// `UIPanGestureRecognizer`), so it is iOS-only for now. The recording and
    /// export layers in `TimeStoreCore` do work on macOS.
    @available(
      macOS, unavailable,
      message: "The time-travel overlay is iOS-only. Use TimeTravelRecorder and exportText() directly on macOS."
    )
    public func timeTravel<RootState>(
      recorder: TimeTravelRecorder<RootState>,
      onScrub: @escaping (Int) -> Void,
      onResumeLive: @escaping () -> Void
    ) -> some View {
      self
    }
  }
#endif
