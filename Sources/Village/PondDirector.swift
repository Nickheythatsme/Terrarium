/// A read-only observer. Watching a village never consumes a simulation roll
/// or introduces a decision, and replaying the same visit gives the same shots.
public enum PondShot: Hashable {
  case pond, harvest, bakery, mallards, skiff, brook, mill, nest, bench, lilies, building(Int), resident(Int)
}

public struct PondDirector {
  public private(set) var shot: PondShot = .pond
  private var clock = 0.0
  private var end = 0.0
  private var nextLook = 15.0
  private var shown = [PondShot: Double]()

  public init() {}

  /// Elapsed is unpaused viewing time, independent of village speed.
  /// Each call can make at most one cut, even after a long frame.
  @discardableResult
  public mutating func advance(in world: World, elapsed: Double) -> PondShot {
    guard elapsed.isFinite, elapsed > 0 else { return shot }
    clock += elapsed
    guard clock >= nextLook else { return shot }
    nextLook = clock + 1

    var choice: (shot: PondShot, priority: Int, duration: Double)?
    var stillActive = false
    func consider(_ candidate: PondShot, _ priority: Int, _ duration: Double) {
      if candidate == shot { stillActive = true }
      guard shot == .pond, clock - (shown[candidate] ?? -.infinity) >= 80 else { return }
      // Prefer the least recently seen subject among equal candidates.
      if let best = choice {
        if priority < best.priority { return }
        if priority == best.priority && (shown[candidate] ?? -.infinity) >= (shown[best.shot] ?? -.infinity) {
          return
        }
      }
      choice = (candidate, priority, duration)
    }

    if let feast = world.orchard?.feast, !feast.guests.isEmpty,
      world.time - feast.start < (shot == .harvest ? 142 : 122),
      world.people.contains(where: { $0.activity == "eating pie" && feast.guests.contains($0.name) }) {
      consider(.harvest, feast.cloth == nil ? 84 : 102, 19)
    }
    if let trip = world.crossing, let launch = trip.launch,
      launch + trip.duration - world.time > (shot == .skiff ? 0 : 6)
    {
      consider(.skiff, 95, 22)
    }
    if let visit = world.swallowVisit, visit.shelf, visit.elapsed < 15 {
      consider(.nest, 100, 16)
    }
    for (i, p) in world.people.enumerated() {
      if let work = p.roseWork, work.phase == .working,
        let site = world.projects.firstIndex(where: { $0.name == work.site }) {
        consider(.building(site), 96, 16)
      }
      if p.shelfTask?.phase == .fitting { consider(.nest, 100, 14) }
      if p.life?.benchSeat?.arrived != nil { consider(.bench, 75, 17) }
      if p.activity == World.brookAction { consider(.brook, 85, 16) }
      if let cast = p.cast {
        consider(.resident(i), cast.fish == nil ? 50 : 77, 18)
      }
      if world.conversation(with: p) != nil { consider(.resident(i), 80, 13) }
      if p.lampWork?.phase == .crafting { consider(.resident(i), 82, 15) }
      if let job = p.additionTask, job.phase != .fetching, p.position.distance(p.destination) < 3,
        let site = world.projects.firstIndex(where: { $0.name == job.site })
      {
        consider(.building(site), 88, 18)
      }
      if p.slot != nil && p.carrying && p.position.distance(p.destination) < 3, let site = world.projects.indices.last {
        consider(.building(site), 65, 18)
      }
      if p.carrying || p.basket != nil || p.packet != nil {
        consider(.resident(i), 42, 14)
      }
    }
    for i in world.projects.indices where world.projects[i].installation != nil {
      consider(.building(i), 90, 18)
    }
    if let shop = world.bakery, let fired = shop.lastBake, world.time - fired < 6,
      shop.shelves.contains(where: { $0?.bakedAt == fired }) {
      consider(.bakery, 89, 12)
    }
    if world.mill?.hopper != nil || world.mill?.task == .haul || world.mill?.task == .collect {
      consider(.mill, 70, 18)
    }
    if world.crossing == nil && (world.mallard(0).dabble > 0.5 || world.mallard(1).dabble > 0.5) {
      consider(.mallards, 31, 12)
    }
    if world.lilyOuting != nil { consider(.lilies, 30, 17) }
    if world.darter(0).flight > 0.4 || world.darter(1).flight > 0.4 { consider(.brook, 25, 15) }

    if shot != .pond {
      // Let a goodbye or a finished lift breathe before leaving the scene.
      if stillActive && clock < end {
        nextLook = min(nextLook, end)
        return shot
      }
      shot = .pond
      nextLook = clock + 24
    } else if let choice {
      shot = choice.shot
      shown[shot] = clock
      end = clock + choice.duration
      nextLook = clock + 12
    }
    return shot
  }
}
