import SceneKit
import Village

/// A slope is batched once, including the cut slates at both verges.
/// Positive local z always points downhill. UVs run from the head to the exposed edge.
private struct RoofMesh {
  typealias V = SIMD3<Float>
  var points = [SCNVector3]()
  var normals = [SCNVector3]()
  var uv = [CGPoint]()
  var indices = [Int32]()

  mutating func vertex(_ p: V, _ n: V, _ u: Double, _ v: Double) {
    points.append(SCNVector3(p))
    normals.append(SCNVector3(simd_normalize(n)))
    uv.append(CGPoint(x: u, y: v))
  }

  mutating func strip(_ columns: Int, reverse: Bool = false) {
    let base = points.count - columns * 2
    for k in 0..<(columns - 1) {
      let a = Int32(base + k)
      let b = a + Int32(columns)
      indices += reverse ? [a, a + 1, b, b, a + 1, b + 1] : [a, b, a + 1, b, b + 1, a + 1]
    }
  }

  mutating func shingle(left: Double, right: Double, head: Double, length: Double, seed: Double) {
    let width = right - left
    let radius = min(0.056 + 0.016 * sin(seed), width * 0.24)
    let roll = 0.021 * cos(seed * 3.42)
    // Break up diagonal runs of matching slates without consuming the village RNG.
    let tint = Double(Int(abs(sin(seed * 4.73)) * 4567) % 47)
    let worn = sin(seed * 2.61)
    let skew = 0.036 * sin(seed * 4.16)
    let columns = [0, 0.011, radius, 0.47 * width, width - radius, width - 0.011, width]
    let rows = [0, 0.28, 0.63, 0.92, 0.977, 1.0]
    let rise = 0.094 + 0.018 * sin(seed * 1.39)
    // Two narrow rows turn over the lip and round the corners. The return
    // below the tail overlaps the next course, keeping daylight out.
    for (r, v) in rows.enumerated() {
      for (i, x) in columns.enumerated() {
        let u = x / width
        let outside = i == 0 || i == columns.count - 1
        let corner = radius * (1 + 0.65 * worn * (u - 0.5))
        let cut = outside ? corner * 0.78 : i == 1 || i == columns.count - 2 ? corner * 0.34 : 0
        let chip = i == 3 ? max(0, worn - 0.76) * 0.085 : 0
        let z = head + v * (length - cut - chip + skew * (u - 0.5))
        let camber = (0.011 + 0.007 * cos(seed * 2)) * sin(u * Double.pi)
        let y =
          0.082 + v * rise + camber + roll * (u - 0.5) - (outside ? 0.009 : 0)
          - (v == 1 ? 0.009 : 0)
        let normal = V(
          Float(outside ? (i == 0 ? -0.8 : 0.8) : 0.11 * (u - 0.5)), 1, v == 1 ? 0.77 : -0.21)
        vertex(V(Float(left + x), Float(y), Float(z)), normal, 2 * tint + u, v)
      }
      if r > 0 { strip(columns.count) }
    }
    let start = points.count - columns.count * rows.count
    let end = points.count - columns.count
    var border = rows.indices.map { start + $0 * columns.count }
    border += Array((end + 1)..<(end + columns.count))
    border += rows.indices.dropLast().reversed().map { start + ($0 + 1) * columns.count - 1 }
    for index in border.indices {
      let p = V(points[border[index]])
      let previous = V(points[border[max(0, index - 1)]])
      let next = V(points[border[min(border.count - 1, index + 1)]])
      let n = simd_cross(V(0, -1, 0), next - previous)
      vertex(p, n, tint * 2, 1.1)
      vertex(p - V(0, 0.056, 0), n, tint * 2, 1.2)
      if index > 0 { strip(2, reverse: true) }
    }
  }

  mutating func saddle(_ width: Double) {
    let count = max(2, Int(width / 0.37))
    let pitch = width / Double(count)
    for i in 0..<count {
      let centre = -width / 2 + (Double(i) + 0.5) * pitch
      let h = 0.005 * sin(Double(i) * 1.87)
      let start = points.count
      for (j, offset) in [-0.5, -0.47, 0.47, 0.5].enumerated() {
        for k in 0...10 {
          let a = Double(k - 5) * 0.274
          let radius = (j == 0 || j == 3 ? 0.136 : 0.15) + h
          let p = V(
            Float(centre + offset * (pitch - 0.003)), Float(radius * cos(a)), Float(radius * sin(a))
          )
          vertex(
            p, V(Float(offset) * 0.74, Float(cos(a)), Float(sin(a))),
            Double(i % 5) * 2 + offset + 0.5, 0.77)
        }
        if j > 0 { strip(11, reverse: true) }
      }
      for side in [0, 1] {
        let edge = start + side * 33
        let n = V(side == 0 ? -1 : 1, 0, 0)
        let pivot = Int32(points.count)
        vertex(V(Float(points[edge].x), -0.033, 0), n, 0.44, 0.56)
        for k in 0...10 {
          vertex(V(points[edge + k]), n, 0.15 + Double(k) * 0.07, 0.81)
          if k > 0 {
            let j = Int32(k) + pivot
            indices += side == 0 ? [pivot, j + 1, j] : [pivot, j, j + 1]
          }
        }
      }
    }
  }

  func build(_ tint: String) -> SCNGeometry {
    if preview {
      for i in stride(from: 0, to: indices.count, by: 3) {
        let a = Int(indices[i])
        let b = Int(indices[i + 1])
        let c = Int(indices[i + 2])
        let n = simd_cross(V(points[b]) - V(points[a]), V(points[c]) - V(points[a]))
        precondition(
          simd_dot(n, V(normals[a]) + V(normals[b]) + V(normals[c])) > 0,
          "Roof triangle faces inward")
      }
    }
    let geo = SCNGeometry(
      sources: [
        SCNGeometrySource(vertices: points), SCNGeometrySource(normals: normals),
        SCNGeometrySource(textureCoordinates: uv),
      ], elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let m = SCNMaterial()
    m.name = "shingle" + tint
    m.isDoubleSided = true
    m.diffuse.contents = color(tint)
    m.emission.contents = color(tint).blended(withFraction: 0.64, of: .black)
    m.lightingModel = .lambert
    m.shaderModifiers = [
      .surface: """
      #pragma arguments
      float roofFrost;
      #pragma body
      float2 st=_surface.diffuseTexcoord;
      float2 p=st*float2(19,17);
      float fringe=sin(p.x+0.76*cos(p.y))+0.46*sin(p.y*2.4+1.21*sin(p.x*3.3));
      float drift=0.56+0.39*st.y+0.12*fringe+0.073*cos(4.7*st.x);
      float cover=(1.0-smoothstep(roofFrost-0.11,roofFrost+0.3,drift))*step(st.y,1.0);
      _surface.diffuse.rgb=mix(_surface.diffuse.rgb,float3(0.69,0.79,0.94),cover);
      """,
      .fragment: """
      #pragma body
      float2 uv = _surface.diffuseTexcoord;
      float tile=floor(uv.x*0.5);
      float u=uv.x-2.0*tile, v=uv.y;
      float tone=sin(2.39*tile+0.7);
      float lip=0.46+0.54*smoothstep(0.15,0.43,v+0.047*tone*(u-0.5));
      float joint=0.76+0.24*smoothstep(0.0,0.057,min(u,1-u));
      float grain=sin(19*u+1.4*sin(8*v)+tile)*cos(7*v+tile)+0.41*sin(75*u+sin(v*26));
      float fleck=fract(sin(dot(floor(uv*58.0),float2(7.59,19.42)))*4951.2);
      float light=1.23+0.23*tone+0.102*grain+0.15*(fleck-0.5);
      float bevel=smoothstep(0.89,1.0,v)*(0.21+0.09*grain);
      float patina=sin(4.71*tile+0.42*grain);
      float3 wash=float3(1.0+0.088*patina,1.02,1.04-0.077*patina);
      _output.color.rgb *= wash*(v>1.01 ? 0.72 : lip*joint*light+bevel);
      """,
    ]
    m.setValue(Float(0), forKey: "roofFrost")
    geo.materials = [m]
    return geo
  }
}

extension Node {
  func tiles(width: Double, tint: String, style: Design.Roof? = nil, courses: Bool = false) {
    var mesh = RoofMesh()
    let module: Double = style == .clay ? 0.268 : style == .moss ? 0.39 : 0.335
    let count = max(3, Int((width / module).rounded()))
    let size = width / Double(count)
    let rows = max(3, Int((Double(scale.z) * (style == .clay ? 6 : 5)).rounded()))
    let pitch = 1.72 / Double(rows)
    let seed = width * 13.67 + Double(Int(tint, radix: 16)! % 71)
    for r in 0..<rows {
      let odd = r % 2 != 0
      func edge(_ i: Int) -> Double {
        let f = Double(i) - (odd ? 0.5 : 0)
        return f <= 0
          ? -width / 2
          : f >= Double(count)
            ? width / 2
            : f * size - width / 2 + 0.023 * sin(seed + Double(i) * 4.14 + Double(r) * 1.48)
      }
      for c in 0..<(count + (odd ? 1 : 0)) {
        let s = seed + Double(r) * 13.17 + Double(c) * 2.32
        mesh.shingle(
          left: edge(c) + 0.003, right: edge(c + 1) - 0.003, head: -0.885 + Double(r) * pitch,
          length: pitch + 0.097 + 0.033 * sin(s * 3.16), seed: s)
      }
      if courses {
        // Separate draws only during laying. Fixed roofs use the combined mesh.
        let row = Node(geometry: mesh.build(tint))
        row.name = "Course"
        addChildNode(row)
        mesh = RoofMesh()
      }
    }
    if !courses { addChildNode(Node(geometry: mesh.build(tint))) }
  }

  @discardableResult func ridge(
    _ width: Double, _ height: Double, _ tint: String, alongZ: Bool = false
  ) -> Node {
    var mesh = RoofMesh()
    mesh.saddle(width)
    let cap = add(0, height, 0)
    if alongZ { cap.eulerAngles.y = .pi / 2 }
    cap.name = "Ridge"
    cap.addChildNode(Node(geometry: mesh.build(tint)))
    return cap
  }
}

extension Node {
  /// Shared tiled canopy for narrow dormers and larger loft windows.
  func canopy(_ tint: String, run: Double, rise: Double, eave: Double, depth: Double) {
    let length = hypot(run, rise) + 0.17
    for sign in [-1.0, 1] {
      let slope = add(sign * run / 2, eave + rise / 2, 0)
      slope.eulerAngles.z = -sign * atan2(rise, run)
      let plane = slope.add(0, 0, 0)
      plane.eulerAngles.y = sign * Double.pi / 2
      plane.scale = SCNVector3(1, 0.63, length / 1.72)
      plane.box(0, 0, 0, depth, 0.134, 1.72, "59382A")
      plane.tiles(width: depth, tint: tint)
      slope.box(0, 0, depth / 2 + 0.012, length, 0.08, 0.056, "79472A")
    }
    ridge(depth + 0.06, eave + rise + 0.031, tint, alongZ: true).scale = SCNVector3(1, 0.64, 0.64)
  }

  func dormer(_ tint: String, at x: Double, glazed: Bool, round: Bool = false) {
    let nook = add(x, round ? 2.32 : 2.21, round ? 0.706 : 0.788)
    nook.name = "Dormer"
    let outline = NSBezierPath()
    outline.move(to: NSPoint(x: -0.322, y: -0.345))
    for (u, v) in [(0.322, -0.345), (0.322, 0.266), (0.0, 0.518), (-0.322, 0.266)] {
      outline.line(to: NSPoint(x: u, y: v))
    }
    outline.close()
    let face = SCNShape(path: outline, extrusionDepth: 0.724)
    face.chamferRadius = 0.012
    nook.add(0, 0, 0, face, "EAC794").geometry?.firstMaterial?.limewash()
    nook.canopy(tint, run: 0.368, rise: 0.282, eave: 0.228, depth: 0.908)
    nook.box(0, -0.266, 0.415, 0.523, 0.071, 0.178, "A8693B")
    if round {
      nook.add(0, 0, 0.383, SCNCylinder(radius: 0.222, height: 0.048), "503324").eulerAngles.x =
        .pi / 2
      nook.add(0, 0, 0.411, SCNTorus(ringRadius: 0.228, pipeRadius: 0.034), "965432").eulerAngles
        .x = .pi / 2
    } else {
      nook.box(0, 0, 0.372, 0.434, 0.5, 0.054, "68412B")
    }
    guard glazed else { return }
    let sash = nook.add(0, 0, 0.407)
    sash.name = "Glazing"
    if round {
      sash.add(0, 0, 0.01, SCNCylinder(radius: 0.195, height: 0.021), "FFD487").eulerAngles.x =
        .pi / 2
      for sign in [-1.0, 1] {
        sash.box(0, 0, 0.032, 0.027, 0.416, 0.024, "754632").eulerAngles.z = sign * .pi / 4
      }
    } else {
      for x in [-0.089, 0.089] {
        for y in [-0.1, 0.1] {
          sash.box(x, y, 0, 0.145, 0.177, 0.029, "FFD487")
        }
      }
    }
    nook.haze(0, 0, 0.472, 1.07, "FF9E4E", 0.26)
  }
}
