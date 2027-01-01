import Foundation

/// A fair-weather circuit down the brook, a rest on the outer pier post,
/// then a climb back into the wooded valley. The saved landscape seed and
/// clock reconstruct a visit without consuming the council's random stream.
public struct SwallowVisit: Equatable {
  public let started, elapsed, bend: Double
  public let shelf: Bool
  public var perched: Bool { elapsed >= 7 && elapsed < 20 }
}

public struct SwallowSighting: Codable, Equatable {
  public let observer: String
  public internal(set) var listener: String?
  public let time: Double
  public var note: String {
    "Day \(1 + Int(time / 1200)) · \(observer) shared the pier with a swallow. It sat on the last post beside the fishing line."
  }
}

extension World {
  public var swallowVisit: SwallowVisit? {
    let clock = time.truncatingRemainder(dividingBy: 4800)
    guard clock >= 74 && clock < 2400 else { return nil }
    let slot = Int(time / 120)
    let seed = Double((landscapeSeed ?? 0) % 997)
    let phase = seed * 0.71 + Double(slot) * 14.13
    let start = Double(slot * 120) + 31 + 27 * sin(phase)
    let elapsed = time - start
    guard start >= time - clock + 74, (0..<28).contains(elapsed) else { return nil }
    var forecast = self
    for offset in [0.0, 14, 28] {
      forecast.time = start + offset
      if forecast.weather.drizzle > 0.14 { return nil }
    }
    let ledge = projects.first(where: { $0.isBoathouse })?.shelf
    let alternate = slot % 3 != 0 && (ledge?.fitted ?? .infinity) < start
    return SwallowVisit(started: start, elapsed: elapsed, bend: cos(phase * 2.1), shelf: alternate)
  }

  mutating func noticeSwallow(_ angler: inout Person, cast: FishingCast) {
    guard angler.position.distance(Point(-3.308, 5.59)) < 1.7,
      let visit = swallowVisit, !visit.shelf, visit.perched, visit.elapsed > 8,
      (0.18...0.60).contains(cast.phase(at: time))
    else { return }
    var notes = fishery?.swallows ?? []
    guard !notes.contains(where: { $0.observer == angler.name && Int($0.time / 4800) == year })
    else { return }
    let note = SwallowSighting(observer: angler.name, time: time)
    notes.append(note)
    fishery?.swallows = Array(notes.suffix(10))
    angler.remember(note.note)
  }
}

extension World {
  func swallowTalk(_ a: Person, _ b: Person) -> Conversation? {
    for (speaker, listener) in [(a, b), (b, a)] {
      guard
        let sighting = fishery?.swallows?.last(where: {
          $0.observer == speaker.name && $0.listener == nil && time - $0.time < 1200
        })
      else { continue }
      return Conversation(
        first: speaker.name, second: listener.name, started: time,
        opening: "A swallow sat on the last post while I fished.",
        reply: season == .autumn || season == .winter
          ? "I’ll look for it when the swallows come back in spring."
          : "I’ll look for it next time I take my rod.", swallow: sighting, preferences: [])
    }
    return nil
  }

  mutating func shareSwallow(_ chat: Conversation, _ sighting: SwallowSighting, _ friend: Int) {
    guard let index = fishery?.swallows?.firstIndex(of: sighting) else { return }
    fishery?.swallows?[index].listener = chat.second
    let story =
      "\(chat.first) told \(chat.second) about the swallow on the last post of the fishing pier."
    people[friend].remember(story)
    record(
      "Pond", "A visitor on the pier", story + "\n“" + chat.reply + "”", [chat.first, chat.second])
  }

  public func swallowContext(_ person: Person) -> String? {
    guard
      let note = fishery?.swallows?.last(where: {
        $0.listener == person.name && time - $0.time < 1200
      })
    else { return nil }
    if season == .autumn || season == .winter {
      return "\(note.observer) told you about the swallow at the pier. Watch for its return next spring."
    }
    return
      "\(note.observer) told you about a swallow on the last pier post. If you go fishing you might spot it in fair weather."
  }
}
