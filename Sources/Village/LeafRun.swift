import Foundation

public struct LeafRun: Codable, Equatable {
  public let rower: String
  public let count: Int
  public let returned: Double
  public var day: Int { 1 + Int(returned / 1200) }
  public var story: String {
    "\(rower) skimmed \(count) fallen leaves from the lily beds and hung the net under the west eaves."
  }
}

extension Project {
  public func wetness(at time: Double) -> Double {
    guard let run = lastSkim, time >= run.returned else { return 0 }
    return max(0, 1 - (time - run.returned) / 120)
  }
}

extension Crossing {
  public var netAboard: Bool { skimming == true && launch != nil }

  public func spread(at time: Double) -> Double {
    guard netAboard, let launch else { return 0 }
    let age = time - launch
    let x = min(1, max(0, min(age - 11, duration - age - 11) / 5))
    return x * x * (3 - 2 * x)
  }

  // Each leaf reaches the cork line at a fixed instant in the crossing.
  // Count from the launch clock so dropped frames and saves cannot lose a leaf.
  public func pickup(_ index: Int) -> Double {
    (launch ?? 0) + duration / 2 + (Double(index) - 3.5) * 1.65
  }
  public func leaves(at time: Double) -> Int {
    guard netAboard else { return 0 }
    return (0..<(leafCount ?? 8)).prefix { pickup($0) <= time }.count
  }
}

extension World {
  public static let skimAction = "skim fallen leaves from the lily beds"
  public func skimReason(_ p: Person) -> String? {
    guard season == .autumn, time.truncatingRemainder(dividingBy: 1200) < 1120, canRow(p),
      let house = projects.first(where: { $0.isBoathouse }), let pact = house.netPact,
      house.lastSkim?.day != day, p.name == pact.first || p.name == pact.second
    else { return nil }
    let other = p.name == pact.first ? pact.second : pact.first
    return "Leaves are gathering over the lilies. You and \(other) have a net under the west eaves. You could take it out in the skiff."
  }

  mutating func putNetAway(_ run: LeafRun) {
    guard let i = projects.firstIndex(where: { $0.isBoathouse }) else { return }
    projects[i].lastSkim = run
    if projects[i].firstSkim == nil { projects[i].firstSkim = run }
    record("Pond", "Under the dripping net", run.story, [run.rower])
    log(run.story)
  }
}

extension Crossing {
  // The inner route always follows the same bend. Place the drifting line
  // along the sweep of the starboard bow, even in years without a skiff.
  public static let leafLine: [Point] = {
    let route = Crossing(rower: "", jetty: Point(8, 2.38), launch: 0, farBank: false)
    return (0..<8).map { i in
      let pose = route.pose(at: route.pickup(i))
      let side = 0.65, bow = 0.66
      let s = sin(pose.yaw), c = cos(pose.yaw)
      return Point(pose.point.x + side * c + bow * s, pose.point.z - side * s + bow * c)
    }
  }()
}

extension LeafRun {
  // The cleared edge is free for a runner the following spring.
  public var spring: Double { (floor(returned / 4800) + 1) * 4800 }
  public var shoot: LilyBed {
    let rose = count >= 7
    return LilyBed(centre: rose ? Point(4.12, 5.98) : Point(2.85, 5.94),
      colour: rose ? "rose" : "ivory", offset: rose ? 240 : 103)
  }
  public var newGrowth: String {
    "A new clump of \(shoot.colour) lilies took root where \(rower) cleared the water on day \(day)."
  }
}

extension World {
  public var autumnLeaves: Int {
    // Vary the fall by grove and year without advancing the decision stream.
    8 - Int(((landscapeSeed ?? 0) &+ UInt64(year) &* 5) % 4)
  }

  public var runner: LeafRun? {
    guard let run = projects.first(where: { $0.isBoathouse })?.firstSkim,
      time >= run.spring + 140 else { return nil }
    return run
  }
}

extension World {
  // Only credit the people who actually rounded the bed while it was open.
  func floweringRunner(on trip: Crossing) -> LeafRun? {
    guard !trip.farBank, let start = trip.launch, let run = runner else { return nil }
    let turn = start + trip.duration * 0.5
    guard turn >= run.spring + 140, run.shoot.flower(at: turn) > 0.55,
      trip.pose(at: turn).point.distance(run.shoot.centre) < 2.65 else { return nil }
    return run
  }
}
