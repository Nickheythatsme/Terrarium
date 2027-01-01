import AppKit
import QuartzCore
import SceneKit

/// Capture the outgoing shot once. The incoming scene keeps animating at full speed.
final class PondDissolve {
  private final class Still: NSImageView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
  }

  private weak var outgoing: Still?

  func begin(in view: SCNView) {
    cancel()
    guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
          !view.bounds.isEmpty, view.window?.occlusionState.contains(.visible) == true
    else { return }

    let still = Still(frame: view.bounds)
    still.image = view.snapshot()
    still.imageScaling = .scaleAxesIndependently
    still.autoresizingMask = [.width, .height]
    still.wantsLayer = true
    still.setAccessibilityElement(false)
    // Leave subtitles and the village books above the scene throughout the fade.
    view.addSubview(still, positioned: .below, relativeTo: nil)
    outgoing = still

    NSAnimationContext.runAnimationGroup { context in
      context.duration = 1.6
      context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      still.animator().alphaValue = 0
    } completionHandler: { [weak still] in
      // An interrupted transition must never remove a newer shot.
      still?.removeFromSuperview()
    }
  }

  func cancel() {
    outgoing?.removeFromSuperview()
    outgoing = nil
  }
}
