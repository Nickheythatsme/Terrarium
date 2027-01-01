import Foundation
import Village

func testNetPact() throws {
  func reopen(_ town: World) throws -> World {
    var copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
    copy.resumeVisit()
    return copy
  }

  var town = World(seed: 12)
  town.give("blue pigment")
  var heard = Set<String>()
  for _ in 0..<12000 {
    town.tick(0.1)
    if town.pendingNet != nil { break }
    guard let talk = town.people.compactMap({ town.conversation(with: $0) })
      .first(where: { $0.net != nil }), let note = talk.net else { continue }
    precondition(!town.chronicleEntries.contains { $0.text.contains(note.exchange) })
    if heard.insert(talk.speaker(at: town.time)).inserted {
      town = try reopen(town)
      precondition(town.pendingNet == nil)
      precondition(town.people.filter { town.conversation(with: $0) == talk }.count == 2)
    }
  }
  guard let request = town.pendingNet, let paint = request.paint, let roof = request.roof else {
    preconditionFailure("Expected the two fishers to remember a painted roof")
  }
  precondition(heard == Set([request.first, request.second]))
  precondition(request.sign.encounter.angler == request.first)
  precondition(request.opening.contains(request.sign.name))
  precondition(town.chronicleEntries.filter { $0.text.contains(request.exchange) }.count == 1)
  precondition(paint.serial == 1 && paint.item == "blue pigment")
  precondition(town.projects.first { $0.name == roof }?.commission?.parcel == paint)
  town = try reopen(town)
  precondition(town.pendingNet == request && town.proposal == nil)

  // Preserve both villagers' outings, gifts and friendships. Change only
  // whether the council receives their joint request.
  let index = town.projects.count
  var without = town
  without.pendingNet = nil
  for _ in 0..<5000 {
    town.tick(0.1)
    without.tick(0.1)
    if town.projects.count > index { break }
  }
  precondition(town.projects.count == index + 1 && without.projects.count == index + 1)
  let plan = town.projects[index]
  let other = without.projects[index]
  precondition(plan.isBoathouse && other.name == "Lantern Workshop")
  precondition(plan.netPact?.displaced == other.name && plan.netPact?.exchange == request.exchange)
  precondition(town.pendingNet == nil && other.netPact == nil)
  precondition(plan.commission?.savedPaint == paint && plan.commission?.paintSource == roof)
  precondition(town.landingStory.contains { $0.text.contains(other.name) })

  // Withhold the pigment from the start. The same trout still inspires
  // the fishers, but the workshop wins the third building slot.
  var ungifted = World(seed: 12)
  for _ in 0..<14000 {
    ungifted.tick(0.1)
    if ungifted.projects.count == 3 { break }
  }
  precondition(ungifted.projects.count == 3 && ungifted.projects.last?.name == "Lantern Workshop")
  precondition(ungifted.pendingNet?.sign.name == request.sign.name)
  precondition(ungifted.pendingNet?.paint == nil)

  var savedRope = false
  for _ in 0..<9000 {
    town.tick(0.1)
    let site = town.projects[index]
    if site.completed != nil { break }
    if site.installation?.slot == 14 && !savedRope {
      precondition(!town.landingStory.contains { $0.title == "Under the west eaves" })
      town = try reopen(town)
      savedRope = true
    }
  }
  let built = town.projects[index]
  guard savedRope, built.completed != nil, let story = built.netStory,
    let rope = built.deliveries?.first(where: { $0.slot == 14 }),
    let maker = rope.installedBy, let placed = rope.installedAt else {
    preconditionFailure("Expected a fitted net and a recorded rope delivery")
  }
  precondition(rope.material.hasPrefix("rope") && story.contains(request.exchange))
  precondition(story.contains(rope.worker) && story.contains(maker))
  precondition(town.landingStory.contains {
    $0.title == "Under the west eaves" && $0.day == 1 + Int(placed / 1200)
      && $0.text.contains(rope.worker) && $0.text.contains(maker)
  })
  town.give("blue pigment")
  town = try reopen(town)
  precondition(town.projects[index].netStory == story && town.projects[index].netPact == plan.netPact)

  // Other needs can win. Carry the same pledge into the next meeting.
  var delayed = World(seed: 13)
  delayed.give("blue pigment")
  var held: NetPact?
  for _ in 0..<16000 {
    delayed.tick(0.1)
    if held == nil, let note = delayed.pendingNet, note.deferred == ["Honeysuckle Lodge"] {
      precondition(delayed.projects.last?.name == note.deferred.first)
      delayed = try reopen(delayed)
      held = note
      precondition(delayed.pendingNet == note)
    }
    if delayed.projects.last?.isBoathouse == true { break }
  }
  guard let held, let final = delayed.projects.last?.netPact else {
    preconditionFailure("A deferred request should survive the intervening build")
  }
  precondition(final == held && final.displaced == nil && delayed.pendingNet == nil)
  precondition(delayed.landingStory.contains { $0.text.contains("Honeysuckle Lodge") })
  print("Net pledge moved the landing ahead of", other.name, "and waited in another village")
}
