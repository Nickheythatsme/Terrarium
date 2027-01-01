import SceneKit

extension Landscape {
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
    let flow = root.add(-5.33, 1.82, 1.72)
    flow.eulerAngles.y = -0.48
    var points = [SCNVector3]()
    var triangles = [Int32]()
    for i in 0..<27 {
      let k = Double(i)
      let base = Int32(points.count)
      let width = 0.004 + 0.014 * (1 + sin(k * 5.11))
      for j in 0...20 {
        let t = Double(j) / 20
        let x = 0.76 * t - 0.23 * t * t + 0.049 * sin(k * 5.7) + 0.036 * cos(7 * t + k * 8)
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
    mat.blendMode = .add
    mat.transparency = 0.65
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
      float wet=0.17+0.56*smoothstep(0.1,1.36,bands);
      _output.color *= wet*smoothstep(0.0,0.38,1.84-p.y);
      """
    ]
    spill = mat
  }
}
