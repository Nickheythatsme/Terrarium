import Foundation

// Physical placement on the arch is separate from progress along the route.
// A saved step lets a queue open gradually even when the leader turns away.
public struct BridgeStep: Codable {
  public static let centre = 4.6, reach = 1.64
  public let x, side, blend, glance: Double

  static func fade(_ x: Double) -> Double {
    let f = min(1, max(0, x))
    return f * f * (3 - 2 * f)
  }

  func applied(to p: Person) -> Person {
    var result = p
    let dx = p.nextStep.x - p.position.x
    if abs(dx) > 0.001 {
      let advance = (x - p.position.x) * (dx > 0 ? 1.0 : -1.0)
      let cycle = (p.gaitCycle ?? 0) + advance / (2 * p.stepLength)
      result.gaitCycle = cycle - cycle.rounded(.down)
    }
    result.position.x = x
    return result
  }

  // World routes describe the road centreline. Fit a file of walkers to each
  // side of the arch without changing delivery times or saved destinations.
  static func target(_ world: World, _ index: Int) -> BridgeStep? {
    let p = world.people[index]
    let x = p.position.x
    func weight(_ q: Person) -> Double {
      fade((reach + 1.18 - abs(q.position.x - centre)) / 1.18)
        * fade(1 - abs(q.position.z) / 0.48)
    }
    let blend = weight(p)
    let direction = p.nextStep.x > x ? 1.0 : -1.0
    guard blend > 0 else { return nil }
    guard abs(p.nextStep.x - x) > 0.001 else {
      // Keep the arrival side as the walker turns onto a path off the arch.
      var side = p.bridgeStep?.side ?? (p.position.z > 0 ? 0.29 : -0.29)
      // Wait by the opposite kerb when a neighbour is coming through.
      // Start stepping aside before they reach the end of their stride.
      var nearest = p.position.distance(p.destination) < 0.001 ? 1.18 : 0.0
      for (j, q) in world.people.enumerated() where j != index {
        let dx = q.nextStep.x - q.position.x
        let gap = abs(q.position.x - x)
        if abs(dx) > 0.001 && abs(q.position.z) < 0.1 && gap < nearest {
          nearest = gap
          side = dx > 0 ? -0.29 : 0.29
        }
      }
      return BridgeStep(x: x, side: side, blend: blend, glance: 0)
    }
    var goal = x
    var glance = 0.0
    var file: [(id: Int, distance: Double, arrival: Double, space: Double)] = []
    for (j, q) in world.people.enumerated() {
      let w = weight(q)
      guard w > 0 else { continue }
      let dx = (q.nextStep.x - q.position.x) * direction
      let distance = (q.position.x - centre) * direction
      if dx < -0.001 {
        let ahead = (q.position.x - x) * direction
        glance = max(glance, w * fade(1 - abs(ahead - 0.44) / 0.86))
      } else if dx > 0.001 {
        // Time to the crown gives stable priority even when a faster
        // neighbour catches a carrier. Ease in clearances on the approaches.
        let long =
          q.carrying && (q.load == "timber" || q.load == "blue hull planks" || q.timber != nil)
        file.append((j, distance, -distance / (q.carrying ? 0.64 : 0.92), w * (long ? 0.83 : 0.32)))
      }
    }
    if file.count > 1 {
      file.sort { $0.arrival == $1.arrival ? $0.id < $1.id : $0.arrival > $1.arrival }
      // Subtract the cumulative clearance, then pool adjacent walkers whose
      // positions are out of order. Each group shares the displacement.
      var groups: [(mean: Double, count: Int)] = []
      var offset = 0.0
      var own = 0.0
      var rank = 0
      for (i, entry) in file.enumerated() {
        offset += entry.space
        if entry.id == index {
          own = offset
          rank = i
        }
        var mean = entry.distance - offset
        var count = 1
        while let last = groups.last, last.mean > mean {
          groups.removeLast()
          mean =
            (last.mean * Double(last.count) + mean * Double(count)) / Double(count + last.count)
          count += last.count
        }
        groups.append((mean, count))
        offset += entry.space
      }
      for group in groups {
        if rank < group.count {
          let shift = (group.mean + own - (x - centre) * direction) * blend
          // A short trip can end on the bridge itself. Never move beyond
          // the next turning point, which would reverse the rig's heading.
          let advance = min(shift, 0.75 * abs(p.nextStep.x - x))
          goal += advance * direction
          // When a leader turns off the road, some of their share of the
          // spacing cannot fit ahead of them. Leave it behind them instead.
          for entry in file where entry.distance > (x - centre) * direction {
            let stop = world.people[entry.id].nextStep.x
            if (stop - goal) * direction < 0.55 {
              goal = stop - direction * 0.55
            }
          }
          break
        }
        rank -= group.count
      }
    }
    return BridgeStep(x: goal, side: direction * 0.29, blend: blend, glance: glance * blend)
  }
}

extension World {
  mutating func advanceBridgeSteps(_ dt: Double) {
    let prior = people.map { $0.bridgeStep }
    for i in people.indices {
      let p = people[i]
      guard let goal = BridgeStep.target(self, i) else {
        if p.bridgeStep != nil { people[i].bridgeStep = nil }
        continue
      }
      let previous =
        p.bridgeStep ?? BridgeStep(x: p.position.x, side: goal.side, blend: 0, glance: 0)
      // Clearing a long load can free more than a whole stride in one tick.
      // Limit the catch-up speed in village seconds, independent of frame rate.
      var side = goal.side
      // Someone merging into a file waits for shoulder clearance before
      // stepping across. Use the previous tick for both walkers.
      if abs(previous.side - side) > 0.01 {
        for j in people.indices where j != i {
          guard let other = prior[j], other.blend > 0.75,
            abs(other.side - side) < 0.1, abs(other.x - previous.x) < 0.54
          else { continue }
          side = previous.side
          break
        }
      }
      let distance = hypot(goal.x - previous.x, side - previous.side)
      let fraction = distance > 0 ? min(1, dt * 1.22 / distance) : 1
      people[i].bridgeStep = BridgeStep(
        x: previous.x + (goal.x - previous.x) * fraction,
        side: previous.side + (side - previous.side) * fraction,
        blend: goal.blend, glance: goal.glance)
    }
  }
}

extension Person {
  public var bridgeWalker: Person { bridgeStep?.applied(to: self) ?? self }
}
