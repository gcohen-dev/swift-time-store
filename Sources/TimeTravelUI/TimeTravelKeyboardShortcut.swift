#if canImport(UIKit) && DEBUG && targetEnvironment(simulator)
import UIKit
import ObjectiveC

/// Mirrors FLEX's `FLEXKeyboardShortcutManager`: swizzles the private
/// `-[UIApplication handleKeyUIEvent:]` method, which sits upstream of the
/// normal UIResponder/UIKeyCommand chain, so a single-key shortcut fires
/// regardless of which window is key.
///
/// This only works in the Simulator, where the host Mac's physical keyboard
/// is translated into private `UIEvent` properties (`_isKeyDown`,
/// `_unmodifiedInput`, ...) that real on-device Bluetooth/hardware keyboards
/// don't populate the same way -- which is also why FLEX itself restricts
/// this file to `TARGET_OS_SIMULATOR`. This relies entirely on private API
/// and runtime swizzling, so it is gated to `DEBUG` + Simulator and must
/// never run in a shipping build.
@MainActor
final class TimeTravelKeyboardShortcutManager {
  static let shared = TimeTravelKeyboardShortcutManager()

  private var actionsForKeys: [String: () -> Void] = [:]
  private var isSwizzled = false

  private init() {}

  func register(key: String, action: @escaping () -> Void) {
    actionsForKeys[key.lowercased()] = action
    swizzleHandleKeyUIEventIfNeeded()
  }

  private func swizzleHandleKeyUIEventIfNeeded() {
    guard !isSwizzled else { return }
    isSwizzled = true

    let selector = NSSelectorFromString("handleKeyUIEvent:")
    guard let method = class_getInstanceMethod(UIApplication.self, selector) else { return }

    typealias HandleKeyUIEventFn = @convention(c) (UIApplication, Selector, UIEvent) -> Void
    let originalImplementation = method_getImplementation(method)
    let originalFn = unsafeBitCast(originalImplementation, to: HandleKeyUIEventFn.self)

    let swizzledBlock: @convention(block) (UIApplication, UIEvent) -> Void = { [weak self] application, event in
      self?.handleKeyboardEvent(event)
      originalFn(application, selector, event)
    }
    let swizzledImplementation = imp_implementationWithBlock(swizzledBlock)
    method_setImplementation(method, swizzledImplementation)
  }

  private func handleKeyboardEvent(_ event: UIEvent) {
    guard ((event.value(forKey: "_isKeyDown") as? NSNumber)?.boolValue) == true else { return }
    guard let unmodifiedInput = event.value(forKey: "_unmodifiedInput") as? String else { return }

    // Don't hijack typing: skip while any window has an active first responder,
    // matching FLEX's behavior of ignoring shortcuts during text input.
    let hasFirstResponder = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .contains { $0.value(forKey: "firstResponder") != nil }
    guard !hasFirstResponder else { return }

    actionsForKeys[unmodifiedInput.lowercased()]?()
  }
}
#endif
