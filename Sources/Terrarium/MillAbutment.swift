import SceneKit

extension SCNNode {
  /// The return wall ties the west bank to the bearing pier. Use wheel coordinates
  /// for the plan, pond coordinates for the height of the damp line.
  func millAbutment() {
    let wall = add(Mill.x, 0, Mill.z)
    wall.eulerAngles.y = Mill.yaw
    wall.name = "Mill machinery"
    var stone = WheelMesh()
    var oak = WheelMesh()
    let slate = ["968B78", "827C73", "A49B87", "8A8071", "8D8985", "958574"]
    let heights = [-0.49, -0.22, 0.09, 0.33, 0.62, 0.86, 1.13, 1.36, 1.54]

    // Thick, battered courses get narrower toward the oak cap. On alternate
    // courses one long stone keys the inner corner into the return.
    for row in 0..<(heights.count - 1) {
      let low = heights[row]
      let high = heights[row + 1]
      let y = (low + high) / 2
      let height = high - low
      let flare = (1.54 - y) * 0.054
      let outer = -2.82 - flare
      let inner = -1.51 + flare * 0.42
      let key = Double(row) * 2.413
      let count = row == 7 ? 2 : 3 + row % 2
      let front = 0.51 + flare
      var a = outer
      for j in 1...count {
        let phase = Double(j) * 4.61 + key
        let u = j == count ? 1 : (Double(j) + 0.185 * sin(phase)) / Double(count)
        let b = outer + (inner - outer) * u
        let back = j == count && row % 2 == 0 ? -0.53 : -0.108
        let face = front + 0.023 * sin(phase * 1.78)
        stone.board(
          y, (face + back) / 2, b - a - 0.009, height - 0.009,
          face - back, slate[(row * 5 + j) % slate.count],
          lean: 0.034 * sin(phase), offset: (a + b) / 2)
        a = b
      }
      if row % 2 == 1 {
        stone.board(
          y, -0.316, 0.42, height - 0.01, 0.403, slate[row % slate.count],
          offset: inner - 0.21)
      }
      // Recessed mortar behind the joints keeps light from leaking through.
      stone.board(
        y, 0.182, inner - outer - 0.14, height + 0.003, 0.539, "544F42",
        offset: (inner + outer) / 2)
    }

    let blocks = SCNNode(geometry: stone.geometry())
    let surface = blocks.geometry!.firstMaterial!
    surface.granite()
    surface.shaderModifiers?[.geometry] = """
      #pragma body
      float3 p = _geometry.position.xyz;
      float chip = sin(p.x * 28.4 + p.y * 9.1) * cos(p.z * 27.3 - 14.6 * p.y);
      _geometry.position.x += 0.009 * chip;
      _geometry.position.z += 0.019 * chip;
      _geometry.position.y += 0.012 * sin(7.9 * p.x + p.z * 3.1);
      """
    wall.addChildNode(blocks)

    // A scarfed tie behind the wheel clears the buckets by a hand's breadth.
    oak.board(1.608, 0.16, 1.46, 0.134, 0.824, "855638", offset: -2.165)
    oak.board(1.597, -0.46, 0.21, 0.156, 1.007, "795039", offset: -1.724)
    oak.board(1.456, -0.74, 1.58, 0.201, 0.225, "75503B", offset: -1.018)
    oak.board(0.85, -0.724, 0.157, 1.07, 0.212, "855338", offset: -1.674)
    oak.board(1.084, -0.724, 0.897, 0.125, 0.163, "905B37", lean: 0.79, offset: -1.352)
    for x in [-2.664, -1.683] {
      oak.board(1.607, 0.163, 0.088, 0.148, 0.842, "524438", offset: x)
      oak.board(1.575, 0.59, 0.081, 0.193, 0.032, "423A33", offset: x)
      oak.board(1.538, 0.612, 0.031, 0.035, 0.018, "BC9564", offset: x)
    }
    wall.addChildNode(SCNNode(geometry: oak.geometry()))

    // Self-seeded strands root in the open joints and spill over the wall cap.
    var runners = EdgeLeaves()
    for (x, h, bend, phase) in [
      (-2.71, 1.21, 0.12, 0.37), (-2.52, 0.71, -0.21, 4.17),
      (-2.39, 0.98, 0.15, 1.82), (-2.15, 0.57, -0.14, 2.1),
      (-1.95, 0.49, 0.16, 2.44), (-1.76, 0.83, -0.029, 4.92),
    ] {
      runners.shoot(-x, 0, h, bend, phase: phase)
    }
    let ivy = SCNNode(geometry: runners.geometry("80923D"))
    ivy.position = SCNVector3(0, 1.682, 0.57)
    ivy.eulerAngles.z = .pi
    wall.addChildNode(ivy)
  }
}
