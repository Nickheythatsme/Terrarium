import SceneKit

/// World-space colour lets the stream hold a low bank of haze between trees.
/// The normal scene fog still responds to camera distance, rain and snow.
private struct WoodedValley {
  typealias RGB = SIMD3<Float>
  var points = [SCNVector3]()
  var colours = [SIMD4<Float>]()
  var triangles = [Int32]()
  let mist = RGB(0.115, 0.258, 0.423)

  @discardableResult
  mutating func vertex(_ x: Double, _ y: Double, _ z: Double, _ pigment: RGB) -> Int32 {
    let axis = 6.1 + 0.93 * sin(z * 1.17)
    let valley = exp(-pow((x - axis) / 3.16, 2))
    let air = Ground.fade((-z - 9.6) / 10.1)
    let ceiling = 2.24 + 0.38 * cos(x * 1.39 + z) + 3.18 * air
    let pooled = Ground.fade((ceiling + 1.8 - y) / 3.3)
    let haze = Float(air * 0.38 + (0.043 + valley * 0.48) * pooled)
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
    }
    for layer in 0...1 {
      let far = layer == 1
      let tone = far ? RGB(0.059, 0.161, 0.287) : RGB(0.012, 0.062, 0.125)
      let start = forest.points.count
      for i in -74...74 {
        let x = Double(i) * 0.3
        let gap = exp(-pow((x - (far ? 5.7 : 7.2)) / (far ? 4.8 : 3.1), 2))
        let z = (far ? -18.4 : -15.2) + 0.54 * cos(x * 0.66)
        let shoulder = far ? 7.36 + 0.56 * sin(x * 0.54) : 6.62 + 0.69 * cos(x * 0.74)
        let y = shoulder - gap * (far ? 0.92 : 1.94) + 0.16 * sin(x * 2.18)
        let lip = forest.vertex(x, y - 0.21, z, tone)
        let foot = forest.vertex(x, -1.4, z, tone * 0.67)
        if i > -74 {
          forest.triangles += [lip - 2, lip - 1, lip, lip, lip - 1, foot]
        }
      }
      for i in -73...73 {
        let x = Double(i) * 0.3
        let p = forest.points[start + (i + 74) * 2]
        let r = 0.36 + rand() * 0.43
        let tint = tone * Float(0.63 + 0.49 * rand())
        crown(x, p.y, p.z + 0.034, r, tint)
        crown(x + 0.13, p.y - 0.21, p.z + 0.4, r * 0.72, tint)
      }
    }

    // Fir spires frame the brook. Staggered skirts of branches hide the
    // central leader, with a few uneven sprays hanging beyond each tier.
    func fir(_ x: Double, _ z: Double, _ height: Double, _ radius: Double, _ tint: RGB) {
      let tilt = (rand() - 0.5) * 0.41
      let phase = rand() * 6.28
      for tier in 0..<11 {
        let u = Double(tier) / 11
        let y = height * (1 - u * 0.85)
        let spread = radius * pow(0.055 + u, 0.68) * (0.88 + 0.27 * rand())
        let axis = x + tilt * (1 - u)
        let tip = forest.vertex(axis, y, z, tint * 1.22)
        let low = y - height * (0.087 + 0.019 * rand())
        for j in 0..<8 {
          let angle = Double(j) * Double.pi / 4 + phase + 7.5 * u
          let extent = spread * (0.78 + 0.52 * rand())
          let hue = tint * Float(1.08 - 0.2 * cos(angle) + 0.21 * rand())
          let h = low + spread * (0.24 * rand() - 0.12)
          let a = forest.vertex(
            axis + cos(angle - 0.60) * spread * 0.74, h + 0.082,
            z + sin(angle - 0.60) * spread * 0.74, hue * 0.7)
          let b = forest.vertex(
            axis + cos(angle) * extent, h, z + sin(angle) * extent, hue)
          let c = forest.vertex(
            axis + cos(angle + 0.59) * spread * 0.74, h + 0.058,
            z + sin(angle + 0.59) * spread * 0.74, hue * 0.83)
          forest.triangles += [tip, a, b, tip, b, c]
          for sign in [-1.0, 1] {
            let d = angle + 0.27 * sign
            let reach = extent * (0.87 + 0.38 * rand())
            let end = forest.vertex(
              axis + cos(d) * reach, h - rand() * 0.13, z + sin(d) * reach, hue)
            forest.triangles += [sign < 0 ? a : c, b, end]
            // A hanging spray breaks up the long straight edges of each tier.
            let ax = axis + cos(d) * reach
            let az = z + sin(d) * reach
            let spray = forest.vertex(ax + sign * 0.04, h - 0.18, az, hue * 0.61)
            let tuft = forest.vertex(ax - 0.07, h + 0.08, az, hue * 0.80)
            forest.triangles += [b, spray, tuft, tuft, spray, end]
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
    fir(4.14, -11.4, 6.54, 0.99, RGB(0.004, 0.022, 0.040))
    fir(9.61, -10.76, 5.61, 0.82, RGB(0.005, 0.028, 0.044))

    let geo = forest.geometry()
    let node = root.add(0, 0, 0, geo)
    node.castsShadow = false
    geo.firstMaterial?.lightingModel = .constant
    geo.firstMaterial?.isDoubleSided = true
  }
}
