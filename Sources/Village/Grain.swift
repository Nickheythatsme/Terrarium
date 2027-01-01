import Foundation

public enum MillTask: String, Codable, CaseIterable {
  case sow = "sowing wheat"
  case cut = "cutting wheat"
  case haul = "bringing wheat"
  case collect = "collecting flour"
  case deliver = "bringing flour"
  public var cargo: String? {
    switch self {
    case .haul: return "sheaf"
    case .deliver: return "flour"
    default: return nil
    }
  }
}

/// Keep the harvest that supplied each loaf, even after the field is resown.
public struct FlourLot: Codable, Equatable {
  public let year: Int
  public let strip: Int
  public let sower: String?
  public let reaper: String
  public let cutDay: Int
  public let portions: Int
  public var received: Double?
  public var courier: String?
  public var delivered: Int?
  public var story: String {
    let source = sower.map { $0 + " sowed" } ?? "The village began with"
    let crop =
      source + " wheat in row " + String(strip + 1) + ". " + reaper + " cut it on day "
      + String(cutDay) + "."
    guard let courier, let delivered else { return crop }
    return crop + " After milling, " + courier + " brought flour for " + String(portions)
      + " loaves on day " + String(delivered) + "."
  }
}

public struct WheatRow: Codable {
  public let year: Int
  public let sown: Double
  public let sower: String?
  public var cut = false
  public func growth(_ t: Double) -> Double {
    cut ? 0 : min(1, max(0, (t - sown + 120) / 1910))
  }
}

public struct FlourStock: Codable {
  public let source: FlourLot?
  public var left: Int
}

public struct GrainMill: Codable {
  public init(year: Int = 0) {
    rows = (0..<3).map { _ in WheatRow(year: year, sown: Double(year) * 4800 - 340, sower: nil) }
  }
  public static let door = Point(-5.51, -0.13)
  public static let opening = 32
  public static let angularSpeed = 0.17
  public var rows: [WheatRow]
  public var worker: String?
  public var task: MillTask?
  public var row: Int?
  public var section = 0
  public static let sections = 4
  public static func stop(_ row: Int, _ section: Int) -> Point {
    Point(6.106 + Double(row) * 0.218, -0.84 - Double(section) * 0.483)
  }
  public func cut(_ strip: Int, _ part: Int) -> Bool {
    rows[strip].cut || (task == .cut && row == strip && section > part)
  }
  public var firstSharedStarter: String?
  public var waiting: Int { sacks.count - (task == .deliver ? 1 : 0) }
  public var hopper: FlourLot?
  public var sacks = [FlourLot]()
  public var stores = [FlourStock(source: nil, left: opening)]
  public var recent = [FlourLot]()
  public var firstLoaf: Loaf?
  public var delivered = 0
  public var used = 0
  public var flour: Int { stores.reduce(0) { $0 + $1.left } }
  public var inStock: Int { flour + sacks.reduce(0) { $0 + $1.portions } + (hopper?.portions ?? 0) }
  public var cargo: String? { task?.cargo }
  public var status: String {
    if let task, let worker {
      let progress =
        (task == .sow || task == .cut)
        ? " · row " + String((row ?? 0) + 1) + " · " + String(section + 1) + "/4" : ""
      return worker + " is " + task.rawValue + progress
    }
    if let lot = hopper { return "Grinding row " + String(lot.strip + 1) }
    if !sacks.isEmpty { return "Flour ready at the mill" }
    return "The millstones are idle"
  }
  public var history: String {
    var lines = [
      status,
      "Bakery · \(flour) portions left\nMill · \(waiting) sacks waiting\n\(delivered) portions delivered · \(used) used",
    ]
    if let firstSharedStarter { lines.append("From seed to table\n" + firstSharedStarter) }
    if let firstLoaf { lines.append("First loaf from the field\n" + firstLoaf.label) }
    lines += recent.reversed().map(\.story)
    return lines.joined(separator: "\n\n")
  }
  mutating func grind(at time: Double) {
    guard let lot = hopper, let start = lot.received,
      (time - start) * Self.angularSpeed >= 2 * Double.pi
    else { return }
    sacks.append(lot)
    hopper = nil
  }
  mutating func takePortion() -> FlourLot? {
    let lot = stores[0].source
    stores[0].left -= 1
    used += 1
    if stores[0].left == 0 { stores.removeFirst() }
    return lot
  }
}

extension World {
  public func millWork(for p: Person) -> MillTask? {
    guard let mill, mill.worker == nil else { return nil }
    if !mill.sacks.isEmpty && (p.job == "baking" || mill.flour < 12 || p.love == "walking") {
      return .collect
    }
    guard p.job == "gardening" || (mill.flour < 8 && p.job == "baking") else { return nil }
    if season == .spring && mill.inStock < 64 && mill.rows.contains(where: { $0.year < year }) {
      return .sow
    }
    if season == .autumn && time - Double(year) * 4800 >= 2660 && weather.drizzle < 0.2
      && mill.hopper == nil
      && mill.rows.contains(where: { $0.year == year && $0.growth(time) >= 1 })
    {
      return .cut
    }
    return nil
  }
  mutating func beginMillWork(_ p: inout Person) -> Bool {
    guard let task = millWork(for: p), var job = mill, p.plan == nil || p.plan == task.rawValue,
      (p.life?.energy ?? 1) > 0.24, (p.life?.appetite ?? 0) < 0.78
    else { return false }
    job.worker = p.name
    job.task = task
    switch task {
    case .sow, .cut:
      job.row = job.rows.firstIndex {
        task == .sow ? $0.year < year : $0.year == year && $0.growth(time) >= 1
      }
      job.section = 0
      p.destination = GrainMill.stop(job.row!, 0)
      p.wait = task == .sow ? 4 : 5
    case .collect:
      p.destination = GrainMill.door
      p.wait = 4
    default: return false
    }
    p.activity = task.rawValue
    p.plan = nil
    p.life?.intention = "Keeping the bakery supplied through winter"
    mill = job
    return true
  }
  mutating func advanceMillWork(_ p: inout Person) {
    guard var job = mill, let task = job.task else { return }
    defer { mill = job }
    func carry(_ next: MillTask, to point: Point) {
      job.task = next
      p.activity = next.rawValue
      p.carrying = true
      p.load = next.cargo
      p.destination = point
      p.wait = 3
    }
    if task == .sow || task == .cut, let row = job.row, job.section + 1 < GrainMill.sections {
      job.section += 1
      p.destination = GrainMill.stop(row, job.section)
      p.wait = task == .sow ? 4 : 5
      return
    }
    switch task {
    case .sow:
      if let row = job.row {
        job.rows[row] = WheatRow(year: year, sown: time, sower: p.name)
        p.remember("Sowed wheat by the millstream in row " + String(row + 1) + ".")
      }
    case .cut:
      if let row = job.row {
        let planting = job.rows[row]
        job.rows[row].cut = true
        job.hopper = FlourLot(
          year: planting.year, strip: row, sower: planting.sower, reaper: p.name, cutDay: day,
          portions: 14)
        carry(.haul, to: GrainMill.door)
        return
      }
    case .haul:
      job.hopper?.received = time
      p.remember("Left a sheaf at the watermill for the baker.")
    case .collect:
      carry(.deliver, to: Self.places["baking"]!)
      return
    case .deliver:
      var lot = job.sacks.removeFirst()
      lot.courier = p.name
      lot.delivered = day
      job.stores.append(FlourStock(source: lot, left: lot.portions))
      job.delivered += lot.portions
      job.recent = Array((job.recent + [lot]).suffix(6))
      p.remember("Brought flour from " + lot.reaper + "’s harvest to the bakery.")
      log(p.name + " delivered a sack of flour for " + String(lot.portions) + " loaves.")
    }
    p.carrying = false
    p.load = nil
    p.wait = 2
    p.activity = "brushing off the chaff"
    p.life?.practice += 1
    job.worker = nil
    job.task = nil
    job.row = nil
    job.section = 0
  }
}
