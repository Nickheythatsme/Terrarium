import Foundation

public struct FishingCast: Codable, Equatable {
  public let started, duration: Double
  public let fish: Int?
  public fileprivate(set) var credited = false

  public func phase(at time: Double) -> Double {
    min(1, max(0, (time - started) / max(0.001, duration)))
  }
}

public struct Trout: Codable, Equatable {
  public let name, markings: String
  public let pattern: Int
  public fileprivate(set) var length: Double
  public fileprivate(set) var catches = 0
  public fileprivate(set) var shyUntil = 0.0
  fileprivate var followingUntil = 0.0
  fileprivate var measurements = [String: Double]()
  fileprivate let initialLength: Double

  fileprivate init(_ name: String, _ markings: String, _ pattern: Int, _ size: Double) {
    self.name = name
    self.markings = markings
    self.pattern = pattern
    initialLength = size
    length = size
  }

  // Evaluate growth on observation, independent of frame rate and number of visits.
  public func length(at time: Double) -> Double {
    initialLength + (20 - Double(pattern)) * max(0, time) / (14400 + max(0, time))
  }
}

public struct CatchRecord: Codable, Equatable {
  public let fish: Int
  public let angler: String
  public let time, length: Double
  public let recognized: Bool
  public let note: String
}

/// Kept with the commission even after the fishing book rolls over.
public struct TroutSign: Codable, Equatable {
  public let name: String
  public let pattern: Int
  public let encounter: CatchRecord
}

public struct Fishery: Codable, Equatable {
  public fileprivate(set) var trout = [
    Trout("Penny", "copper freckles", 0, 21),
    Trout("Ribbon", "a pink stripe", 1, 26),
    Trout("Ink", "dark spots on the tail", 2, 32),
    Trout("Pearl", "white flecks", 3, 19),
    Trout("Maple", "rust-red fins", 4, 24),
    Trout("Moon", "a pale crescent by the gill", 5, 29),
  ]
  public fileprivate(set) var records = [CatchRecord]()
  public internal(set) var swallows: [SwallowSighting]?
  public fileprivate(set) var casts = 0
  public fileprivate(set) var catches = 0
  public init() {}

  public var history: String {
    let lines = records.reversed().map { "Day \(1 + Int($0.time / 1200)) · " + $0.note }
    return (["\(casts) casts · \(catches) trout released"] + lines + (swallows ?? []).reversed().map { $0.note }).joined(separator: "\n")
  }

  public func inspiration(for angler: String) -> TroutSign? {
    let visits = records.filter { $0.angler == angler }
    guard let entry = visits.last(where: { $0.recognized }) ?? visits.last,
      trout.indices.contains(entry.fish)
    else { return nil }
    let model = trout[entry.fish]
    return TroutSign(name: model.name, pattern: model.pattern, encounter: entry)
  }

  fileprivate mutating func begin(_ person: Person, time: Double, weather: Weather) -> FishingCast {
    casts += 1
    let duration = person.wait
    // Each fish cruises past the landing at a different cadence. A longer
    // cast covers more water. Light rain brings fish closer to the surface.
    let experience = person.job == "fishing" ? 0.12 : person.love == "fishing" ? 0.08 : 0
    let reach = 0.42 + duration * 0.01 + experience + weather.drizzle * 0.08 - weather.frost * 0.12
    let strike = time + duration * 0.66
    var best = reach
    var chosen: Int?
    for index in trout.indices {
      let fish = trout[index]
      trout[index].length = fish.length(at: time)
      guard time >= fish.shyUntil, time >= fish.followingUntil else { continue }
      let phase = strike / (11.7 + Double(index) * 2.3) + Double(index) * 2.4
      let distance = abs(sin(phase) + (person.position.x + 4) * 0.35)
      guard distance < best else { continue }
      chosen = index
      best = distance
    }
    // Reserve a following fish even before the strike. An interrupted cast
    // releases this reservation automatically without recording a catch.
    if let chosen { trout[chosen].followingUntil = time + duration }
    return FishingCast(started: time, duration: duration, fish: chosen)
  }

  fileprivate mutating func release(_ index: Int, angler: String, time: Double) -> String {
    var fish = trout[index]
    let prior = fish.measurements[angler]
    fish.length = fish.length(at: time)
    fish.measurements[angler] = fish.length
    fish.catches += 1
    fish.shyUntil = time + 150 + Double(fish.pattern * 30 + min(6, fish.catches) * 10)
    trout[index] = fish
    let size = Int(fish.length.rounded())
    var note = "\(angler) met \(fish.name), a \(size) cm trout with \(fish.markings)."
    if let prior {
      note = "\(angler) recognized \(fish.name) by \(fish.markings)."
      let old = Int(prior.rounded())
      if size > old { note += " From \(old) cm to \(size) cm since their last meeting." }
    }
    note += " \(fish.name) swam free."
    catches += 1
    records.append(
      CatchRecord(
        fish: index, angler: angler, time: time, length: fish.length,
        recognized: prior != nil, note: note))
    if records.count > 24 { records.removeFirst() }
    return note
  }
}

extension World {
  public mutating func angle(_ p: inout Person) {
    guard p.activity == "fishing", p.wait > 0, p.position.distance(p.destination) < 0.01 else {
      return
    }
    if fishery == nil { fishery = Fishery() }
    if p.cast == nil {
      let conditions = weather
      p.cast = fishery!.begin(p, time: time, weather: conditions)
    }
    if let cast = p.cast { noticeSwallow(&p, cast: cast) }
    guard let cast = p.cast, !cast.credited, let index = cast.fish,
      cast.phase(at: time) >= 0.82, fishery!.trout.indices.contains(index)
    else { return }
    let note = fishery!.release(index, angler: p.name, time: time)
    p.cast?.credited = true
    p.remember(note)
    log(note)
  }
}
