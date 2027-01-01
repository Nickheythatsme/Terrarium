import Foundation
import Village

enum SoundCue: String, CaseIterable {
  case wood, stone, step, board, cast, splash, oar, creak, rustle, gift
}

struct SoundEvent {
  let cue: SoundCue
  let point: Point
  let gain: Float
}

/// Detect edges on the same clock as the rig, without consuming village randomness
/// or writing audio state into the save. Only remember the last rendered frame.
struct SoundTracker {
  private struct Frame {
    let time: Double
    let feet: [Double]
    let activities: [String]
    let pieces: Int
    let site: String?
    let baked: Int
    let launch: Double?

    init(_ world: World) {
      time = world.time
      feet = world.people.map { $0.gaitCycle ?? 0 }
      activities = world.people.map(\.activity)
      pieces = world.projects.last?.pieces ?? 0
      site = world.projects.last?.name
      baked = world.bakery?.baked ?? 0
      launch = world.crossing?.launch
    }
  }

  private var previous: Frame?
  private var clock = 0.0
  private var next = [SoundCue: Double]()
  private var nextFoot = 0.0
  private var nextFast = 0.0

  mutating func events(_ world: World, following: Int?, speed: Double) -> [SoundEvent] {
    let frame = Frame(world)
    defer { previous = frame }
    guard speed > 0, let old = previous, old.feet.count == frame.feet.count else { return [] }
    let now = frame.time
    let elapsed = (now - old.time) / speed
    // Pause, load and seek never replay a backlog of sounds.
    guard elapsed > 0 && elapsed <= 0.35 else { return [] }
    clock += elapsed
    let fast = speed > 2
    if fast && clock < nextFast { return [] }

    var candidates = [SoundEvent]()
    func play(_ cue: SoundCue, _ point: Point, _ gain: Float) {
      candidates.append(SoundEvent(cue: cue, point: point, gain: gain))
    }
    func crossed(_ instant: Double) -> Bool { old.time < instant && instant <= now }
    func beat(_ period: Double, offset: Double = 0) -> Bool {
      floor((old.time - offset) / period) < floor((now - offset) / period)
    }

    if let site = world.projects.last, site.name == old.site, site.pieces > old.pieces,
      let delivery = site.deliveries?.first(where: { $0.slot == site.pieces - 1 })
    {
      switch delivery.material {
      case "stone", "shingles", "glass": play(.stone, site.site, 0.42)
      case "flowers", "rope", "rope and cuttings": play(.rustle, site.site, 0.32)
      default: play(.wood, site.site, 0.52)
      }
    }
    if !fast, let site = world.projects.last, let work = site.installation,
      site.supplies[work.slot] == "shingles",
      Shingling.strikes(work, count: Shingling.count(site), from: old.time, to: now)
    {
      play(.wood, site.site, 0.29)
    }
    if !fast, let site = world.projects.last, let work = site.installation,
      crossed(work.started + 0.27 * work.duration),
      site.supplies[work.slot] == "timber"
    {
      play(.creak, site.site, 0.31)
    }

    if frame.baked > old.baked, let oven = World.places["baking"] {
      play(.board, oven, 0.24)
    }
    // A loose joint passes the axle every third of a revolution.
    if beat(2 * .pi / (3 * GrainMill.angularSpeed)) {
      play(.creak, Point(Mill.x, Mill.z), world.mill?.hopper == nil ? 0.19 : 0.33)
    }
    if let launch = frame.launch, old.launch == launch,
      let boat = world.boatPose, boat.rowing, boat.point.z > 3.45, world.liftedOars < 0.25,
      beat(2, offset: launch + 1.60)
    {
      play(.oar, boat.point, 0.42)
    }

    for (i, p) in world.people.enumerated() {
      let focused = following == i
      if let cast = p.cast {
        // Tackle.pose swings out, drops the cork and finally releases the fish.
        let yaw = Tackle.yaw(at: p.position)
        func water(_ reach: Double) -> Point {
          Point(p.position.x + sin(yaw) * reach, p.position.z + cos(yaw) * reach)
        }
        if !fast && crossed(cast.started + 0.064 * cast.duration) {
          play(.cast, p.position, 0.34)
        }
        if crossed(cast.started + 0.156 * cast.duration) { play(.splash, water(2.06), 0.23) }
        if !fast && cast.fish != nil && crossed(cast.started + 0.59 * cast.duration) {
          play(.splash, water(2.4), 0.097)
        }
        if cast.credited && crossed(cast.started + 0.914 * cast.duration) {
          play(.splash, water(1.64), 0.54)
        }
      }

      if p.activity != old.activities[i] {
        switch p.activity {
        case "bringing apples", "patting down the soil", "bringing hazel to the yard":
          play(.rustle, p.position, 0.34)
        case "stacking timber", "tying up the skiff":
          play(.board, p.position, 0.36)
        default: break
        }
      }
      guard !fast else { continue }
      if world.conversation(with: p) == nil, p.position.distance(p.destination) < 0.01,
        p.activity == "cutting hazel" || p.shelfTask?.phase == .fitting || p.additionTask?.phase == .installing
          || p.activity.hasPrefix("making a ")
      {
        // The hammer reaches the end of the downswing at sin(phase * 5) = 1.
        if beat(2 * .pi / 5, offset: .pi / 10 - Double(i) * 1.71) {
          play(.wood, p.position, p.activity == "cutting hazel" ? 0.41 : 0.26)
        }
      }

      // Listen for stance changes, never a timer while a person is stationary.
      // Leave distant, empty-handed walkers quiet in the wide view.
      guard (frame.feet[i] < 0.5) != (old.feet[i] < 0.5) else { continue }
      let point = p.position
      let pier = point.z > 0.94 && (abs(point.x + 4) < 0.81 || abs(point.x - 8) < 1.65)
      guard focused || (following == nil && (p.carrying || pier)) else { continue }
      play(pier ? .board : .step, point, focused ? 0.26 : 0.13)
    }

    // At high speed hear occasional details at their natural pitch and duration.
    // Limit simultaneous transients before handing them to the audio engine.
    var result = [SoundEvent]()
    for event in candidates.sorted(by: { $0.gain > $1.gain }) {
      guard clock >= next[event.cue, default: 0] else { continue }
      let foot = event.cue == .step || event.cue == .board
      if foot {
        guard clock >= nextFoot else { continue }
        nextFoot = clock + (following == nil ? 0.47 : 0.195)
      }
      next[event.cue] = clock + (foot ? 0.18 : 0.43)
      result.append(event)
      if fast {
        nextFast = clock + 0.86
        break
      }
      if result.count == 2 { break }
    }
    return result
  }
}
