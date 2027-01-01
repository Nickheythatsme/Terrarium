import SceneKit
import Village

extension Node {
  func foldedPennant(_ field: String, _ edge: String) {
    for j in 0...2 {
      let fold = box(0, Double(j) * 0.051 - 0.05, 0, 0.32, 0.055, 0.202, j == 1 ? edge : field)
      fold.eulerAngles.y = 0.037 * Double(j)
    }
    for side in [-1.0, 1] {
      box(side * 0.09, 0, 0, 0.024, 0.169, 0.226, "E5C384")
    }
  }

  func landingLine(_ site: Project, raising: Pennant?) {
    guard site.isBoathouse else { return }
    var flags = site.pennants ?? []
    if let raising { flags.append(raising) }
    guard !flags.isEmpty else { return }
    let span = site.width * 0.76
    let rack = add(0, 1.68, 2.24)
    rack.name = "Landing line"
    func sag(_ x: Double) -> Double { 0.13 * (pow(2 * x / span, 2) - 1) }
    for sign in [-1.0, 1] {
      let x = sign * span * 0.5
      rack.box(x, 0, -0.62, 0.072, 0.075, 1.32, "805138")
      rack.box(x, -0.19, -0.64, 0.055, 0.062, 1.15, "AA7449").eulerAngles.x = -0.34
      rack.ball(x, 0, 0.043, 0.067, 0.067, 0.065, "D5A04F")
    }
    // The return line descends to a cleat on the port walkway.
    let cleat = rack.add(-span / 2, -1.13, 0.29)
    cleat.box(0, -0.185, 0, 0.078, 0.45, 0.075, "794832")
    cleat.box(0, 0, 0, 0.19, 0.045, 0.045, "DAAD6E")
    for dx in [-0.022, 0.022] {
      rack.box(-span / 2 + dx, -0.56, 0.145, 0.014, 1.174, 0.014, "EAC98E").eulerAngles.x = -0.25
    }
    for i in 0..<20 {
      let x = span * (Double(i) / 20 - 0.5)
      let d = span / 20
      let dy = sag(x + d) - sag(x)
      rack.box(x + d / 2, sag(x) + dy / 2, 0, hypot(d, dy) + 0.004, 0.019, 0.019, "E7C892")
        .eulerAngles.z = atan2(dy, d)
    }
    for (index, flag) in flags.enumerated() {
      let x = span * (Double(index) - 2) / 5
      let cloth = rack.add(x, sag(x), 0)
      cloth.name = flag.maker
      let w = span * 0.168
      let h = w * 1.22
      let fork = flag.passage.turningPoint == "the lily beds"
      // Cut the same strips for both routes, with a swallowtail for the lilies.
      func point(_ i: Int, _ j: Int) -> SCNVector3 {
        let u = Double(i) / 12
        let v = Double(j) / 12
        let hem = fork ? 0.69 + 0.31 * abs(2 * u - 1) : 1 - 0.42 * abs(2 * u - 1)
        let drop = v < 0.5 ? v : 0.5 + (v - 0.5) * (hem - 0.5) * 2
        return SCNVector3((u - 0.5) * w, -drop * h, 0.024 * sin(10 * u + v) * v)
      }
      var parts = Array(repeating: [SCNVector3](), count: 3)
      for i in 0..<12 {
        for j in 0..<12 {
          let edge = i == 0 || i == 11 || j == 0 || j >= 10
          let diamond = abs(2 * i - 11) + abs(2 * j - 9)
          let tint = diamond == 4 || j == 9 ? 2 : edge || diamond < 4 ? 1 : 0
          let a = point(i, j)
          let b = point(i + 1, j)
          let c = point(i, j + 1)
          let d = point(i + 1, j + 1)
          parts[tint] += [a, c, b, b, c, d]
        }
      }
      for (i, vertices) in parts.enumerated() {
        let geo = SCNGeometry(
          sources: [SCNGeometrySource(vertices: vertices)],
          elements: [
            SCNGeometryElement(indices: vertices.indices.map(Int32.init), primitiveType: .triangles)
          ])
        let tint = [flag.field, flag.edging, "FFE3A0"][i]
        let part = cloth.add(0, 0, 0, geo, tint)
        let mat = geo.firstMaterial!
        mat.lightingModel = .constant
        mat.isDoubleSided = true
        mat.shaderModifiers = [
          .fragment: """
          #pragma body
          float3 p = (scn_frame.inverseViewTransform * float4(_surface.position,1)).xyz;
          _output.color.rgb *= 0.84+0.14*cos(34*p.x+7*p.y)+0.043*sin(174*p.y);
          """
        ]
        part.castsShadow = false
      }
      for side in [-1.0, 1] {
        cloth.add(side * w * 0.34, 0, 0, SCNTorus(ringRadius: 0.023, pipeRadius: 0.008), "D4AA67")
          .eulerAngles.z = Double.pi / 2
      }
    }
  }

  func flutter(_ time: Double, hoist: Double, maker: String?) {
    guard let rack = childNode(withName: "Landing line", recursively: false) else { return }
    for flag in rack.childNodes where flag.name != nil {
      let phase = time * 2.1 + flag.position.x * 3
      flag.eulerAngles.x = -0.18 - 0.17 * sin(phase) - 0.09 * sin(phase * 2.31)
      flag.eulerAngles.z = 0.064 * sin(phase * 1.12)
      if flag.name == maker {
        flag.scale.y = 0.06 + 0.94 * Ground.fade(hoist)
      }
    }
  }
}
