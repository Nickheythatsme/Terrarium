import Foundation

public struct Timber: Codable, Equatable {
  public let cutter: String?
  public let stool: Int?
  public let day: Int?

  public var origin: String {
    guard let cutter, let stool, let day else { return "Old yard stock" }
    return "Hazel \(stool + 1) · cut by \(cutter) on day \(day)"
  }
}

public struct Stool: Codable {
  public let point: Point
  public var lastCut: Double?

  public func growth(at time: Double) -> Double {
    guard let lastCut else { return 1 }
    return min(1, max(0, (time - lastCut) / 600))
  }
}

public struct Coppice: Codable {
  public var stools = [
    Point(-9.72, 0.63), Point(-10.45, -0.82), Point(-11.67, 0.35), Point(-11.95, -1.61),
  ].map { Stool(point: $0) }
  public var stock = Array(repeating: Timber(cutter: nil, stool: nil, day: nil), count: 8)
  public init() {}
}

extension World {
  public mutating func reserveTimber(_ p: inout Person) -> Bool {
    if coppice == nil { coppice = Coppice() }
    guard p.timber == nil, !coppice!.stock.isEmpty else { return false }
    p.timber = coppice!.stock.removeFirst()
    return true
  }

  public mutating func returnTimber(_ p: inout Person) {
    guard let piece = p.timber else { return }
    if coppice == nil { coppice = Coppice() }
    coppice!.stock.insert(piece, at: 0)
    p.timber = nil
  }

  mutating func startCut(_ p: inout Person) -> Bool {
    guard let yard = coppice, yard.stock.count <= 4,
      p.job == "woodworking" || p.love == "woodworking",
      !people.contains(where: { $0.cutting != nil }),
      let index = yard.stools.indices.filter({ yard.stools[$0].growth(at: time) >= 1 })
        .min(by: { (yard.stools[$0].lastCut ?? -1) < (yard.stools[$1].lastCut ?? -1) })
    else { return false }
    p.cutting = index
    p.destination = yard.stools[index].point
    p.activity = "cutting hazel"
    p.wait = 6
    return true
  }

  mutating func advanceCut(_ p: inout Person, index: Int) {
    if p.carrying {
      let cut = coppice!.stools[index].lastCut ?? time
      let wood = Timber(cutter: p.name, stool: index, day: 1 + Int(cut / 1200))
      coppice!.stock += Array(repeating: wood, count: 4)
      p.remember("Stacked four lengths from hazel \(index + 1) in the yard.")
      p.cutting = nil
      p.carrying = false
      p.load = nil
      p.activity = "stacking timber"
      p.wait = 3
    } else {
      coppice!.stools[index].lastCut = time
      p.carrying = true
      p.load = "timber"
      p.destination = Self.timber
      p.activity = "bringing hazel to the yard"
      p.wait = 2
    }
  }
}
