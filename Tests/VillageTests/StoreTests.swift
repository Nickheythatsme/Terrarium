import Foundation
import Village

func testVillageStore() throws {
  let files = FileManager.default
  let folder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
  try files.createDirectory(at: folder, withIntermediateDirectories: true)
  defer { try? files.removeItem(at: folder) }
  let url = folder.appendingPathComponent("village.json")
  let backup = folder.appendingPathComponent("village.previous.json")

  func mustFail(_ expected: VillageStore.Failure, _ action: () throws -> Void) throws {
    do { try action() } catch let failure as VillageStore.Failure where failure == expected {
      return
    }
    preconditionFailure("Expected VillageStore failure \(expected)")
  }

  var town = World(seed: 2)
  town.give("blue pigment")
  for _ in 0..<60000 {
    town.tick(0.1)
    if let site = town.projects.first(where: { $0.isBoathouse }),
      site.pieces > 0, let work = site.installation,
      (0.3...0.7).contains(work.progress(at: town.time))
    {
      break
    }
  }
  guard let site = town.projects.first(where: { $0.isBoathouse }), let work = site.installation
  else { preconditionFailure("Expected a boathouse under construction") }
  do {
    let store = try VillageStore(url: url)
    let empty = try store.load()
    precondition(empty == nil)
    try store.save(town)
    try withExtendedLifetime(store) {
      try mustFail(.busy) { _ = try VillageStore(url: url) }
    }
  }

  let initial = try Data(contentsOf: url)
  do {
    let store = try VillageStore(url: url)
    guard var resumed = try store.load(),
      let reopened = resumed.projects.first(where: { $0.isBoathouse })
    else { preconditionFailure("Lost the building site after reopening") }
    precondition(reopened.installation == work && reopened.history == site.history)
    precondition(resumed.time == town.time && resumed.landscapeSeed == town.landscapeSeed)
    let oldPage = resumed.chronicleEntries
    resumed.resumeVisit()
    precondition(resumed.lastVisit == resumed.time && !oldPage.isEmpty)
    precondition(oldPage == town.chronicleEntries)
    for _ in 0..<150000 {
      resumed.tick(0.1)
      if resumed.projects.contains(where: { $0.firstShared != nil }) { break }
    }
    precondition(resumed.chronicleEntries.starts(with: oldPage))
    let opening = resumed.chronicleEntries.first { $0.title == "Reed Boathouse opens" }!
    precondition(opening.time > resumed.lastVisit! && opening.text.contains("blue pigment"))
    // An existing reader must see the old, complete file after atomic replacement.
    let reader = try FileHandle(forReadingFrom: url)
    defer { try? reader.close() }
    try store.save(resumed)
    let prior = try reader.readToEnd()
    let previous = try Data(contentsOf: backup)
    precondition(prior == initial && previous == initial)
    town = resumed
  }

  guard let finished = town.projects.first(where: { $0.isBoathouse }),
    let voyage = finished.firstShared, voyage.guest != nil
  else { preconditionFailure("Expected a completed voyage with a passenger") }
  precondition(finished.completed != nil && finished.history.contains(voyage.story))
  do {
    let store = try VillageStore(url: url)
    guard let restored = try store.load(),
      let landing = restored.projects.first(where: { $0.isBoathouse })
    else { preconditionFailure("Missing landing after relaunch") }
    precondition(landing.history == finished.history && landing.firstShared == voyage)
    precondition(restored.journal == town.journal && restored.seed == town.seed)
    precondition(restored.chronicleEntries == town.chronicleEntries)
    var old =
      try JSONSerialization.jsonObject(with: JSONEncoder().encode(restored)) as! [String: Any]
    old.removeValue(forKey: "chronicle")
    var migrated = try JSONDecoder().decode(
      World.self, from: JSONSerialization.data(withJSONObject: old))
    migrated.resumeVisit()
    let recovered = migrated.chronicleEntries
    precondition(recovered.filter { $0.title == "Reed Boathouse opens" }.count == 1)
    migrated.resumeVisit()
    precondition(migrated.chronicleEntries == recovered)
    for _ in 0..<110 { migrated.give("blue pigment") }
    precondition(
      migrated.chronicleEntries.count == 96
        && migrated.chronicleEntries.last!.time > migrated.lastVisit!)
    precondition(migrated.chronicleEntries.contains { $0.title == "Reed Boathouse opens" })
    // Simulate an older build that does not participate in the advisory lock.
    let other = try JSONEncoder().encode(World(seed: 92))
    try other.write(to: url, options: .atomic)
    try mustFail(.conflict) { try store.save(restored) }
    let current = try Data(contentsOf: url)
    precondition(current == other)
  }

  let damaged = Data("{".utf8)
  try damaged.write(to: url, options: .atomic)
  do {
    let store = try VillageStore(url: url)
    try mustFail(.unreadable) { _ = try store.load() }
    try mustFail(.notLoaded) { try store.save(town) }
  }
  let current = try Data(contentsOf: url)
  let previous = try Data(contentsOf: backup)
  precondition(current == damaged && previous == initial)
  print("Village store resumed construction and preserved a shared voyage, lock and backup")
}
