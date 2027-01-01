import SceneKit

/// World-space colour lets the stream hold a low bank of haze between trees.
/// The normal scene fog still responds to camera distance, rain and snow.
private struct WoodedValley {
  typealias RGB = SIMD3<Float>
  var points = [SCNVector3]()
  var colours = [SIMD4<Float>]()
  var triangles = [Int32]()
  let mist = RGB(0.047, 0.152, 0.304)

  @discardableResult
  mutating func vertex(_ x: Double, _ y: Double, _ z: Double, _ pigment: RGB) -> Int32 {
    let axis = 6.1 + 0.93 * sin(z * 1.17)
    let valley = exp(-pow((x - axis) / 3.16, 2))
    let air = Ground.fade((-z - 9.6) / 10.1)
    let ceiling = 2.24 + 0.38 * cos(x * 1.39 + z) + 3.18 * air
    let pooled = Ground.fade((ceiling + 1.8 - y) / 3.3)
    // Stagger the tree line in depth. Keep the closest crowns dark
    // against a veil that rises through the feet of the taller firs.
    let shoulder = Ground.fade((-z - 10.7) / 2.85)
    let haze = Float(air * 0.22 + shoulder * 0.14 + (0.035 + valley * 0.29) * pooled)
    colours.append(SIMD4<Float>(pigment + (mist - pigment) * haze, 1))
    points.append(SCNVector3(x, y, z))
    return Int32(points.count - 1)
  }

  func geometry() -> SCNGeometry {
    let paint = SCNGeometrySource(
      data: colours.withUnsafeBytes { Data($0) }, semantic: .color,
      vectorCount: colours.count, usesFloatComponents: true, componentsPerVector: 4,
      bytesPerComponent: 4, dataOffset: 0, dataStride: MemoryLayout<SIMD4<Float>>.stride)
    return SCNGeometry(
      sources: [.init(vertices: points), paint],
      elements: [SCNGeometryElement(indices: triangles, primitiveType: .triangles)])
  }
}

extension Landscape {
  func ridges() {
    let saved = seed
    defer { seed = saved }
    var forest = WoodedValley()
    typealias RGB = WoodedValley.RGB

    // Rounded crowns along the two far slopes. Each has a warm shoulder,
    // a scalloped edge and a darker underside that disappears into the hill.
    func crown(_ x: Double, _ y: Double, _ z: Double, _ r: Double, _ tint: RGB) {
      let top = forest.vertex(x - r * 0.18, y + r * 0.82, z, tint * 1.16)
      let base = forest.vertex(x, y - r * 0.93, z, tint * 0.72)
      for i in 0..<9 {
        let a = Double(i) * 2 * Double.pi / 9
        let span = r * (0.83 + 0.24 * rand())
        let dx = cos(a) * span
        let dz = sin(a) * span
        let value = Float(1.02 - 0.13 * cos(a) + 0.08 * rand())
        let u = forest.vertex(
          x + dx * 0.68, y + r * (0.38 + rand() * 0.3), z + dz * 0.68, tint * value)
        let v = forest.vertex(x + dx, y - r * rand() * 0.32, z + dz, tint * (value - 0.18))
        let next = i == 8 ? base + 1 : u + 2
        forest.triangles += [top, u, next, u, next, v, v, next, next + 1, v, next + 1, base]
      }

      // Roughen the large, near crowns with small overlapping lobes.
      // Anchor the pattern to the tree, preserving the forest random stream.
      guard z > -10, abs(x) < 13, r > 0.36 else { return }
      let phase = x * 4.8 + z * 7.7
      for i in 0..<9 {
        let a = Double(i) * 0.47 - 0.31 + 0.13 * cos(phase)
        let scallop = sin(phase + 9.3 * a)
        let size = r * (0.23 + 0.07 * scallop)
        let cx = x + cos(a) * r * (0.82 + 0.09 * scallop)
        let cy = y + sin(a) * r * (0.69 - 0.07 * scallop)
        let cz = z + r * (0.46 + 0.17 * sin(phase * 2 + a * 7))
        let light = tint * Float(1.02 + 0.18 * sin(a) - 0.11 * cos(a) + 0.17 * scallop)
        let cap = forest.vertex(cx, cy + size * 0.88, cz, light * 1.18)
        let underside = forest.vertex(cx, cy - size, cz, light * 0.56)
        for j in 0..<6 {
          let b = Double(j) * .pi / 3 + phase
          let v = forest.vertex(cx + cos(b) * size, cy + size * 0.17 * sin(4 * b),
            cz + size * sin(b), light * Float(0.91 - 0.18 * cos(b)))
          let next = j == 5 ? underside + 1 : v + 1
          forest.triangles += [cap, v, next, underside, next, v]
        }
      }
    }
    // Small trees straddle the lip of each ridge. The uneven whorls break
    // up the skyline even where the tops are only a few pixels across.
    func sapling(_ x: Double, _ y: Double, _ z: Double, _ h: Double, _ tint: RGB) {
      let lean = (rand() - 0.5) * h * 0.14
      let top = forest.vertex(x + lean, y + h, z, tint)
      var previous = top
      for row in 1...4 {
        let t = Double(row) * 0.25
        let axis = x + (1 - t) * lean
        let level = y + (1 - t) * h
        let mid = forest.vertex(axis, level, z + h * t * 0.13, tint * 0.86)
        for side in [-1.0, 1.0] {
          let span = h * (0.066 + 0.18 * t) * (0.76 + 0.53 * rand())
          let edge = forest.vertex(axis + side * span, level + 0.09 * h * rand(), z, tint)
          let tip = forest.vertex(axis + side * span * 0.71, level - 0.082 * h, z, tint * 0.72)
          forest.triangles += [previous, mid, edge, mid, edge, tip]
        }
        previous = mid
      }
    }

    for layer in 0...1 {
      let far = layer == 1
      let tone = far ? RGB(0.059, 0.161, 0.287) : RGB(0.012, 0.062, 0.125)
      let start = forest.points.count
      for i in -74...74 {
        let x = Double(i) * 0.3
        let gap = exp(-pow((x - (far ? 5.7 : 7.2)) / (far ? 4.8 : 3.1), 2))
        let z = (far ? -18.4 : -15.2) + 0.54 * cos(x * 0.66)
        let shoulder = far ? 7.32 + 0.46 * sin(x * 0.54) : 6.62 + 0.54 * cos(x * 0.74)
        let y = shoulder - gap * (far ? 0.92 : 1.94) + 0.16 * sin(x * 2.18)
          + 0.12 * sin(x * 4.13 + z) + 0.09 * cos(x * 6.6)
        let lip = forest.vertex(x, y - 0.21, z, tone)
        let foot = forest.vertex(x, -1.4, z, tone * 0.67)
        if i > -74 {
          forest.triangles += [lip - 2, lip - 1, lip, lip, lip - 1, foot]
        }
      }
      for i in -73...73 {
        let x = Double(i) * 0.3
        let p = forest.points[start + (i + 74) * 2]
        let r = 0.29 + rand() * 0.36
        let tint = tone * Float(0.63 + 0.49 * rand())
        crown(x, p.y, p.z + 0.034, r, tint)
        crown(x + 0.13, p.y - 0.21, p.z + 0.4, r * 0.72, tint)
        if abs(x) < 15 {
          let height = r * (0.83 + rand() * 0.54)
          sapling(x, p.y + 0.11, p.z + 0.15, height, tint * 0.9)
          sapling(x - 0.13, p.y + 0.09, p.z + 0.36, height * 0.76, tint * 0.84)
        }
      }
    }

    // Boughs carry their weight outwards, dipping near the trunk and
    // lifting at the tips. A folded fringe gives each a broken lower edge
    // and a sunlit shoulder. All three depths share a single draw.
    func fir(_ x: Double, _ z: Double, _ height: Double, _ radius: Double, _ tint: RGB) {
      let tilt = (rand() - 0.5) * 0.33
      let phase = rand() * 6.28
      let detailed = abs(x - 6.1) < 4.9 && z > -14.2 && height > 3.6
      let tiers = detailed ? 22 : 12
      let step = height * 0.86 / Double(tiers)
      let top = forest.vertex(x + tilt, height, z, tint)
      let left = forest.vertex(x - 0.1 * radius, 0, z, tint * 0.48)
      let right = forest.vertex(x + 0.1 * radius, 0, z, tint * 0.54)
      forest.triangles += [top, left, right]
      for tier in 0..<tiers {
        let u = Double(tier) / Double(tiers)
        let y = height - (Double(tier) + 0.09 + rand() * 0.42) * step
        let spread = radius * pow(0.014 + u, 0.72) * (0.93 + 0.35 * rand())
        let axis = x + tilt * (1 - u)
        let start = forest.vertex(axis, y, z, tint * 1.23)
        let under = forest.vertex(axis, y - step * 1.49, z, tint * 0.66)
        for j in 0..<5 {
          let angle = Double(j) * 1.256637 + phase + Double(tier) * 2.4
            + 0.28 * cos(Double(tier * 7 + j * 3) + phase)
          let extent = spread * (0.74 + 0.57 * rand())
          let drop = step * (0.19 + 0.53 * rand()) + extent * (0.13 + 0.29 * rand())
          let dx = cos(angle), dz = sin(angle)
          let hue = tint * Float(1.19 - 0.25 * dx + 0.26 * rand())
          let width = min(step * 0.57, extent * 0.39)
          func sprig(_ along: Double, _ side: Double, _ dy: Double, _ light: Float) -> Int32 {
            let distance = extent * along
            let sag = drop * along * (2.33 - 1.33 * along)
            return forest.vertex(axis + dx * distance - dz * width * side,
              y - sag + dy * width, z + dz * distance + dx * width * side, hue * light)
          }
          let ridge = sprig(0.55, 0, 0.54, 1.18)
          let tip = sprig(1.04, 0, 0.56, 1.1)
          for side in [-1.0, 1.0] {
            let inner = sprig(0.41, side * 0.94, -0.61, 0.66)
            let fork = sprig(0.57 + rand() * 0.16, side * 1.22, 0.12, 1.09)
            let fringe = sprig(0.76, side * 0.85, -0.46 - rand() * 0.53, 0.67)
            let outer = sprig(0.89, side * 0.47, -0.11, 0.92)
            forest.triangles += [start, ridge, inner, start, inner, under,
              ridge, inner, fork, ridge, fork, fringe, ridge, fringe, outer, ridge, outer, tip]
            // Short sprays hang off the lower side of each leader. Vary the
            // fringe within a whorl so distant boughs never form regular steps.
            if detailed && y > 2.05 && abs(dx) > 0.32 {
              for k in 0..<4 {
                let a = Double(k) * 0.176 + 0.25
                let curl = sin(57.0 * a + 9.0 * angle + side * 2.8)
                let length = 0.8 + 0.31 * curl
                let joint = sprig(a, 0.35 * side, -0.14, 0.94)
                let elbow = sprig(a + 0.075, side * length, 0.31 * curl, 1.19)
                let end = sprig(a + 0.167, side * (length + 0.52), -0.23 + curl * 0.71, 0.91)
                let fringeTip = sprig(a + 0.10, side * (length + 0.12), -1.17 + 0.26 * curl, 0.57)
                forest.triangles += [joint, elbow, fringeTip, elbow, end, fringeTip]
              }
            }
          }
        }
      }
    }
    for layer in 0...1 {
      let far = layer == 1
      for i in -22...22 {
        let x = Double(i) + 0.79 * rand()
        let z = (far ? -12.45 : -9.8) - rand() * 1.44
        let gap = exp(-pow((x - (far ? 7.7 : 6.4)) / 3.22, 2))
        let rise = 0.62 * sin(x * 0.86 + Double(layer) * 2.4)
        let height = (far ? 5.43 : 3.86) + rise + 1.26 * rand() - 2.02 * gap
        let tone = far ? RGB(0.006, 0.035, 0.066) : RGB(0.004, 0.026, 0.043)
        fir(x, z, height, height * (0.105 + rand() * 0.075), tone * Float(0.68 + 0.5 * rand()))
      }
    }
    for j in 0..<23 {
      let x = 1.3 + Double(j) * 0.49
      let y = 4.72 + 1.09 * cos(x * 0.51) + 1.28 * rand()
      fir(x, -14.11 + rand(), y, 0.41 + rand() * 0.48, RGB(0.008, 0.047, 0.113))
    }
    // Keep the two strongest silhouettes to either side of the chimney smoke.
    fir(3.27, -11.4, 6.57, 1.44, RGB(0.003, 0.021, 0.044))
    fir(5.18, -11.68, 5.57, 1.23, RGB(0.005, 0.034, 0.068))
    fir(9.61, -10.76, 5.61, 1.03, RGB(0.005, 0.028, 0.044))

    // Stepped firs frame the ravine without hiding the upper cascade.
    fir(6.52, -12.21, 4.67, 0.96, RGB(0.004, 0.028, 0.052))
    fir(7.43, -11.97, 4.19, 0.87, RGB(0.005, 0.034, 0.064))
    fir(8.38, -11.6, 5.06, 1.12, RGB(0.004, 0.027, 0.046))

    // Dapple the lower slopes in front of the fir trunks.
    for i in 0..<74 {
      let x = Double(i) * 0.24 - 3.0
      let z = -9.4 + rand() * 0.82
      let valley = exp(-pow((x - 6.30) / 2.35, 2))
      let y = 3.48 + 0.31 * sin(x * 1.73) - 1.18 * valley
      if abs(x - Ground.channel(z)) < 1.38 { continue }
      let tint = RGB(0.008, 0.044, 0.075) * Float(0.72 + 0.48 * rand())
      let r = 0.39 + 0.32 * rand()
      crown(x, y, z, r, tint)
      for n in 0..<6 {
        let a = Double(n) * 2.39996
        let spread = r * (0.44 + 0.41 * rand())
        crown(x + spread * sin(a), y + spread * cos(a), z + r * 0.66,
              r * (0.31 + rand() * 0.24), tint * Float(0.84 + 0.53 * rand()))
      }
      crown(x + 0.14, y + 0.23, z + 0.21, 0.33 + 0.24 * rand(), tint * 1.16)
    }
    // From the ladder we look across the eastern spur instead of up
    // the valley. Fold the tree line around the pond down to the water.
    for side in [-1.0, 1.0] {
      var last: (Int32, Int32)?
      for i in 0...84 {
        let z = -16 + Double(i) * 0.57
        let x = side * (16.4 + 0.53 * sin(z * 0.71))
        let h = 1.68 + 0.55 * sin(z * 1.15) + rand() * 0.6
        let moss = RGB(0.014, 0.045, 0.037)
        let base = forest.vertex(x - side * 5.25, -0.61, z, moss * 0.49)
        let crest = forest.vertex(x, h, z, moss)
        if let (a, b) = last { forest.triangles += [a, b, crest, a, crest, base] }
        last = (base, crest)
        let canopy = RGB(0.013, 0.046, 0.053) * Float(0.71 + rand() * 0.43)
        crown(x, h + 0.17, z, 0.89 + 0.53 * rand(), canopy)
        crown(x - side * 0.93, h * 0.52, z, 0.66 + 0.39 * rand(), canopy * 0.89)
        if i % 2 == 0 { fir(x + side * 1.48, z, h + 1.4 + rand() * 2.5, 0.93, canopy) }
      }
    }
    // Close the far end beyond the most distant pond camera. The skiff
    // turns back here and sees a wooded cove instead of the edge of the water.
    var ridge: (Int32, Int32)?
    for i in 0...66 {
      let x = Double(i) * 0.52 - 17
      let z = 28.6 + 0.76 * sin(x * 0.65) + rand() * 0.43
      let h = 1.55 + 0.63 * cos(x * 0.53) + rand() * 0.69
      let tone = RGB(0.012, 0.05, 0.064) * Float(0.85 + rand() * 0.42)
      let foot = forest.vertex(x, -0.64, z - 3, tone * 0.54)
      let lip = forest.vertex(x, h, z, tone)
      if let (a,b) = ridge { forest.triangles += [a,b,lip,a,lip,foot] }
      ridge = (foot, lip)
      crown(x, h, z, 0.87 + rand() * 0.68, tone)
      crown(x, h * 0.48, z - 1.13, 0.49 + rand() * 0.56, tone * 0.73)
      if i % 2 == 1 {
        fir(x, z + 1.38, h + 1.37 + rand() * 2.18, 0.84, tone * 0.85)
      }
    }
    if preview {
      precondition(forest.triangles.count % 3 == 0)
      precondition(forest.triangles.allSatisfy { $0 >= 0 && $0 < forest.points.count })
      print("Woodland triangles", forest.triangles.count / 3)
    }
    let geo = forest.geometry()
    let node = root.add(0, 0, 0, geo)
    node.castsShadow = false
    geo.firstMaterial?.lightingModel = .constant
    geo.firstMaterial?.isDoubleSided = true
    geo.firstMaterial?.shaderModifiers = [
      .fragment: """
      #pragma body
      float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
      float2 q=p.xy+float2(0.32,0.47)*p.z;
      // Break the wash into small dabs instead of striping the crowns.
      float2 wash=float2(29.0,34.0)*q+1.83*sin(14.2*q.yx+3.1*p.z);
      float stipple=sin(wash.x)*cos(wash.y)+0.57*sin(wash.y*1.8+q.x*47.1);
      float contrast=1.0-smoothstep(8.4,14.2,-p.z);
      float dab=smoothstep(0.48,1.39,stipple);
      _output.color.rgb*=1.0+contrast*(0.07*stipple+0.27*dab-0.045);
      """
    ]
  }
}
