import Village

extension Bridge {
  // World routes describe the road centreline. Fit a file of walkers to each
  // side of the arch without changing delivery times or saved destinations.
  static func passage(_ world: World, _ index: Int) -> (
    walker: Person, blend: Double, side: Double, glance: Double
  ) {
    var p = world.people[index]
    let x = p.position.x
    func weight(_ q: Person) -> Double {
      Ground.fade((reach + 1.18 - abs(q.position.x - centre)) / 1.18)
        * Ground.fade(1 - abs(q.position.z) / 0.48)
    }
    let blend = weight(p)
    let direction = p.nextStep.x > x ? 1.0 : -1.0
    guard blend > 0 else { return (p, 0, 0, 0) }
    guard abs(p.nextStep.x - x) > 0.001 else { return (p, blend, -0.29, 0) }
    var glance = 0.0
    var file: [(id: Int, distance: Double, arrival: Double, space: Double)] = []
    for (j, q) in world.people.enumerated() {
      let w = weight(q)
      guard w > 0 else { continue }
      let dx = (q.nextStep.x - q.position.x) * direction
      let distance = (q.position.x - centre) * direction
      if dx < -0.001 {
        let ahead = (q.position.x - x) * direction
        glance = max(glance, w * Ground.fade(1 - abs(ahead - 0.44) / 0.86))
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
          p.position.x += advance * direction
          let cycle = (p.gaitCycle ?? 0) + advance / (2 * p.stepLength)
          p.gaitCycle = cycle - cycle.rounded(.down)
          break
        }
        rank -= group.count
      }
    }
    return (p, blend, direction * 0.29, glance * blend)
  }
}
