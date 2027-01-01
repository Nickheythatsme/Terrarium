import SceneKit
import Village

// Half of a counted-thread pattern, read from the centre fold outwards.
// The two rows of petals take their thread colours from the remembered bloom.
private let lilyStitches = [
  "i.......",
  "ii..o...",
  "ii.oo...",
  "iiioo...",
  "iiiooo.o",
  "gii.oooo",
  "ggii.ooo",
  "ggiiioo.",
  "iiiioo..",
  "ooo...pp",
  ".pppppp.",
  "ppppp...",
].map { Array($0) }

// A drake riding low in the water. The pale back and collar frame the
// green head even when the guest's own coat is green.
private let mallardStitches = [
  "............wwww....",
  "...........wggggw...",
  "..........wgggggg...",
  "..........wgggkgg...",
  "...........gggggyyyy",
  "...........kggggyyy.",
  "k...wwww...wkkkw....",
  "kkwwwwwwwwwrwwwr....",
  ".kkkbbbbbwwwrrrrr...",
  "..wkkkkkkkwwwrrrr...",
  "..wwwwwwwwwwwrrr....",
  "...wwwwwwwwwwwr.....",
  "aa..aaaaaaaaaaa..aa.",
  "......www..ww.......",
  "..aaa....aaaa..aaa..",
].map { Array($0) }

extension Node {
  // Pin a miniature pair across the head rope without covering the stitched petals.
  private func pairedOars() {
    let pin = add(0, 0.012, 0.028)
    pin.name = "Paired oars"
    let outline = NSBezierPath()
    outline.move(to: NSPoint(x: -0.006, y: 0.045))
    outline.line(to: NSPoint(x: -0.014, y: 0.058))
    outline.line(to: NSPoint(x: -0.016, y: 0.098))
    outline.line(to: NSPoint(x: 0.016, y: 0.098))
    outline.line(to: NSPoint(x: 0.014, y: 0.058))
    outline.line(to: NSPoint(x: 0.006, y: 0.045))
    outline.close()
    for side in [-1.0, 1] {
      let oar = pin.add(0, 0, side * 0.006)
      oar.eulerAngles.z = side * 0.92
      let blade = SCNShape(path: outline, extrusionDepth: 0.009)
      blade.chamferRadius = 0.002
      oar.add(0, 0, 0, blade, "E3A554")
      oar.box(0, -0.009, 0, 0.012, 0.125, 0.011, "C68744")
      oar.box(0, 0.046, 0, 0.017, 0.011, 0.014, "FFE296")
      oar.ball(0, -0.071, 0, 0.010, 0.007, 0.008, "EDBD72")
    }
    let rivet = pin.ball(0, 0, 0.007, 0.017, 0.017, 0.017, "F9CD6F")
    rivet.geometry?.firstMaterial?.specular.contents = color("FFF0C3")
    rivet.geometry?.firstMaterial?.lightingModel = .blinn
  }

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
      if flag.returnTrip != nil { cloth.pairedOars() }
      let w = span * 0.168
      let h = w * 1.22
      let fork = flag.passage.turningPoint == "the lily beds"
      let colours = flag.passage.lilyColours
      let duck = flag.duckEmbroidery
      let embroidery = duck || !colours.isEmpty
      let scale = embroidery ? 2 : 1
      let count = 12 * scale
      var threads = [flag.field, flag.edging, "FFE3A0"]
      if duck {
        threads += ["159474", "FFF5D4", "19282C", "FFC33A", "B75231", "5267C9", "96DBE9"]
      } else if embroidery {
        let ivory = "FFFBE0", rose = "FF91AC"
        threads += [
          colours.contains("ivory") ? ivory : rose,
          colours.contains("rose") ? rose : ivory, "A0CC86", "FFAD27",
        ]
      }
      // The stitches replace the cloth cells so the motif follows the folds
      // without a second surface that could flicker at pond distance.
      func point(_ i: Int, _ j: Int) -> SCNVector3 {
        let u = Double(i) / Double(count)
        let v = Double(j) / Double(count)
        let hem = fork ? 0.69 + 0.31 * abs(2 * u - 1) : 1 - 0.42 * abs(2 * u - 1)
        let drop = v < 0.5 ? v : 0.5 + (v - 0.5) * (hem - 0.5) * 2
        return SCNVector3((u - 0.5) * w, -drop * h, 0.024 * sin(10 * u + v) * v)
      }
      var parts = Array(repeating: [SCNVector3](), count: threads.count)
      for i in 0..<count {
        for j in 0..<count {
          let col = i / scale, row = j / scale
          let edge = col == 0 || col == 11 || row == 0 || row >= 10
          var tint = row == 9 ? 2 : edge ? 1 : 0
          if duck {
            let x = i - 2, y = j - 3
            if mallardStitches.indices.contains(y), mallardStitches[y].indices.contains(x) {
              switch mallardStitches[y][x] {
              case "g": tint = 3
              case "w": tint = 4
              case "k": tint = 5
              case "y": tint = 6
              case "r": tint = 7
              case "b": tint = 8
              case "a": tint = 9
              default: break
              }
            }
          } else if embroidery {
            let x = i < 12 ? 11 - i : i - 12
            let y = j - 3
            if lilyStitches.indices.contains(y), lilyStitches[y].indices.contains(x) {
              switch lilyStitches[y][x] {
              case "g": tint = 6
              case "i": tint = 3
              case "o": tint = 4
              case "p": tint = 5
              default: break
              }
            }
          } else {
            let diamond = abs(2 * i - 11) + abs(2 * j - 9)
            if diamond == 4 { tint = 2 }
            if diamond < 4 { tint = 1 }
          }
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
        let part = cloth.add(0, 0, 0, geo, threads[i])
        if i == 3 { part.name = duck ? "Mallard embroidery" : "Lily embroidery" }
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
