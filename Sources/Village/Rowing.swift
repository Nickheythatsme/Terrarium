import Foundation

public struct Passage: Codable, Equatable {
  public let rower: String
  public let day: Int
  public let turningPoint: String
  public let weather: String
  public var runnerSeen: LeafRun?
  public var skim: LeafRun?
  public var guest: String?
  public var invitation: String?
  // Older journals stored only a sentence. Preserve it across save upgrades.
  private(set) var liliesLegacy: String?
  public var blooms: [String]?
  public var mallards: MallardEncounter?
  public var lilyColours: [String] {
    if let blooms { return blooms }
    guard let liliesLegacy else { return [] }
    return ["ivory", "rose"].filter { liliesLegacy.contains($0) }
  }
  public var lilies: String? {
    guard let blooms, !blooms.isEmpty else { return liliesLegacy }
    return "The \(blooms.joined(separator: " and ")) water lilies were open by the skiff."
  }
  enum CodingKeys: String, CodingKey {
    case rower, day, turningPoint, weather, runnerSeen, skim, guest, invitation, blooms, mallards
    case liliesLegacy = "lilies"
  }
  public var story: String {
    let sighting = (mallards == nil ? "" : " \(rower) lifted the oars to coast past two mallards below the bakery.")
      + (lilies.map { " " + $0 } ?? "")
      + (runnerSeen.map { " The new \($0.shoot.colour) clump was flowering where \($0.rower) cleared the leaves." } ?? "")
    if let guest {
      return
        "Day \(day) · \(rower) took \(guest) to \(turningPoint) and back. \(weather) at departure. "
        + (invitation ?? "") + sighting
    }
    return "Day \(day) · \(rower) rowed to \(turningPoint) and back. \(weather) at departure."
      + sighting + (skim.map { " " + $0.story } ?? "")
  }
}

public struct Crossing: Codable {
  public let rower: String
  public let jetty: Point
  public var launch: Double?
  public var conditions: String?
  public let farBank: Bool
  public var leafCount: Int?
  public var skimming: Bool?
  public var invited: String?
  public var accepted: Bool?
  public var askedAt: Double?
  public var reason: String?
  public var returningFavour: Bool?
  public var mallards: MallardEncounter?
  public var companion: String? { accepted == true ? invited : nil }
  public var guestJetty: Point { Point(jetty.x, jetty.z - 0.85) }
  public func passenger(at time: Double) -> Point {
    let boat = pose(at: time)
    return Point(
      boat.seat.x - 0.85 * sin(boat.yaw) * boat.boarding,
      boat.seat.z - 0.85 * (1 - boat.boarding + cos(boat.yaw) * boat.boarding))
  }
  public var description: String {
    if skimming == true { return rower + (launch == nil ? " is going to fetch the net" : " is clearing leaves from the lily beds") }
    if let guest = companion {
      return rower + " and " + guest
        + (launch == nil ? " are meeting at the skiff" : " are on their way to " + stop)
    }
    if let invited { return rower + " invited " + invited + " to " + stop }
    return rower + (launch == nil ? " is heading to the skiff" : " is rowing to " + stop)
  }
  public var duration: Double { farBank ? 64 : 48 }
  public var stop: String { farBank ? "the mill pool" : "the lily beds" }

  /// The westward bend starts beyond the piles. Back the last few
  /// metres into the berth, leaving the bow facing the pond.
  public func pose(at time: Double) -> BoatPose {
    let t = max(0, min(duration, time - (launch ?? time)))
    let reach = farBank ? -0.85 : 2.42
    let dock = Point(8, 2.04)
    let marks: [Point] = [
      dock, Point(8, 4.36), Point(6.52, 5.73), Point(3.99, 6.12), Point(reach + 0.86, 6.61),
      Point(reach, 5.48), Point(reach + 1.24, 4.27), Point(5.53, 4.13), Point(7.77, 5.09),
      Point(8, 4.11), dock,
    ]
    let f = min(1, max(0, (t - 2) / (duration - 4)))
    let travel = 10 * f * f * (3 - 2 * f)
    let i = min(9, Int(travel))
    let u = travel - Double(i)
    let a = marks[max(i - 1, 0)]
    let b = marks[i]
    let c = marks[i + 1]
    let d = marks[min(i + 2, 10)]
    func component(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> (Double, Double) {
      let v = (c - a) * 0.5
      let w = 0.5 * (2 * a - 5 * b + 4 * c - d)
      let z = 0.5 * (3 * (b - c) + d - a)
      return (b + u * (v + u * (w + u * z)), v + u * (2 * w + u * 3 * z))
    }
    let (x, vx) = component(a.x, b.x, c.x, d.x)
    let (z, vz) = component(a.z, b.z, c.z, d.z)
    let angle = atan2(vx, vz)
    let back = min(1, max(0, (travel - 7.7) / 1.23))
    let yaw = angle - Double.pi * back * back * (3 - 2 * back)
    let boarding = min(1, min(t, duration - t) / 2)
    let seat = Point(
      jetty.x * (1 - boarding) + (x + 0.34 * sin(yaw)) * boarding,
      jetty.z * (1 - boarding) + (z + 0.34 * cos(yaw)) * boarding)
    return BoatPose(
      point: Point(x, z), yaw: yaw, seat: seat, boarding: boarding, stroke: (t - 2) * Double.pi,
      rowing: t > 2 && t < duration - 2 && (travel < 7.75 || travel > 8.9))
  }
}

public struct BoatPose {
  public let point: Point
  public let yaw: Double
  public let seat: Point
  public let boarding: Double
  public let stroke: Double
  public let rowing: Bool
}

extension World {
  public var boatPose: BoatPose? { crossing?.pose(at: time) }
  public func canRow(_ p: Person) -> Bool {
    guard crossing == nil, time >= (nextPassage ?? 0), season != .winter, weather.drizzle < 0.24,
      projects.contains(where: { $0.isBoathouse && $0.completed != nil })
    else { return false }
    return (p.life?.lessons ?? 0) >= 2 || p.love == "fishing" || p.job == "fishing"
      || (p.outings?["fishing"] ?? 0) > 1
  }

  mutating func bookSkiff(_ p: inout Person) -> Bool {
    let friend = invitationTarget(p)
    let lilies = p.plan != nil && p.plan == lilyOuting
    let explicit = friend != nil && p.plan == companionAction(p)
    let skim = (p.plan == Self.skimAction || p.plan == nil) && skimReason(p) != nil
    guard canRow(p), let boathouse = projects.first(where: { $0.isBoathouse }),
      skim || explicit || lilies || p.plan == "rowing"
        || (p.plan == nil && random() < (p.job == "fishing" ? 0.28 : 0.14))
    else { return false }
    let jetty = Point(8 - boathouse.width * 0.41, 2.38)
    crossing = Crossing(
      rower: p.name, jetty: jetty, farBank: !skim && !lilies && (p.love == "fishing" || random() < 0.5),
      leafCount: skim ? autumnLeaves : nil, skimming: skim ? true : nil)
    if !skim, let friend,
      explicit
        || (p.plan == nil && (p.name != "Alden" || (p.life?.company ?? 0) > 0.55)
          && random() < 0.79)
    {
      crossing!.invited = friend.name
      crossing!.askedAt = time
      crossing!.reason = invitationReason(p, friend)
      p.remember("Asked " + friend.name + " to come to " + crossing!.stop + ".")
    }
    p.destination = jetty
    p.wait = 2
    p.activity = "walking to the skiff"
    p.plan = nil
    p.life?.intention = skim ? "Clearing the lily beds with our net" : "Taking the skiff to " + crossing!.stop
    return true
  }

  mutating func sail(_ p: inout Person) -> Bool {
    guard var trip = crossing else { return false }
    if trip.invited != nil {
      guard trip.rower == p.name || trip.companion == p.name else { return false }
      if trip.launch != nil { return true }
      guard p.position.distance(p.destination) < 0.001 && p.wait <= 0 else { return false }
      p.activity = "waiting at the skiff"
      return true
    }
    guard trip.rower == p.name else { return false }
    if trip.launch == nil {
      guard p.position.distance(trip.jetty) < 0.001 && p.wait <= 0 else { return false }
      if weather.drizzle >= 0.24 || season == .winter {
        crossing = nil
        p.remember("Left the boat tied up in the changing weather.")
        return false
      }
      if trip.skimming == true && (season != .autumn || time.truncatingRemainder(dividingBy: 1200) + trip.duration >= 1200) {
        crossing = nil
        p.remember("Left the net under the eaves with winter so close.")
        return false
      }
      trip.launch = time
      trip.conditions = weather.description
      crossing = trip
      p.activity = "rowing"
      p.wait = trip.duration
      p.route = nil
    }
    p.wait = max(0, trip.duration - (time - trip.launch!))
    p.position = trip.pose(at: time).seat
    if p.wait <= 0 {
      let run = trip.netAboard ? LeafRun(rower: p.name, count: trip.leaves(at: time), returned: time) : nil
      if let run { putNetAway(run) }
      let passage = Passage(
        rower: p.name, day: day, turningPoint: trip.stop, weather: trip.conditions ?? "Calm",
        runnerSeen: floweringRunner(on: trip), skim: run, blooms: trip.observedBlooms, mallards: trip.mallards)
      recordPassage(passage)
      p.remember(passage.story)
      p.activity = "tying up the skiff"
      p.wait = 4
      p.position = trip.jetty
      crossing = nil
      nextPassage = time + 108
    }
    return true
  }
}
