import SceneKit
import Village

extension Villager {
  func footwear(_ p: Person, knee: Node, ankle: Node, side: Double) {
    let hide: String
    let fold: String
    switch p.name {
    case "Kit": (hide, fold) = ("603C2E", "916544")
    case "Elowen": (hide, fold) = ("824629", "AB7142")
    case "Bram": (hide, fold) = ("683C2D", "865537")
    case "Rose": (hide, fold) = ("763934", "A55739")
    default: (hide, fold) = ("533635", "805234")
    }

    // Keep the walking and ladder contact plane at -56 mm. The toe curls up
    // past the ball of the foot, leaving the centre of the sole flat.
    let shoe = BootLast.mesh(
      [
        (-56, 60, 27, 93, "281E20"),
        (-54, 68, 27, 100, "322125"),
        (-49, 71, 27, 104, "392528"),
        (-40, 72, 27, 105, "402B27"),
        (-38, 72, 27, 105, "96613D"),
        (-32, 71, 27, 104, "B37648"),
        (-30, 68, 27, 101, "603C2C"),
        (-27, 67, 27, 100, hide),
        (-12, 68, 27, 100, hide),
        (2, 67, 27, 97, hide),
        (16, 64, 24, 89, hide),
        (22, 62, 19, 81, fold),
        (26, 61, 15, 75, hide),
        (39, 58, 5, 61, hide),
        (52, 55, 0, 52, "452B26"),
        (60, 42, 0, 38, "382422"),
      ], side: Float(side), stitch: -35)
    ankle.addChildNode(shoe)

    // The folded top follows the shin rather than twisting with the toe.
    // The two overlapping pieces also accommodate the shorter seated pose.
    let cuff = BootLast.mesh(
      [
        (-99, 43, 0, 43, hide),
        (-88, 58, 0, 58, hide),
        (-78, 61, 0, 61, fold),
        (-74, 60, 0, 60, hide),
        (-66, 62, 0, 62, "402B27"),
        (-64, 69, 0, 69, hide),
        (-60, 71, 0, 71, fold),
        (-43, 73, 0, 73, fold),
        (-39, 70, 0, 70, "B07C54"),
        (-38, 61, 0, 61, hide),
      ], side: Float(side), stitch: -55)
    knee.addChildNode(cuff)
  }
}

private enum BootLast {
  typealias V = SIMD3<Float>
  typealias Ring = (y: Float, width: Float, centre: Float, length: Float, tint: String)

  // Loft a series of asymmetric sections in local millimetres. A single
  // vertex-coloured draw per moving piece includes the welt and flax thread.
  static func mesh(_ profile: [Ring], side: Float, stitch: Float) -> Node {
    let sections = 16
    let stride = sections + 1
    let foot = profile[0].centre > 0
    func point(_ ring: Ring, _ j: Int) -> V {
      let angle = Float(j) * 2 * .pi / Float(sections)
      let fore = sin(angle)
      let shift: Float = foot ? -side * max(0, fore) * 5 : 0
      let toe: Float = foot ? max(0, fore - 0.62) * 18 : 0
      let size: Float = foot ? 1 + 0.09 * fore : 1
      return V(
        cos(angle) * ring.width * size + shift, ring.y + toe,
        ring.centre + ring.length * fore) / 1000
    }

    var vertices = [SCNVector3]()
    var normals = [SCNVector3]()
    var coords = [CGPoint]()
    var colors = [SIMD4<Float>]()
    var indices = [Int32]()
    for (i, ring) in profile.enumerated() {
      let tint = color(ring.tint)
      let rgb = V(
        pow(Float(tint.redComponent), 2.2), pow(Float(tint.greenComponent), 2.2),
        pow(Float(tint.blueComponent), 2.2))
      for j in 0...sections {
        let pos = point(ring, j)
        let around = point(ring, j + 1) - point(ring, j - 1)
        let up =
          point(profile[min(profile.count - 1, i + 1)], j)
          - point(profile[max(0, i - 1)], j)
        let n = simd_normalize(simd_cross(up, around))
        let k = Int32(vertices.count)
        vertices.append(SCNVector3(pos))
        normals.append(SCNVector3(n))
        coords.append(CGPoint(x: Double(j) / Double(sections), y: Double(ring.y - stitch)))
        colors.append(SIMD4<Float>(rgb, 1))
        if i > 0 && j > 0 {
          let below = k - Int32(stride)
          indices += [below - 1, k - 1, below, below, k - 1, k]
        }
      }
    }
    // Cap the tread and the hidden end visible when a foot pitches forward.
    for sign: Float in [-1, 1] {
      let source = sign < 0 ? 0 : stride * (profile.count - 1)
      let first = Int32(vertices.count)
      for j in 0..<sections {
        vertices.append(vertices[source + j])
        normals.append(SCNVector3(0, Double(sign), 0))
        coords.append(coords[source + j])
        colors.append(colors[source + j])
        if j >= 2 {
          let k = first + Int32(j)
          indices += sign < 0 ? [first, k - 1, k] : [first, k, k - 1]
        }
      }
    }
    let paint = SCNGeometrySource(
      data: colors.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: colors.count,
      usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0,
      dataStride: MemoryLayout<SIMD4<Float>>.stride)
    let shape = SCNGeometry(
      sources: [
        .init(vertices: vertices), .init(normals: normals), .init(textureCoordinates: coords),
        paint,
      ],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let leather = SCNMaterial()
    leather.lightingModel = .lambert
    leather.diffuse.contents = NSColor.white
    leather.shaderModifiers = [
      .surface: """
      #pragma body
      float2 p = _surface.diffuseTexcoord;
      float stitchMask = smoothstep(0.17,0.28,fract(32.0*p.x)) * (1.0-smoothstep(0.7,0.86,fract(32.0*p.x)));
      stitchMask *= 1.0-smoothstep(0.75,1.65,abs(p.y));
      float grain = sin(p.x*414.69 + 2.0*sin(p.y*0.72)) * cos(0.95*p.y + 1.3*sin(169.64*p.x));
      _surface.diffuse.rgb = mix(_surface.diffuse.rgb*(1.0+0.084*grain),float3(0.63,0.39,0.18),stitchMask);
      _surface.emission.rgb = 0.085*_surface.diffuse.rgb;
      """
    ]
    shape.firstMaterial = leather
    return Node(geometry: shape)
  }
}
