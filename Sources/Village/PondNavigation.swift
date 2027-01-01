import Foundation

/// Scene displacement to the right and up, measured in unzoomed viewport heights.
public struct PondNavigation {
  public private(set) var x = 0.0
  public private(set) var y = 0.0
  public private(set) var zoom = 1.0

  public init() {}

  /// Drag distances are fractions of the current viewport height.
  public mutating func pan(dx: Double, dy: Double) {
    guard dx.isFinite, dy.isFinite else { return }
    x += dx / zoom
    y += dy / zoom
    constrain()
  }

  /// Logarithmic increments make opposite gestures cancel at any scale.
  public mutating func magnify(by delta: Double) {
    guard delta.isFinite else { return }
    zoom = min(5, max(1, zoom * exp(delta)))
    constrain()
  }

  public mutating func reset() {
    self = PondNavigation()
  }

  private mutating func constrain() {
    // Expand the travel by the cropped margins of the original 16:9 composition.
    let margin = 0.5 * (1 - 1 / zoom)
    let horizontal = 0.12 + margin * 16 / 9
    let vertical = 0.07 + margin
    x = min(horizontal, max(-horizontal, x))
    y = min(vertical, max(-vertical, y))
  }
}
