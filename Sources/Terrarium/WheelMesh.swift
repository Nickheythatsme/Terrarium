import SceneKit

/// Extrude a bevelled cross-section for the felloes, paddles and spokes.
/// Vertex colours and timber-space grain let all rotating pieces share a draw.
struct WheelMesh {
  typealias V = SIMD3<Float>
  private var positions = [SCNVector3]()
  private var normals = [SCNVector3]()
  private var tints = [SIMD4<Float>]()
  private var grain = [CGPoint]()
  private var indices = [Int32]()
  var angle = 0.0

  mutating func board(
    _ y: Double, _ z: Double, _ width: Double, _ height: Double, _ depth: Double, _ tint: String,
    lean: Double = 0, offset: Double = 0
  ) {
    let x = width / 2
    let h = height / 2
    let b = min(x * 0.32, h * 0.32, 0.016)
    let outline = [
      (-x + b, -h), (x - b, -h), (x, -h + b), (x, h - b), (x - b, h), (-x + b, h), (-x, h - b),
      (-x, -h + b),
    ]
    let points = outline.map { (u, v) in
      (u * cos(lean) - v * sin(lean) + offset, y + v * cos(lean) + u * sin(lean))
    }
    extrude(points, z, depth, tint)
  }

  mutating func pin(_ y: Double, _ z: Double, _ r: Double, _ length: Double, _ tint: String) {
    let count = r < 0.07 ? 8 : 24
    extrude(
      (0..<count).map { i in
        let a = Double(i) * 2 * Double.pi / Double(count)
        return (r * cos(a), y + r * sin(a))
      }, z, length, tint)
  }

  /// One eighth of a bent oak rim. Sweep a chamfered section and carry
  /// grain along the arc. Leave a narrow sawn joint between neighbouring arcs.
  mutating func felloe(_ z: Double, tint: String) {
    let profile: [(Double, Double, Float)] = [
      (1.012, -0.066, 0.68), (1.275, -0.066, 0.83), (1.294, -0.047, 1.18),
      (1.294, 0.047, 1.18), (1.275, 0.066, 1.34), (1.012, 0.066, 0.91),
      (0.996, 0.050, 0.66), (0.996, -0.050, 0.66)
    ]
    let base = color(tint)
    let oak = V(
      pow(Float(base.redComponent), 2.2), pow(Float(base.greenComponent), 2.2),
      pow(Float(base.blueComponent), 2.2))
    let half = Double.pi / 8 - 0.004
    let steps = 8
    // A fixed profile normal on either side of each bevel, smooth along the arch.
    for i in profile.indices {
      let a = profile[i]
      let b = profile[(i + 1) % profile.count]
      for k in 0...steps {
        let t = half * (2 * Double(k) / Double(steps) - 1)
        let radial = V(Float(sin(t - angle)), Float(cos(t - angle)), 0)
        let normal = simd_normalize(radial * Float(b.1 - a.1) + V(0, 0, Float(a.0 - b.0)))
        let start = Int32(positions.count)
        for (r, depth, light) in [a, b] {
          positions.append(SCNVector3(radial * Float(r) + V(0, 0, Float(z + depth))))
          normals.append(SCNVector3(normal))
          tints.append(SIMD4<Float>(oak * light, 1))
          grain.append(CGPoint(x: r + angle + depth * 0.46, y: t * 1.15))
        }
        if k > 0 { indices += [start - 2, start - 1, start, start, start - 1, start + 1] }
      }
    }
    for sign in [-1.0, 1.0] {
      let t = sign * half - angle
      let normal = V(Float(sign * cos(t)), Float(-sign * sin(t)), 0)
      let start = Int32(positions.count)
      for (i, p) in profile.enumerated() {
        positions.append(SCNVector3(p.0 * sin(t), p.0 * cos(t), z + p.1))
        normals.append(SCNVector3(normal))
        tints.append(SIMD4<Float>(oak * 0.36, 1))
        grain.append(CGPoint(x: p.0, y: p.1))
        if i >= 2 {
          let n = start + Int32(i)
          indices += sign > 0 ? [start, n - 1, n] : [start, n, n - 1]
        }
      }
    }
  }

  private mutating func extrude(
    _ points: [(Double, Double)], _ z: Double, _ depth: Double, _ tint: String
  ) {
    let base = color(tint)
    let rgb = SIMD4<Float>(
      pow(Float(base.redComponent), 2.2), pow(Float(base.greenComponent), 2.2),
      pow(Float(base.blueComponent), 2.2), 1)
    let cs = cos(angle)
    let sn = sin(angle)
    let ring = points.map { (x, y) in V(Float(x * cs - y * sn), Float(x * sn + y * cs), Float(z)) }
    let dz = V(0, 0, Float(depth / 2))
    func vertex(_ p: V, _ n: V, _ uv: CGPoint) {
      positions.append(SCNVector3(p))
      normals.append(SCNVector3(n))
      tints.append(rgb)
      grain.append(uv)
    }
    for i in ring.indices {
      let j = (i + 1) % ring.count
      let a = ring[i]
      let b = ring[j]
      let n = simd_normalize(simd_cross(b - a, dz))
      let start = Int32(positions.count)
      vertex(a - dz, n, CGPoint(x: 0, y: 0))
      vertex(b - dz, n, CGPoint(x: Double(simd_distance(a, b)), y: 0))
      vertex(b + dz, n, CGPoint(x: Double(simd_distance(a, b)), y: depth))
      vertex(a + dz, n, CGPoint(x: 0, y: depth))
      indices += [0, 1, 2, 0, 2, 3].map { start + Int32($0) }
    }
    for side: Float in [-1, 1] {
      let start = Int32(positions.count)
      for i in ring.indices {
        vertex(ring[i] + dz * side, V(0, 0, side), CGPoint(x: points[i].0, y: points[i].1))
        if i >= 2 {
          let k = Int32(i) + start
          indices += side > 0 ? [start, k - 1, k] : [start, k, k - 1]
        }
      }
    }
  }

  func geometry(rotating: Bool = false) -> SCNGeometry {
    let stride = MemoryLayout<SIMD4<Float>>.stride
    let colours = SCNGeometrySource(
      data: tints.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: tints.count,
      usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0,
      dataStride: stride)
    let mesh = SCNGeometry(
      sources: [
        .init(vertices: positions), .init(normals: normals), .init(textureCoordinates: grain),
        colours,
      ], elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let m = SCNMaterial()
    m.lightingModel = .lambert
    m.diffuse.contents = NSColor.white
    m.shaderModifiers = [
      .surface: """
      #pragma body
      float2 p=_surface.diffuseTexcoord;
      float line=sin(p.x*179.0+sin(p.y*24.0+p.x*12.0)*1.9+sin(p.y*13.0));
      float fleck=fract(sin(dot(floor(p*172.0),float2(12.17,5.83)))*16103.0);
      float h=(scn_frame.inverseViewTransform*float4(_surface.position,1.0)).y;
      float wet=smoothstep(-0.19,0.39,h+0.04*line);
      _surface.diffuse.rgb*=(0.87+0.18*line+0.24*fleck)*(0.56+0.44*wet);
      _surface.emission.rgb=_surface.diffuse.rgb*0.098;
      """
    ]
    if rotating {
      m.shaderModifiers = [
        .surface: """
        #pragma body
        float2 p = _surface.diffuseTexcoord;
        float warp = sin(8.4*p.y+6.0*p.x)+0.58*sin(13.4*p.y-19.8*p.x);
        float fibre = p.x*143.0+warp;
        float streak = sin(fibre+1.2*sin(fibre*0.42))+0.41*sin(2.38*fibre+warp);
        float line = smoothstep(0.76,1.0,sin(0.43*fibre+0.7*warp));
        float3 world = (scn_frame.inverseViewTransform*float4(_surface.position,1.0)).xyz;
        float wet = 1.0-smoothstep(-0.14,0.58,world.y+0.046*streak);
        float3 oak = _surface.diffuse.rgb;
        float wood = smoothstep(0.012,0.077,oak.r-oak.b);
        float worn = 1.03+0.12*streak-0.19*line+0.062*sin(47.0*p.x+warp);
        _surface.diffuse.rgb *= mix(1.0,worn,wood)*(1.0-0.42*wet);
        _surface.emission.rgb = _surface.diffuse.rgb*0.098 + wet*float3(0.002,0.005,0.009);
        """
      ]
    }
    mesh.materials = [m]
    return mesh
  }
}
