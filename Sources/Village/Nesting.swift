import Foundation

public struct NestShelf: Codable, Equatable {
  public static let action = "building a swallow shelf"
  public let sighting: SwallowSighting
  public let maker, trim: String
  public let timber: Timber
  public let fitted: Double
  public internal(set) var visits = [Double]()
  public var stage: Int { 2 + visits.count }
  public var history: String {
    let day = 1 + Int(fitted / 1200)
    var story = sighting.note
    story +=
      " After hearing the story from \(sighting.observer), \(maker) fitted a nesting shelf under the boathouse eaves on day \(day)."
    story += " Timber from the yard · \(timber.origin)."
    if let last = visits.last {
      let work = visits.count == 3 ? "lined its nest with straw" : "brought mud to the shelf"
      story += " On day \(1 + Int(last / 1200)), the swallow \(work)."
    }
    return story
  }
}

public struct ShelfTask: Codable {
  public enum Phase: String, Codable { case cutting, carrying, fitting }
  public let sighting: SwallowSighting
  public internal(set) var phase: Phase = .cutting
}

extension Project {
  public var shelfPost: Point { Point(site.x + width / 2 + 0.05, site.z + 1.69) }
}

extension World {
  public func shelfIdea(_ person: Person) -> SwallowSighting? {
    guard let house = projects.first(where: { $0.isBoathouse }),
      house.addition?.finished != nil, house.shelf == nil,
      !people.contains(where: { $0.shelfTask != nil }),
      person.timber == nil, coppice?.stock.isEmpty == false
    else { return nil }
    return fishery?.swallows?.last(where: { $0.listener == person.name })
  }

  mutating func startShelf(_ p: inout Person) -> Bool {
    guard p.plan == nil || p.plan == NestShelf.action,
      let note = shelfIdea(p),
      p.plan != nil || p.closeFriend == note.observer || p.job == "woodworking"
        || p.love == "woodworking" || (p.friends[note.observer] ?? 0) >= 3,
      reserveTimber(&p)
    else { return false }
    p.shelfTask = ShelfTask(sighting: note)
    p.life?.intention = "Making a ledge for the swallow \(note.observer) saw"
    p.plan = nil
    p.activity = "cutting a nesting shelf"
    p.destination = Self.timber
    p.wait = 9
    return true
  }

  mutating func advanceShelf(_ p: inout Person, task: ShelfTask) {
    guard let index = projects.firstIndex(where: { $0.isBoathouse }), projects[index].shelf == nil,
      let wood = p.timber
    else {
      returnTimber(&p)
      p.shelfTask = nil
      p.carrying = false
      p.load = nil
      return
    }
    switch task.phase {
    case .cutting:
      p.shelfTask?.phase = .carrying
      p.carrying = true
      p.activity = "bringing a nesting shelf"
      p.load = "shelf boards"
      let site = projects[index]
      p.destination = Point(site.site.x + site.width * 0.41 + 0.17, 1.30)
      p.wait = 1
    case .carrying:
      p.shelfTask?.phase = .fitting
      p.carrying = false
      p.load = nil
      p.activity = "fitting a swallow shelf"
      p.wait = 14
    case .fitting:
      let shelf = NestShelf(
        sighting: task.sighting, maker: p.name, trim: p.coat, timber: wood, fitted: time)
      projects[index].shelf = shelf
      p.timber = nil
      p.shelfTask = nil
      p.activity = "putting tools away"
      p.wait = 3
      p.life?.practice += 1
      p.remember(shelf.history)
      record(
        "Building", "A shelf for the swallow", shelf.history, [p.name, task.sighting.observer],
        milestone: true)
      log(p.name + " fitted a swallow shelf under the boathouse eaves.")
    }
  }

  mutating func buildNest() {
    guard let visit = swallowVisit, visit.shelf, visit.elapsed >= 10.5, visit.elapsed < 20,
      let index = projects.firstIndex(where: { $0.isBoathouse }),
      var ledge = projects[index].shelf, ledge.visits.count < 3,
      ledge.visits.last != visit.started
    else { return }
    ledge.visits.append(visit.started)
    projects[index].shelf = ledge
    if ledge.visits.count == 3 {
      let names = [ledge.maker, ledge.sighting.observer]
      record("Pond", "Under the eaves", ledge.history, names, milestone: true)
      log("The swallow lined its nest under the boathouse eaves.")
    }
  }
}
