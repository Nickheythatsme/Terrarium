import Foundation

public struct BenchSeat: Codable, Equatable {
  public let side: Double
  public let gift: Keepsake
  public var arrived: Double?
  var recorded = false
  var shared = false
}

public struct BenchVisit: Codable, Equatable {
  public let maker, recipient, visitor: String
  public let day, carved: Int
  public let arrived: Double
  public var companion: String?
  public var story: String {
    let who = companion.map { visitor + " and " + $0 } ?? visitor
    return
      "Day \(day) · \(who) sat by the brook on the bench \(maker) carved for \(recipient) on day \(carved)."
  }
}

extension World {
  public static let benchPoint = Point(5.32, -1.26)
  static let benchAction = "sit by the pond"

  // Only the maker and the friends whose colours are still inlaid know
  // this as a personal retreat. Each reservation keeps its own dedication.
  public var benchGifts: [Keepsake] {
    guard let maker = people.first(where: { $0.name == "Alden" }) else { return [] }
    return Array((maker.life?.made ?? []).suffix(5).filter { $0.item == "carved bench" })
  }

  func benchChoice(_ p: Person) -> BenchSeat? {
    guard p.life?.benchSeat == nil,
      !people.contains(where: { $0.life?.promise?.item == "carved bench" }),
      let gift = benchGifts.last(where: {
        $0.maker == p.name || $0.recipient == p.name
      })
    else { return nil }
    let taken = people.compactMap { $0.life?.benchSeat }
    guard taken.count < 2 else { return nil }
    let side = taken.first.map { -$0.side } ?? (p.name == gift.maker ? -1.0 : 1.0)
    // When Alden joins an earlier recipient, recall that friend's inlay.
    let dedication = p.name == gift.maker ? (taken.first?.gift ?? gift) : gift
    return BenchSeat(side: side, gift: dedication)
  }

  public func benchContext(_ p: Person) -> String? {
    guard let choice = benchChoice(p) else { return nil }
    let other = people.first { $0.life?.benchSeat != nil }
    let company = other.map { $0.name + " has taken the other seat." } ?? "Both seats are free."
    return choice.gift.story + " " + company + " You can choose to sit by the pond. "
      + (p.life?.lastBenchVisit?.story ?? "")
  }

  mutating func takeBench(_ p: inout Person, tired: Bool) -> Bool {
    guard let seat = benchChoice(p) else {
      if p.plan == Self.benchAction { p.plan = nil }
      return false
    }
    let gift = seat.gift
    let other = people.first { $0.life?.benchSeat != nil }
    let last = p.life?.lastBenchVisit
    let first = p.name == gift.recipient && (last?.carved != gift.day || last?.recipient != p.name)
    let willing =
      p.plan == nil && weather.snowfall < 0.35
      && (weather.drizzle < 0.3 || p.name == "Elowen" || p.name == "Kit")
    let join =
      other.map { friend in
        friend.wait > p.position.distance(Self.benchPoint) / 0.92 + 10
          && friend.life?.benchSeat?.shared == false
          && (p.name == gift.maker || p.social || p.closeFriend == friend.name
            || (p.life?.company ?? 0) > 0.45)
      } ?? false
    let ready = time - (last?.arrived ?? -600) > 180
    guard p.plan == Self.benchAction || (willing && ready && (first || tired || join)) else {
      return false
    }
    p.plan = nil
    p.activity = "resting"
    p.destination = Point(Self.benchPoint.x + seat.side * 0.33, Self.benchPoint.z + 0.30)
    p.life?.benchSeat = seat
    p.life?.intention =
      other.map { "Taking the spare seat beside " + $0.name }
      ?? (p.name == gift.maker
        ? "Watching the water from my bench" : "Resting on the bench Alden carved for me")
    p.life?.breaks += 1
    p.wait = tired ? 54 : 38
    return true
  }

  /// A reservation only becomes a memory after five seconds of real use.
  /// Checking both seats together prevents simultaneous arrivals double-counting.
  mutating func rememberBench() {
    var seated = [Int]()
    for i in people.indices {
      guard let seat = people[i].life?.benchSeat, let arrival = seat.arrived,
        time - arrival >= 5
      else { continue }
      if !seat.recorded {
        let gift = seat.gift
        let visit = BenchVisit(
          maker: gift.maker, recipient: gift.recipient,
          visitor: people[i].name, day: day, carved: gift.day, arrived: arrival)
        people[i].life?.benchSeat?.recorded = true
        people[i].life?.lastBenchVisit = visit
        people[i].remember(visit.story)
        benchVisits = Array(((benchVisits ?? []) + [visit]).suffix(32))
      }
      if !seat.shared { seated.append(i) }
    }
    guard seated.count == 2 else { return }
    for i in seated {
      let friend = people[seated[0] == i ? seated[1] : seated[0]].name
      let visitor = people[i].name
      guard var visit = people[i].life?.lastBenchVisit,
        let row = benchVisits?.lastIndex(where: {
          $0.visitor == visitor && $0.arrived == visit.arrived
        })
      else { continue }
      // Replace the solo entry for this very visit when a neighbour joins.
      if people[i].memories.last == visit.story { people[i].memories.removeLast() }
      visit.companion = friend
      benchVisits?[row] = visit
      people[i].life?.benchSeat?.shared = true
      people[i].life?.lastBenchVisit = visit
      people[i].life?.company = 0
      people[i].life?.intention = "Watching the water with " + friend
      people[i].life?.lastChat[friend] = time
      people[i].friends[friend, default: 0] += 1
      people[i].remember(visit.story)
    }
    let a = people[seated[0]]
    let b = people[seated[1]]
    // Ask about a dedication once. On later visits they can just listen to the brook.
    let previous = (benchVisits ?? []).contains {
      $0.visitor == a.name && $0.companion == b.name
        && $0.arrived != a.life?.benchSeat?.arrived && $0.carved == a.life?.benchSeat?.gift.day
    }
    if !previous && min(a.wait, b.wait) > Conversation.duration + 2 {
      let giver = a.name == "Alden" ? a : b
      let friend = a.name == giver.name ? b : a
      let gift = friend.life!.benchSeat!.gift
      let words: (String, String)
      if giver.name == gift.maker && friend.name == gift.recipient {
        if let timber = gift.timber, let cutter = timber.cutter, let stool = timber.stool {
          let who = cutter == giver.name ? "I" : cutter
          words = (
            "Where did you find the wood for this bench?",
            "\(who) cut it from hazel number \(stool + 1), up by the yard."
          )
        } else {
          words = ("Is that my colour in the back?", "I matched it to your coat.")
        }
      } else {
        words = ("Which diamond is yours?", "The one that matches my coat. Alden put it there.")
      }
      let chat = Conversation(
        first: friend.name, second: giver.name, started: time,
        opening: words.0, reply: words.1, preferences: [])
      for i in seated { people[i].life?.conversation = chat }
      record("Friendship", "On the bench by the brook",
        "\(chat.first) asked, “\(chat.opening)”\n\(chat.second) replied, “\(chat.reply)”", [chat.first, chat.second])
    }
    log(
      people[seated[0]].name + " and " + people[seated[1]].name + " shared the bench by the brook.")
  }
}
