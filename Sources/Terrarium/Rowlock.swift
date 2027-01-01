import SceneKit

extension SCNNode {
  func rowlock(_ sign: Double, tint: String) {
    let pivot = add(sign * 0.427, 0.302, 0.05)
    pivot.name = sign < 0 ? "port" : "starboard"
    // Only the lathed mesh is mirrored. Keep the grip at -sign * 0.24
    // in pivot space for the rower's hands and the folded position.
    let work = SCNNode()
    func metal(_ paint: String) -> SCNMaterial {
      let m = SCNMaterial()
      m.lightingModel = .blinn
      m.diffuse.contents = color(paint)
      m.specular.contents = color("E7C185")
      m.emission.contents = color(paint)
      m.emission.intensity = 0.12
      return m
    }
    let bronze = metal("775138")
    let brass = metal("D6974B")
    let hide = metal("79452E")
    hide.specular.contents = color("462B22")
    let ash = SCNMaterial()
    ash.diffuse.contents = color("D09A5C")
    ash.grain()
    let paint = SCNMaterial()
    paint.diffuse.contents = color(tint)
    paint.emission.contents = color(tint)
    paint.emission.intensity = 0.24

    // Each station specifies distance along the loom, thickness and half width.
    // The neck blends into a broad blade with a raised central spine.
    func sweep(_ profile: [(Double, Double, Double)], _ material: SCNMaterial) {
      let count = 16
      var vertices = [SCNVector3]()
      var normals = [SCNVector3]()
      var indices = [Int32]()
      var uv = [CGPoint]()
      for (j, station) in profile.enumerated() {
        let (x, h, w) = station
        for k in 0..<count {
          let a = Double(k) * 2 * .pi / Double(count)
          vertices.append(SCNVector3(x, h * cos(a), w * sin(a)))
          let normal = atan2(h * sin(a), w * cos(a))
          normals.append(SCNVector3(0, cos(normal), sin(normal)))
          uv.append(CGPoint(x: x, y: cos(a) * 0.5 + 0.5))
          if j > 0 {
            let i = Int32(j * count + k)
            let n = Int32(j * count + (k + 1) % count)
            let stride = Int32(count)
            indices += [i - stride, n - stride, i, n - stride, n, i]
          }
        }
      }
      let piece = SCNGeometry(
        sources: [
          .init(vertices: vertices), .init(normals: normals),
          .init(textureCoordinates: uv),
        ], elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
      piece.firstMaterial = material
      work.addChildNode(SCNNode(geometry: piece))
    }
    sweep(
      [
        (-0.355, 0, 0), (-0.353, 0.022, 0.022), (-0.343, 0.026, 0.026), (-0.333, 0.019, 0.019),
        (-0.154, 0.019, 0.019), (-0.133, 0.024, 0.024), (0.09, 0.023, 0.023),
        (0.54, 0.018, 0.018), (0.696, 0.018, 0.022), (0.753, 0.017, 0.044),
        (0.834, 0.015, 0.067), (0.968, 0.012, 0.088),
      ], ash)
    sweep([(0.968, 0.012, 0.088), (1.007, 0.011, 0.09)], paint)
    sweep([(1.007, 0.011, 0.09), (1.016, 0.011, 0.091)], ash)
    sweep([(1.016, 0.011, 0.091), (1.027, 0.011, 0.092)], paint)
    sweep(
      [
        (1.027, 0.011, 0.092), (1.146, 0.01, 0.092), (1.186, 0.008, 0.086),
        (1.203, 0.006, 0.065), (1.207, 0, 0),
      ], ash)
    func ring(_ x: Double, _ r: Double, _ d: Double, _ m: SCNMaterial) {
      let bead = SCNTorus(ringRadius: r, pipeRadius: d)
      bead.ringSegmentCount = 16
      bead.pipeSegmentCount = 6
      bead.firstMaterial = m
      let node = SCNNode(geometry: bead)
      node.position.x = x
      node.eulerAngles.z = .pi / 2
      work.addChildNode(node)
    }
    for i in 0..<17 { ring(-0.328 + Double(i) * 0.01, 0.018, 0.0056, hide) }
    ring(-0.158, 0.021, 0.003, brass)
    sweep(
      [
        (-0.062, 0.023, 0.023), (-0.057, 0.027, 0.027), (0.057, 0.027, 0.027),
        (0.062, 0.023, 0.023),
      ], hide)
    for side in [-1.0, 1] {
      ring(side * 0.057, 0.027, 0.003, brass)
      ring(side * 0.009, 0.036, 0.008, bronze)
    }
    ring(0, 0.038, 0.005, brass)
    let oar = work.flattenedClone()
    if sign < 0 { oar.eulerAngles.y = .pi }
    pivot.addChildNode(oar)

    // The bronze collar swivels with the oar above a fixed gunwale socket.
    let socket = SCNCylinder(radius: 0.036, height: 0.029)
    socket.radialSegmentCount = 16
    socket.firstMaterial = bronze
    let foot = SCNNode(geometry: socket)
    foot.position = SCNVector3(sign * 0.427, 0.257, 0.05)
    addChildNode(foot)
    let rim = SCNTorus(ringRadius: 0.035, pipeRadius: 0.005)
    rim.ringSegmentCount = 16
    rim.pipeSegmentCount = 6
    rim.firstMaterial = brass
    foot.addChildNode(SCNNode(geometry: rim))
  }
}
