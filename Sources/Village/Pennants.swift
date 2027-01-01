import Foundation

/// A guest can keep one trip on the landing even after it has left the rolling log.
public struct Pennant: Codable, Equatable {
  public let passage: Passage
  public let maker, field, edging: String
  public let stitched: Int
  public var duckStitched: Bool?
  public var duckEmbroidery: Bool { duckStitched == true && passage.mallards != nil }
  public var raised: Int?
  public var offeredYear: Int?
  public var returnTrip: Passage?
  public var story: String {
    let destination = passage.turningPoint
    var text = "On day \(passage.day), \(passage.rower) took \(maker) to \(destination)."
    if let lilies = passage.lilies { text += " " + lilies }
    if let invitation = passage.invitation { text += " " + invitation }
    text += " On day \(stitched), \(maker) stitched their two coat colours into a pennant."
    if duckEmbroidery {
      text += " The green head recalls the mallards below the bakery, where \(passage.rower) lifted the oars."
    } else if !passage.lilyColours.isEmpty {
      text += " \(maker) embroidered the lilies they saw that day."
    }
    if let raised { text += " It went up on day \(raised)." }
    if let trip = returnTrip {
      text += " The crossed oars mark day \(trip.day), when \(maker) rowed \(passage.rower) back to the lilies."
      text += " " + (trip.lilies ?? "No flowers were open when they arrived.")
    }
    return text
  }
}

public struct PennantWork: Codable {
  public enum Phase: String, Codable, CaseIterable {
    case sewing = "stitching a pennant"
    case carrying = "bringing a pennant"
    case rigging = "raising a pennant"
  }
  public var phase: Phase
  public let trip: Passage
  public var cloth: Pennant?
  public var stitchDuck: Bool?
  public static let duckAction = "stitch the mallard from our boat trip"
}

extension World {
  public func pennantTrip(_ p: Person) -> Passage? {
    guard let house = projects.first(where: { $0.isBoathouse && $0.completed != nil }),
      !(house.pennants ?? []).contains(where: { $0.maker == p.name }),
      !people.contains(where: { $0.pennantWork != nil })
    else { return nil }
    return (house.passages ?? []).last(where: { $0.guest == p.name })
      ?? (house.firstShared?.guest == p.name ? house.firstShared : nil)
  }

  mutating func startPennant(_ p: inout Person) -> Bool {
    let action = PennantWork.Phase.sewing.rawValue
    let duck = p.plan == PennantWork.duckAction
    guard p.plan == nil || p.plan == action || duck, let trip = pennantTrip(p),
      !duck || trip.mallards != nil,
      duck || p.plan == action
        || (p.life?.energy ?? 0) > 0.43 && (p.life?.appetite ?? 1) < 0.68
          && (p.social || p.closeFriend == trip.rower || (p.life?.lessons ?? 0) >= 2)
    else { return false }
    let stitchDuck = duck || (trip.mallards != nil && trip.lilyColours.isEmpty)
    p.pennantWork = PennantWork(phase: .sewing, trip: trip, stitchDuck: stitchDuck)
    p.life?.intention = stitchDuck
      ? "Finding green thread for the mallard I saw with " + trip.rower
      : "Remembering the trip to " + trip.turningPoint + " with " + trip.rower
    p.activity = action
    p.plan = nil
    p.destination = Point(-2.64, -0.25)
    p.wait = 15
    return true
  }

  mutating func advancePennant(_ p: inout Person) {
    guard var job = p.pennantWork, let i = projects.firstIndex(where: { $0.isBoathouse }),
      let friend = people.first(where: { $0.name == job.trip.rower })
    else { return }
    switch job.phase {
    case .sewing:
      job.cloth = Pennant(
        passage: job.trip, maker: p.name, field: p.coat, edging: friend.coat, stitched: day,
        duckStitched: job.stitchDuck)
      job.phase = .carrying
      p.load = "pennant"
      p.carrying = true
      let house = projects[i]
      p.destination = Point(house.site.x - house.width * 0.41, 1.93)
      p.wait = 1
    case .carrying:
      p.load = nil
      p.carrying = false
      job.phase = .rigging
      p.wait = 6
    case .rigging:
      guard var cloth = job.cloth else { return }
      cloth.raised = day
      projects[i].pennants = (projects[i].pennants ?? []) + [cloth]
      p.remember("Hung a pennant for " + friend.name + " at the landing.")
      record("Pond", p.name + "’s pennant", cloth.story, [p.name, friend.name], milestone: true)
      log(cloth.story)
      if let index = people.firstIndex(where: { $0.name == friend.name }) {
        people[index].remember(
          p.name + " made a pennant for our trip to " + job.trip.turningPoint + ".")
      }
      p.pennantWork = nil
      p.activity = "watching the pennants"
      p.life?.intention = "Looking for the two colours in the breeze"
      p.wait = 7
      return
    }
    p.activity = job.phase.rawValue
    p.pennantWork = job
  }
}
