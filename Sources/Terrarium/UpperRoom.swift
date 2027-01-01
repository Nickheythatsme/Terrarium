import SceneKit
import Village

extension Node {
  /// Each group is fitted only after the corresponding load is installed.
  func upperRoom(_ site: Project) {
    guard let job = site.addition else { return }
    let room = add(0, 1.82, 1.63)
    room.name = job.room.rawValue
    func stage(_ index: Int) -> Node {
      let part = room.add(0, 0, 0)
      part.name = job.steps[index]
      return part
    }
    let count = job.loads.count
    guard count > 0 else { return }
    let half = job.width / 2
    let oak = "714631"
    let dark = "482E26"
    let pine = "B87C4A"
    let sill = stage(0)
    for sign in [-1.0, 1] {
      let x = sign * (half - 0.08)
      sill.box(x, -0.12, -0.15, 0.12, 0.15, 1.45, oak)
      sill.box(x, -0.39, -0.13, 0.11, 0.105, 0.89, dark).eulerAngles.x = -0.62
    }
    sill.box(0, -0.12, 0.46, job.width + 0.08, 0.13, 0.109, dark)
    guard count > 1 else { return }
    let floor = stage(1)
    for j in 0..<8 {
      floor.box(
        0, -0.033, Double(j) * 0.145 - 0.544, job.width + 0.06, 0.065, 0.14,
        j % 3 == 0 ? "996139" : pine)
    }
    guard count > 2 else { return }
    let frame = stage(2)
    let run = half + 0.14
    let pitch = atan(0.55 / run)
    let length = hypot(0.55, run)
    for sign in [-1.0, 1] {
      let x = sign * (half - 0.052)
      for z in [-0.45, 0.414] {
        frame.box(x, 0.52, z, 0.102, 1.11, 0.105, oak)
        frame.box(x - sign * 0.14, 0.89, z, 0.074, 0.419, 0.071, pine).eulerAngles.z = sign * 0.77
        frame.box(sign * run / 2, 1.291, z, length, 0.103, 0.09, dark).eulerAngles.z = -sign * pitch
      }
      frame.box(x, 1.034, 0, 0.115, 0.126, 1.25, dark)
      frame.box(x, 0.29, 0, 0.07, 0.061, 0.93, pine)
    }
    if let plan = site.loftGlass {
      // Rehang the original oak ring from the new header, clear of the rail.
      let pane = frame.add(0, 0.754, 0.502)
      pane.name = "Loft glazing"
      pane.loftGlass(plan, radius: 0.217)
      for x in [-0.14, 0.14] {
        frame.box(x, 0.993, 0.502, 0.028, 0.17, 0.026, "B88047")
      }
    }
    frame.box(0, 1.062, 0.419, job.width, 0.098, 0.11, oak)
    frame.box(-0.19, 0.32, 0.49, job.width - 0.38, 0.064, 0.088, pine)
    for j in 0...6 {
      frame.box(
        -half + 0.05 + Double(j) * (job.width - 0.46) / 6, 0.15, 0.49, 0.049, 0.324, 0.051, oak)
    }
    guard count > 3 else { return }
    let roof = stage(3)
    for sign in [-1.0, 1] {
      let rake = roof.add(sign * run / 2, 1.356, 0)
      rake.eulerAngles.z = -sign * pitch
      let slates = rake.add(0, 0, -0.054)
      slates.eulerAngles.y = sign * Double.pi / 2
      slates.scale.z = length / 1.72
      slates.box(0, 0, 0, 1.434, 0.078, 1.73, dark)
      slates.tiles(width: 1.436, tint: job.design.tint, style: job.design.roof)
      rake.box(0, 0, 0.695, length + 0.035, 0.119, 0.09, oak)
      rake.box(0, 0.027, 0.743, length, 0.033, 0.016, pine)
    }
    roof.ridge(1.54, 1.676, job.design.tint, alongZ: true)
    for i in -5...5 {
      let h = 0.51 - abs(Double(i)) * 0.089
      roof.box(
        Double(i) * half / 5.5, 1.109 + h / 2, 0.41, half / 5.5 - 0.004, h, 0.075,
        i % 2 == 0 ? "97593A" : oak)
    }
    if job.room.glazed {
      guard count > 4 else { return }
      let bay = stage(4)
      for sign in [-1.0, 1] {
        let x = sign * (half - 0.038)
        for col in -1...1 {
          for y in [0.48, 0.803] {
            bay.box(x, y, Double(col) * 0.255, 0.033, 0.289, 0.228, "FFD487").opacity = 0.57
          }
        }
        for z in [-0.14, 0.115] { bay.box(x, 0.63, z, 0.055, 0.75, 0.032, oak) }
        bay.box(x, 0.64, 0, 0.055, 0.032, 0.858, oak)
      }
    }
    guard count >= job.supplies.count - 1 else { return }
    let ladder = stage(job.supplies.count - 2)
    let dx = site.ladderOffset
    let foot = site.ladder
    let ground = Ground.height(foot.x, foot.z)
    let drop = site.isBoathouse ? 1.64 : 1.82 + (position.y - ground + 0.075) / scale.y
    let rungs = max(9, Int(drop / 0.19))
    let overhang = max(0, dx - half + 0.21)
    ladder.box(dx - overhang / 2, -0.058, 0.4, 0.425 + overhang, 0.097, 0.34, oak)
    if overhang > 0 {
      ladder.box(
        half + overhang / 2, -0.183, 0.4, hypot(overhang, 0.175) + 0.11, 0.075, 0.092, dark
      ).eulerAngles.z = atan(0.175 / overhang)
    }
    for s in [-1.0, 1] {
      ladder.box(dx + s * 0.144, -drop / 2 + 0.074, 0.575, 0.041, drop + 0.19, 0.045, pine)
      for j in 0...2 {
        ladder.box(dx + s * 0.144, 0.026 * Double(j), 0.575, 0.063, 0.021, 0.062, "DDB882")
      }
    }
    for i in 1..<rungs {
      ladder.box(dx, -Double(i) * drop / Double(rungs), 0.576, 0.308, 0.04, 0.043, "C9925C")
    }
    guard job.finished != nil else { return }
    let finish = stage(job.supplies.count - 1)
    let desk = finish.add(-half + 0.225, 0.368, 0.223)
    desk.box(0, 0, 0, 0.38, 0.06, 0.312, pine)
    desk.box(0, -0.18, 0, 0.118, 0.37, 0.126, dark)
    switch job.room {
    case .tea: desk.add(0, 0.106, 0).cargo("tea set")
    case .lights, .watch: desk.add(0, 0.158, 0).cargo("lanterns")
    case .glass, .seed: desk.add(0, 0.1, 0).cargo(job.room == .seed ? "seeds" : "flowers")
    case .reading:
      for i in 0..<5 {
        desk.box(
          Double(i) * 0.059 - 0.12, 0.14, 0, 0.052, 0.196 + 0.024 * sin(Double(i)), 0.167,
          ["743729", "617676", "CC9458", "566347", "AA5839"][i])
      }
    case .sail:
      desk.add(0, 0.05, 0).cargo("rope")
      for j in 0..<7 {
        finish.box(
          -half + 0.25, 0.61 + Double(j) * 0.047, 0.01, 0.31 - Double(j) * 0.041, 0.055, 0.044,
          "F2DDB1")
      }
    case .carving:
      desk.ball(0, 0.134, 0, 0.126, 0.092, 0.063, pine)
      desk.ball(0.088, 0.238, 0, 0.064, 0.068, 0.06, pine)
      desk.ball(0.156, 0.223, 0, 0.044, 0.022, 0.027, "F1A147")
    }
    switch job.design.eaves {
    case .lanterns:
      finish.add(0, 1.266, 0.542).cargo("lanterns")
      finish.haze(0, 1.266, 0.69, 0.985, "FF9334", 0.44)
    case .carved:
      for x in -3...3 {
        finish.box(Double(x) * 0.135, 1.076, 0.478, 0.068, 0.068, 0.031, "D5A363").eulerAngles.z =
          0.785
      }
    case .flowering:
      finish.box(-0.205, 0.224, 0.585, job.width - 0.53, 0.139, 0.147, oak)
      for i in 0..<16 {
        let x = Double(i) / 15 * (job.width - 0.58) - half + 0.085
        finish.ball(x, 0.327, 0.605, 0.084, 0.067, 0.071, "50713E")
        finish.ball(
          x, 0.347 + 0.05 * sin(Double(i)), 0.67, 0.044, 0.045, 0.036,
          i % 3 == 0 ? "FBD693" : "D77A89")
      }
    }
  }
}
