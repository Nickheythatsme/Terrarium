import Foundation

extension Person {
  public var nextStep: Point { route?.last ?? destination }

  // Store a stack so saving mid-trip preserves both the entrance and the return path.
  mutating func prepareRoute() {
    func lane(from p: Point) -> [Point] {
      if p.z < -2.4 {
        let gap = p.x > 5 ? 6.23 : 1.11
        return [Point(gap, p.z), Point(gap, 0)]
      }
      return [Point(p.x, 0)]
    }
    guard position.distance(destination) > 0.001 else {
      route = nil
      return
    }
    var stops = [Point]()
    for s in lane(from: position) + lane(from: destination).reversed() {
      if (stops.last ?? position).distance(s) > 0.001 { stops.append(s) }
    }
    if stops.last == destination { stops.removeLast() }
    route = Array(stops.reversed())
  }

  mutating func walk(_ dt: Double) -> Bool {
    while route?.last != nil && position.distance(nextStep) < 0.001 { route?.removeLast() }
    let target = nextStep
    let d = position.distance(target)
    guard d > 0.001 else { return false }
    let step = min(1, dt * (carrying ? 0.64 : 0.92) / d)
    position.x += (target.x - position.x) * step
    position.z += (target.z - position.z) * step
    return true
  }
}
