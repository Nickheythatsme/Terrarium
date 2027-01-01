import Foundation

extension Person {
  public var stepLength: Double { carrying ? 0.195 : 0.23 }
  public var nextStep: Point { route?.last ?? destination }

  // Store a stack so saving mid-trip preserves both the entrance and the return path.
  mutating func prepareRoute() {
    func lane(from p: Point) -> [Point] {
      if abs(p.z - (World.benchPoint.z + 0.30)) < 0.001,
        abs(abs(p.x - World.benchPoint.x) - 0.33) < 0.001 {
        return [Point(p.x, -0.75), Point(6.23, -0.75), Point(6.23, 0)]
      }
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
    // Keep steps in phase across a pause, route change or save. Only foot
    // travel advances the cycle, never time spent rowing or waiting.
    let stride = 2 * stepLength
    gaitCycle = ((gaitCycle ?? 0) + step * d / stride).truncatingRemainder(dividingBy: 1)
    position.x += (target.x - position.x) * step
    position.z += (target.z - position.z) * step
    return true
  }
}

extension World {
  /// Reserve stopping places as people set out, so simultaneous arrivals
  /// can share a conversation without occupying the same patch of ground.
  func gatheringSpot(near centre: Point, for person: Person, preference: Double) -> Point {
    let spots: [Point]
    if person.activity == "fishing" {
      spots = [
        Point(-4.3, 4.85), Point(-3.7, 4.85), Point(-3.62, 4.22), Point(-3.62, 3.59),
        Point(-3.62, 2.96),
      ]
    } else {
      spots = [-1.1, -0.55, 0, 0.55, 1.1].map { Point(centre.x + $0, centre.z) }
    }
    let others = people.filter { $0.name != person.name }
    let ideal = Point(centre.x + preference, centre.z)
    let ranked = spots.sorted { $0.distance(ideal) < $1.distance(ideal) }
    return ranked.first { candidate in
      others.allSatisfy { $0.destination.distance(candidate) > 0.48 }
    } ?? ranked.max { a, b in
      (others.map { $0.destination.distance(a) }.min() ?? 0)
        < (others.map { $0.destination.distance(b) }.min() ?? 0)
    }!
  }
}
