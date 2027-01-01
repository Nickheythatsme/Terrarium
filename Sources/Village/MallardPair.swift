import Foundation

public struct DuckPose: Equatable {
  public let point: Point
  public let yaw, speed, dabble, glance: Double
}

extension World {
  /// Follow the contour of the shallow shelf below the bakery. Drive both
  /// birds by distance along the same path, including around the two bends.
  public func mallard(_ index: Int) -> DuckPose {
    precondition(index == 0 || index == 1)
    func fade(_ x: Double) -> Double {
      let a = min(1, max(0, x))
      return a * a * (3 - 2 * a)
    }
    let shift = Double((landscapeSeed ?? 0) % 317) * 0.197
    let clock = time + shift
    let tau = 2 * Double.pi
    let radius = 0.52
    let arc = radius * .pi
    let loop = 6 + arc * 2
    let phase = clock * tau / 17
    // Integrated speed eases almost to rest between feeding strokes.
    let distance = 0.165 * (clock - 0.98 * sin(phase) * 17 / tau)
    let gap = Double(index) * (1.08 + 0.04 * sin(2.8 * distance))
    let s = (loop + distance - gap).truncatingRemainder(dividingBy: loop)
    var retreat = 0.0, bankSpeed = 0.0
    if let crossing, let launch = crossing.launch {
      let elapsed = time - launch
      let start = (elapsed - 3) / 8
      let finish = (crossing.duration - elapsed - 3) / 9
      retreat = fade(start) * fade(finish)
      func rate(_ f: Double) -> Double { max(0, 6 * f * (1 - f)) }
      bankSpeed = rate(start) / 8 - rate(finish) / 9
    }
    let angle: Double
    let x: Double
    if s < 3 {
      angle = 0
      x = 0.96 + s
    } else if s < 3 + arc {
      angle = (s - 3) / radius
      x = 3.96 + radius * sin(angle)
    } else if s < 6 + arc {
      angle = .pi
      x = 3.96 - (s - 3 - arc)
    } else {
      angle = .pi + (s - 6 - arc) / radius
      x = 0.96 + radius * sin(angle)
    }
    let breadth = radius - retreat * 0.22
    let z = 3.11 - 0.86 * retreat + breadth * cos(angle)
    let pace = 0.165 * (1 - 0.98 * cos(phase))
      * (1 - Double(index) * 0.112 * cos(2.8 * distance))
    let lateral = cos(angle) * pace
    let forward = -sin(angle) * breadth / radius * pace
    let drift = -(0.86 + 0.22 * cos(angle)) * bankSpeed
    // Lean into the turn toward shore. Preserve the heading when the
    // retreat and the paddling briefly cancel one another.
    let heading = atan2(cos(angle), -sin(angle) * breadth / radius)
    let yaw = heading - atan2(drift * sin(heading), hypot(lateral, forward) + 0.045)
    let feed = phase - Double(index) * 0.71 + 0.35
    let dabble = fade((cos(feed) - 0.82) / 0.14) * (1 - retreat) * (1 - weather.frost)
    let glance = 0.29 * sin(clock * 1.14 + 2.9 * Double(index)) + 0.19 * sin(clock * 2.3)
    let speed = hypot(lateral, forward + drift)
    return DuckPose(point: Point(x, z), yaw: yaw, speed: speed, dabble: dabble, glance: glance)
  }
}

public struct MallardEncounter: Codable, Equatable {
  public let day: Int
  public let rower: String
  public let guest: String?
  public var story: String {
    let company = guest.map { " with " + $0 } ?? ""
    return "Day \(day) · On a trip\(company), \(rower) lifted the oars and coasted past a pair of mallards below the bakery."
  }
}

extension World {
  /// Bring the blades above the water before the pair is within reach of
  /// either oar. The boat glides on its existing momentum during the pass.
  public var liftedOars: Double {
    guard let boat = boatPose, boat.rowing, boat.point.z > 3.39 else { return 0 }
    let gap = min(boat.point.distance(mallard(0).point), boat.point.distance(mallard(1).point))
    let f = min(1, max(0, (3.05 - gap) / 1.04))
    return f * f * (3 - 2 * f)
  }

  mutating func rememberMallards() {
    guard let trip = crossing, trip.launch != nil,
      trip.mallards == nil, let i = projects.firstIndex(where: { $0.isBoathouse }),
      liftedOars == 1 else { return }
    let note = MallardEncounter(day: day, rower: trip.rower, guest: trip.companion)
    crossing?.mallards = note
    guard projects[i].mallards == nil else { return }
    projects[i].mallards = note
    let names = [trip.rower, trip.companion].compactMap { $0 }
    for j in people.indices where names.contains(people[j].name) { people[j].remember(note.story) }
    record("Pond", "A pause for the mallards", note.story, names)
  }
}
