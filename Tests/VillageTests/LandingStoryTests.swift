import Foundation
import Village

func testLandingStory() throws {
  func words(_ chapters: [LandingChapter]) -> String {
    chapters.map { $0.title + " " + $0.text }.joined(separator: "\n")
  }

  var town = World(seed: 1)
  town.give("blue pigment")
  precondition(town.landingStory.isEmpty)
  let gift = town.chronicleEntries.first!
  var plan: [LandingChapter] = []
  for _ in 0..<48000 {
    town.tick(0.1)
    guard let site = town.projects.last, site.isBoathouse else { continue }
    if plan.isEmpty {
      precondition(site.pieces == 0 && site.completed == nil)
      plan = town.landingStory
      precondition(!plan.isEmpty && !words(plan).contains("blue hull planks"))
      precondition(!plan.contains { $0.title == "The first voyage" })
    }
    if site.firstPassage != nil { break }
  }
  guard let index = town.projects.firstIndex(where: { $0.isBoathouse }),
    let commission = town.projects[index].commission, let source = commission.paintSource,
    let parcel = commission.savedPaint, let sign = commission.sign,
    let hull = town.projects[index].deliveries?.first(where: { $0.material == "blue hull planks" }),
    let fitter = hull.installedBy, let voyage = town.projects[index].firstPassage
  else { preconditionFailure("Expected a village-chosen boathouse with a painted skiff") }
  precondition(commission.parcel == nil && parcel.serial == 1)
  precondition(town.projects.first(where: { $0.name == source })?.commission?.parcel == parcel)
  let chapters = town.landingStory
  let story = words(chapters)
  precondition(chapters.map(\.day) == chapters.map(\.day).sorted())
  precondition(chapters.contains { $0.day == commission.day && $0.text.contains(commission.sponsor) })
  if let friend = commission.friend, commission.shared > 0 {
    precondition(words(plan).contains(friend))
  }
  precondition(story.contains(sign.name) && story.contains(sign.encounter.note))
  precondition(story.contains(source) && story.lowercased().contains("parcel 1"))
  precondition(story.contains(parcel.item) && story.contains(fitter))
  precondition(chapters.contains {
    $0.day == hull.day && $0.text.contains(hull.worker) && $0.text.contains(hull.material)
  })
  guard let crossing = chapters.first(where: { $0.title == "The first voyage" })
  else { preconditionFailure("Missing first voyage") }
  precondition(crossing.day == voyage.day && crossing.text.contains(voyage.rower))
  precondition(crossing.text.contains(voyage.turningPoint))

  // Resume in each half of a conversation. The story becomes a shared
  // memory only after the carrier has answered the sailor.
  var halves = Set<String>()
  for _ in 0..<60000 {
    town.tick(0.1)
    if town.projects[index].hullMemory != nil { break }
    guard let talk = town.people.compactMap({ town.conversation(with: $0) })
      .first(where: { $0.hull != nil }), let note = talk.hull else { continue }
    precondition(note.parcel == parcel && note.carrier == hull.worker && note.roof == source)
    precondition(note.sailor == note.voyage.rower || note.sailor == note.voyage.guest)
    precondition(!town.landingStory.contains { $0.text.contains(note.answer) })
    if halves.insert(talk.speaker(at: town.time)).inserted {
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      precondition(town.people.filter { town.conversation(with: $0) == talk }.count == 2)
    }
  }
  guard let memory = town.projects[index].hullMemory else { preconditionFailure("Missing hull conversation") }
  precondition(halves == Set([memory.sailor, memory.carrier]))
  precondition(town.chronicleEntries.filter { $0.text == memory.story }.count == 1)
  precondition(town.people.compactMap { town.hullMemory(for: $0) }.count == 2)
  print("Remembered paint", memory.story)

  // Advance beyond the recent voyage log. New parcels then retire the original
  // gift notice even if this village has had a particularly quiet year.
  for _ in 0..<72000 {
    town.tick(0.2)
    if town.day > voyage.day + 4 && (town.projects[index].sailings ?? 0) > 8 { break }
  }
  precondition(town.day > voyage.day + 4 && (town.projects[index].sailings ?? 0) > 8)
  precondition(town.projects[index].passages?.contains(voyage) == false)
  let later = town.landingStory
  precondition(later.contains(crossing))
  for _ in 0..<100 { town.give("blue pigment") }
  precondition(!town.chronicleEntries.contains(gift) && town.landingStory == later)

  let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  let url = folder.appendingPathComponent("village.json")
  do {
    let store = try VillageStore(url: url)
    _ = try store.load()
    try store.save(town)
  }
  let reader = try VillageStore(url: url)
  guard var reopened = try reader.load() else { preconditionFailure("Missing landing on disk") }
  reopened.resumeVisit()
  precondition(reopened.landingStory == later)
  precondition(reopened.projects[index].hullMemory == memory)
  precondition(later.filter { $0.text.contains(memory.answer) }.count == 1)
  precondition(words(later).contains(sign.encounter.note) && words(later).contains(source))

  // A suggested landing with fresh pigment gets a painted roof. Its skiff
  // must never inherit the first village's explanation for a blue hull.
  var direct = World(seed: 1)
  direct.proposal = "Reed Boathouse"
  direct.give("blue pigment")
  for _ in 0..<15000 {
    direct.tick(0.1)
    if direct.projects.first?.completed != nil { break }
  }
  let first = direct.projects[0]
  precondition(first.isBoathouse && first.completed != nil)
  precondition(first.commission?.parcel == parcel && first.commission?.savedPaint == nil)
  let suggested = words(direct.landingStory)
  precondition(suggested.contains("suggestion") && suggested.contains("roof"))
  precondition(suggested.contains(parcel.item) && !suggested.contains(hull.material))
  print("Landing story", chapters.count, "chapters on first return,", later.count, "after reopening")
}
