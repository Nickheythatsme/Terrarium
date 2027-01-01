import SceneKit

// The mill's axle, spill, droplets and surface turbulence share one local frame.
enum Mill {
  static let x = -6.53, y = 1.072, z = 1.98, yaw = -0.36
  static func toPond(_ u: Double, _ v: Double, _ w: Double) -> SCNVector3 {
    SCNVector3(x + u * cos(yaw) + w * sin(yaw), y + v, z - u * sin(yaw) + w * cos(yaw))
  }
  static let impact = toPond(1.37, -1.302, 0)
}

extension Landscape {
  func installWheel() {
    let axle = root.add(Mill.x, Mill.y, Mill.z)
    axle.eulerAngles.y = Mill.yaw
    var rim = WheelMesh()
    let oak = ["815236", "86573B", "784A32", "86543A"]
    let iron = "443C39"
    axle.add(0, 0, -0.97, SCNCylinder(radius: 0.147, height: 2.03), "573424").eulerAngles.x =
      Double.pi / 2
    let millBase = axle.add(0, -Mill.y, -2.15)
    let masonry = Node()
    let blocks = ["796F60", "81766A", "94826F", "7B7869"]
    for row in 0..<8 {
      let n = 3 + row % 2
      let width = 1.68 / Double(n)
      for j in 0..<n {
        let block = masonry.box(
          (Double(j) + 0.5) * width - 0.84, Double(row) * 0.196 - 0.21, 0, width - 0.009, 0.186,
          1.04, blocks[(row * 3 + j) % 4])
        block.eulerAngles.y = 0.013 * sin(Double(row + j) * 3.45)
        block.geometry?.firstMaterial?.granite()
      }
    }
    millBase.addChildNode(masonry.flattenedClone())
    millBase.box(0, 1.29, 0, 1.8, 0.122, 1.13, "795032")
    millBase.box(0, 1.419, 0, 1.72, 0.168, 1.045, "76503D")
    millBase.climber(0.719, 0.547, height: 1.41)
    // A paired cheek and triangular struts carry the axle back to the stone sill.
    for side in [-1.0, 1] {
      axle.box(side * 0.36, 0, -1.18, 0.158, 0.2, 1.12, "5D402C")
      axle.box(side * 0.36, -0.325, -1.18, 0.148, 0.148, 1.06, "744933").eulerAngles.x = -0.53
    }
    axle.box(0, -0.19, -0.74, 1.05, 0.18, 0.22, "724A2B")
    rim.pin(0, 0, 0.268, 0.886, "744C34")
    rim.pin(0, 0.45, 0.21, 0.064, iron)
    rim.pin(0, 0.51, 0.153, 0.091, "90603D")
    rim.pin(0, 0.568, 0.079, 0.044, "433631")
    for i in 0..<24 {
      rim.angle = Double(i) * Double.pi / 12
      let timber = oak[i % 4]
      rim.board(1.199, 0, 0.081, 0.275, 0.754, timber, lean: 0.19)
      rim.board(1.329, 0, 0.091, 0.032, 0.767, "AA7A50")
      for s in [-1.0, 1] {
        rim.board(1.162, s * 0.353, 0.304, 0.205, 0.094, oak[(i + 1) % 4])
        rim.board(1.248, s * 0.395, 0.329, 0.024, 0.037, "B08056")
        rim.board(1.069, s * 0.397, 0.282, 0.029, 0.036, "4F301E")
        if i % 3 == 0 {
          rim.board(0.66, s * 0.248, 0.141, 0.936, 0.123, timber)
          rim.board(0.677, s * 0.311, 0.018, 0.763, 0.014, "A26E4C", offset: -0.042)
          rim.board(1.152, s * 0.413, 0.094, 0.183, 0.024, iron)
        }
      }
      for h in [1.118, 1.205] { rim.pin(h, 0.433, 0.021, 0.026, "B09A7B") }
    }
    let geometry = rim.geometry()
    if preview {
      precondition(geometry.elements.count == 1 && geometry.boundingSphere.radius > 1.32)
      print("Wheel triangles", geometry.elements[0].primitiveCount)
    }
    wheel.geometry = geometry
    axle.addChildNode(wheel)
  }

  func fishingPier() {
    let wharf = Node()
    let woods = ["956040", "AC754A", "94674D", "B48059", "93664C"]
    for i in 0..<29 {
      let x = -4 + 0.016 * sin(Double(i) * 1.81)
      let z = 0.80 + Double(i) * 0.16
      let width = 1.44 + 0.058 * cos(Double(i) * 1.97)
      let plank = wharf.box(x, 0.06, z, width, 0.142, 0.152, woods[(i * 3 + i / 7) % 5])
      plank.eulerAngles.y = 0.007 * sin(Double(i))
      if z > 3.4 {
        let spill = max(0, 1 - abs(z - 4.49))
        plank.geometry?.firstMaterial?.emission.contents = color("B06929").blended(
          withFraction: 1 - spill * 0.61, of: .black)
      }
      for s in [-1.0, 1] {
        wharf.ball(x + s * 0.535, 0.131, z, 0.018, 0.006, 0.018, "513528")
      }
    }
    for s in [-1.0, 1] {
      let x = -4 + s * 0.637
      wharf.box(x, -0.057, 3.04, 0.13, 0.179, 4.74, "5E4031")
      for z in [1.7, 3.3, 5.16] {
        let h = 0.417 + 0.061 * cos(z * 5 + s)
        wharf.add(x, h - 0.57, z, SCNCylinder(radius: 0.098, height: 1.14), "694532")
        wharf.add(x, h, z, SCNCylinder(radius: 0.091, height: 0.017), "C58F58")
        for j in 1...3 {
          wharf.add(
            x, h + 0.009, z, SCNTorus(ringRadius: 0.023 * Double(j), pipeRadius: 0.003), "946843")
          if z > 3.2 {
            wharf.add(
              x, h - 0.035 * Double(j) - 0.029, z, SCNTorus(ringRadius: 0.10, pipeRadius: 0.019),
              "BC9063")
          }
        }
      }
    }
    let edge = wharf.add(-4.627, 0.145, 4.4)
    edge.add(0, 0.094, 0, SCNCylinder(radius: 0.158, height: 0.191), "5A3625")
    edge.add(0, 0.199, 0, SCNCylinder(radius: 0.189, height: 0.032), "A06D3E")
    lantern(-4.627, 0.546, 4.4)
    let basket = wharf.add(-4.519, 0.135, 4.037)
    for i in 0..<14 {
      let a = Double(i) * Double.pi / 7
      let slat = basket.box(0.128 * sin(a), 0.126, 0.128 * cos(a), 0.057, 0.25, 0.026, woods[i % 5])
      slat.eulerAngles.y = a
    }
    for h in [0.034, 0.202, 0.25] {
      basket.add(0, h, 0, SCNTorus(ringRadius: 0.132, pipeRadius: 0.012), "DEB37E")
    }
    basket.add(0, 0.246, 0, SCNTorus(ringRadius: 0.132, pipeRadius: 0.011), "815433").eulerAngles
      .x = 1.47
    root.addChildNode(wharf.flattenedClone())
  }

  /// Narrow, broken sheets peel away from the paddles. Each strip
  /// accelerates into the tailrace and gets finer towards the foam.
  func spillway() {
    let start = Mill.toPond(0.99, 0.724, 0)
    let flow = root.add(start.x, start.y, start.z)
    flow.eulerAngles.y = Mill.yaw
    var points = [SCNVector3]()
    var triangles = [Int32]()
    for i in 0..<27 {
      let k = Double(i)
      let base = Int32(points.count)
      let width = 0.017 + 0.028 * (1 + sin(k * 5.11))
      for j in 0...20 {
        let t = Double(j) / 20
        let x = 0.79 * t - 0.41 * t * t + 0.043 * sin(k * 5.7) + 0.024 * cos(7 * t + k * 8)
        let y = -2.035 * (0.36 * t + 0.64 * t * t) - 0.09 * sin(k * 1.9) * (1 - t)
        let z = (k - 13) * 0.024 + 0.042 * sin(k * 2.65) * t
        for sign in [-1.0, 1] {
          points.append(SCNVector3(x + sign * width * (1.1 - 0.39 * t), y, z + sign * width))
        }
        if j > 0 {
          let start = base + Int32((j - 1) * 2)
          triangles += [0, 2, 1, 1, 2, 3].map { start + Int32($0) }
        }
      }
    }
    let sheets = SCNGeometry(
      sources: [.init(vertices: points)],
      elements: [SCNGeometryElement(indices: triangles, primitiveType: .triangles)])
    let stream = flow.add(0, 0, 0, sheets, "C8E6EC")
    stream.categoryBitMask = 2
    stream.castsShadow = false
    let mat = sheets.firstMaterial!
    mat.isDoubleSided = true
    mat.lightingModel = .constant
    mat.blendMode = .alpha
    mat.transparency = 0.82
    mat.writesToDepthBuffer = false
    mat.shaderModifiers = [
      .fragment: """
      #pragma arguments
      float clockTime;
      #pragma transparent
      #pragma body
      float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
      float f=sqrt(max(0.015,2.26-p.y));
      float bands=sin(f*26.0-clockTime*24.0+p.z*52.0)+0.48*sin(f*63.0-clockTime*54.0+p.x*28.0);
      float wet=0.54+0.59*smoothstep(0.1,1.36,bands);
      _output.color.rgb=float3(0.39,0.66,0.85)*(0.84+0.22*bands);
      _output.color.a=wet*smoothstep(0.0,0.28,1.84-p.y)*(0.84+0.16*sin(f*9.0-clockTime*4.08));
      """
    ]
    spill = mat
  }
}
