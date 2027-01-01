import AppKit
import SceneKit
import Village

extension Node {
  /// The joiner supplies the entire sash with the door timber. The glazier
  /// brings the lights and lead cames in a separate delivery. Each pass
  /// uses the same local coordinates, including the angled oriel returns.
  func frontWindow(_ plan: FrontPlan, glass: Bool) {
    let assembly = Node()
    func finish(_ hex: String, lit: String? = nil, wood: Bool = true) -> SCNMaterial {
      let material = SCNMaterial()
      let pigment = color(hex)
      material.diffuse.contents = pigment
      material.lightingModel = .lambert
      if let lit {
        material.emission.contents = color(lit)
        material.hearthGlass()
      } else {
        material.emission.contents = pigment.blended(withFraction: wood ? 0.79 : 0.68, of: .black)
        if wood { material.grain() }
      }
      return material
    }
    let shadow = finish("39231E")
    let frame = finish("71452C")
    let paint = finish(plan.paint)
    let ribbon = finish(plan.accent)
    let honey = finish("FFCA78", lit: "F09239")
    let straw = finish("FFE1A0", lit: "FFB558")
    let lead = finish("503830", wood: false)
    let brass = finish("DCA35B", wood: false)

    @discardableResult
    func bar(
      _ parent: Node, _ x: Double, _ y: Double, _ z: Double,
      _ w: Double, _ h: Double, _ depth: Double, _ material: SCNMaterial
    ) -> Node {
      let piece = parent.box(x, y, z, w, h, depth, "75402B")
      piece.geometry?.firstMaterial = material
      return piece
    }

    // Three concentric half discs form the bent oak head, the putty rebate,
    // and the fanlight. Leave the wall above the curve exposed.
    func halfDisc(_ radius: Double, _ z: Double, _ depth: Double, _ material: SCNMaterial) {
      let path = NSBezierPath()
      path.move(to: NSPoint(x: radius, y: 0))
      for i in 1...28 {
        let angle = Double(i) * .pi / 28
        path.line(to: NSPoint(x: radius * cos(angle), y: radius * sin(angle)))
      }
      path.close()
      let mould = SCNShape(path: path, extrusionDepth: depth)
      mould.chamferRadius = min(0.006, depth * 0.25)
      mould.firstMaterial = material
      let piece = Node(geometry: mould)
      piece.position = SCNVector3(0, 0.014, z)
      assembly.addChildNode(piece)
    }

    func jewel(_ x: Double, _ y: Double, _ z: Double, size: Double) {
      for (offset, scale, tint) in [(0.0, 1.0, brass), (0.009, 0.76, ribbon)] {
        bar(assembly, x, y, z + offset, size * scale, size * scale, 0.013, tint)
          .eulerAngles.z = .pi / 4
      }
    }

    switch plan.window {
    case .oriel:
      // The sill and cornice have a solid core behind the three sloping
      // faces so that the bay is closed even from the side of the path.
      if !glass {
        bar(assembly, 0, 0, 0.016, 0.864, 0.752, 0.032, shadow)
        for sign in [-1.0, 1] {
          bar(assembly, 0, sign * 0.369, 0.118, 0.46, 0.068, 0.227, frame)
          for side in [-1.0, 1] {
            bar(assembly, side * 0.316, sign * 0.368, 0.048, 0.173, 0.056, 0.091, frame)
          }
          bar(assembly, sign * 0.224, -0.397, 0.119, 0.064, 0.061, 0.224, paint)
            .eulerAngles.x = -0.17
        }
      }
      for face in -1...1 {
        let side = Double(face)
        let width = face == 0 ? 0.448 : hypot(0.19, 0.198)
        let sash = assembly.add(0.319 * side, 0, face == 0 ? 0.235 : 0.136)
        sash.eulerAngles.y = side * atan2(0.198, 0.19)
        if glass {
          for row in -1...1 {
            for i in 0..<(face == 0 ? 2 : 1) {
              let x = face == 0 ? (Double(i) - 0.5) * 0.204 : 0
              let size = face == 0 ? 0.191 : width - 0.035
              bar(
                sash, x, Double(row) * 0.22, 0.003, size, 0.205, 0.018,
                row == -1 || face != 0 ? honey : straw)
            }
          }
          if face == 0 { jewel(0, 0.11, 0.264, size: 0.076) }
        } else {
          bar(sash, 0, 0, -0.018, width, 0.69, 0.032, shadow)
          for sign in [-1.0, 1] {
            bar(sash, 0, sign * 0.11, 0.009, width, 0.022, 0.029, frame)
            bar(sash, 0, sign * 0.354, 0.002, width + 0.016, 0.059, 0.069, paint)
            bar(sash, 0, sign * 0.39, 0.008, width + 0.022, 0.025, 0.081, frame)
            bar(sash, 0, sign * 0.364, 0.038, width, 0.011, 0.009, ribbon)
            if face != 0 {
              bar(sash, sign * width / 2, 0, 0.001, 0.049, 0.689, 0.049, frame)
            }
          }
          if face == 0 { bar(sash, 0, 0, 0.01, 0.027, 0.67, 0.032, frame) }
        }
        for piece in sash.childNodes {
          let pose = sash.simdTransform * piece.simdTransform
          assembly.addChildNode(piece)
          piece.simdTransform = pose
        }
        sash.removeFromParentNode()
      }
    case .diamond:
      if glass {
        bar(assembly, 0, 0, 0.063, 0.726, 0.676, 0.022, straw)
        // Clip each lead strip against the inner edges of the painted frame.
        let slope = 1.24
        for sign in [-1.0, 1] {
          for i in -3...3 {
            let intercept = Double(i) * 0.248
            let left = max(-0.36, (-0.334 - intercept) / slope)
            let right = min(0.36, (0.334 - intercept) / slope)
            let x = (left + right) / 2
            let span = (right - left) * hypot(1, slope)
            bar(assembly, x, sign * (slope * x + intercept), 0.083, span, 0.014, 0.014, lead)
              .eulerAngles.z = sign * atan(slope)
          }
        }
        for i in -1...1 { jewel(0.20 * Double(i), 0, 0.096, size: i == 0 ? 0.084 : 0.047) }
      } else {
        bar(assembly, 0, 0, 0.028, 0.868, 0.795, 0.056, shadow)
        for side in [-1.0, 1] {
          bar(assembly, side * 0.395, 0, 0.069, 0.079, 0.77, 0.079, paint)
          bar(assembly, side * 0.378, 0, 0.111, 0.014, 0.70, 0.014, ribbon)
          bar(assembly, 0, side * 0.367, 0.075, 0.902, 0.072, 0.097, frame)
          bar(assembly, 0, side * 0.405, 0.084, 0.96, 0.037, 0.164, paint)
          for y in [-0.285, 0.285] {
            assembly.ball(side * 0.409, y, 0.106, 0.017, 0.017, 0.012, "DCA35B")
              .geometry?.firstMaterial = brass
          }
        }
      }
    case .arched:
      if glass {
        halfDisc(0.338, 0.118, 0.016, straw)
        for i in 1...5 {
          let a = Double(i) * .pi / 6
          bar(
            assembly, 0.167 * cos(a), 0.014 + 0.167 * sin(a), 0.134,
            0.336, 0.016, 0.018, lead
          ).eulerAngles.z = a
        }
        for i in -1...1 {
          bar(assembly, Double(i) * 0.23, -0.174, 0.072, 0.218, 0.319, 0.021, honey)
        }
        jewel(0, 0.014, 0.148, size: 0.087)
      } else {
        bar(assembly, 0, -0.195, 0.029, 0.871, 0.418, 0.058, shadow)
        halfDisc(0.427, 0.046, 0.088, frame)
        halfDisc(0.388, 0.072, 0.058, paint)
        halfDisc(0.348, 0.096, 0.023, shadow)
        for side in [-1.0, 1] {
          bar(assembly, side * 0.385, -0.177, 0.055, 0.097, 0.382, 0.11, frame)
          bar(assembly, side * 0.363, -0.17, 0.113, 0.042, 0.357, 0.025, paint)
          bar(assembly, side * 0.115, -0.172, 0.086, 0.026, 0.35, 0.046, frame)
        }
        bar(assembly, 0, 0.006, 0.093, 0.925, 0.045, 0.082, frame)
        bar(assembly, 0, -0.37, 0.084, 0.957, 0.073, 0.164, paint)
        bar(assembly, 0, -0.365, 0.168, 0.912, 0.016, 0.011, ribbon)
      }
    }
    addChildNode(assembly.flattenedClone())
  }
}
