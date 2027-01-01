import AppKit
import SceneKit

/// A close alder on the near bank. The long edge of the trunk follows the
/// waterline out of view, with a fork reaching back over the mill silhouette.
extension Landscape {
  func nearBough() {
    var tree = Alder()
    tree.grow()
    let trunk = Node(geometry: tree.wood.geometry())
    trunk.name = "Alder by the pond"
    let bark = trunk.geometry!.firstMaterial!
    bark.shaderModifiers = [
      .surface: """
      #pragma body
      float2 barkUV = _surface.diffuseTexcoord;
      float v = barkUV.y;
      float u = barkUV.x + 0.024*sin(v*9.0 + barkUV.x*15.0);
      float furrow = sin(38.0*u+0.84*sin(19.0*v+u*9.0)+0.7*sin(77.0*u-7.0*v));
      float ridge = smoothstep(-0.25,0.64,furrow);
      float splinter = sin(106.0*u + 1.71*sin(16.0*v+u*39.0));
      float fissure = smoothstep(0.71,0.95,splinter)*smoothstep(-0.45,0.55,sin(v*24.0+u*43.0));
      _surface.diffuse.rgb *= 0.66+0.53*ridge+0.13*splinter-0.27*fissure;
      _surface.emission.rgb = _surface.diffuse.rgb * float3(0.32,0.21,0.15);
      """
    ]
    let crown = Node(geometry: tree.blades.geometry())
    let m = crown.geometry!.firstMaterial!
    let tint = "83954E"
    m.name = "canopy" + tint
    m.diffuse.contents = color(tint)
    m.isDoubleSided = true
    m.shaderModifiers = [
      .geometry: """
      #pragma arguments
      float breeze;
      #pragma body
      float3 p = _geometry.position.xyz;
      float wind = sin(1.31*breeze+1.6*p.x+0.64*p.z)+0.48*sin(3.4*breeze-3.1*p.x);
      float tip = _geometry.texcoords[0].y;
      _geometry.position.x += 0.017*wind*tip;
      _geometry.position.y += (0.009*wind+0.006*sin(breeze*3.2+p.z*18.0))*tip;
      """,
      .surface: """
      #pragma body
      float2 blade = _surface.diffuseTexcoord;
      float rib = 1.0-smoothstep(0.012,0.08,abs(blade.x));
      float rim = smoothstep(0.86,1.0,abs(blade.x));
      _surface.diffuse.rgb *= 0.73+0.31*blade.y+0.18*rib+0.14*rim;
      _surface.emission.rgb = _surface.diffuse.rgb*float3(0.37,0.28,0.10);
      """,
    ]
    leaves.append(m)
    for node in [trunk, crown] {
      // Do not project the near tree's shadow across the distant roofs.
      node.position = SCNVector3(0.27, -0.24, 0)
      node.castsShadow = false
      node.categoryBitMask = 2
      foregroundBranches.addChildNode(node)
    }
  }
}

private struct Alder {
  typealias V = SIMD3<Float>
  struct Mesh {
    var points = [SCNVector3]()
    var normals = [SCNVector3]()
    var colours = [SIMD4<Float>]()
    var uv = [CGPoint]()
    var faces = [Int32]()

    mutating func vertex(_ p: V, _ n: V, _ rgb: V, _ x: Float, _ y: Float) {
      points.append(SCNVector3(p))
      normals.append(SCNVector3(n))
      colours.append(SIMD4<Float>(rgb, 1))
      uv.append(CGPoint(x: CGFloat(x), y: CGFloat(y)))
    }

    mutating func quad(_ a: Int32, _ stride: Int32) {
      faces += [a, a + stride, a + 1, a + 1, a + stride, a + stride + 1]
    }

    func geometry() -> SCNGeometry {
      let tints = SCNGeometrySource(
        data: colours.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: colours.count,
        usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0,
        dataStride: MemoryLayout<SIMD4<Float>>.stride)
      let g = SCNGeometry(
        sources: [
          .init(vertices: points), .init(normals: normals), .init(textureCoordinates: uv), tints,
        ], elements: [SCNGeometryElement(indices: faces, primitiveType: .triangles)])
      let m = SCNMaterial()
      m.diffuse.contents = NSColor.white
      m.lightingModel = .lambert
      g.materials = [m]
      return g
    }
  }

  var wood = Mesh()
  var blades = Mesh()
  private var seed: UInt64 = 673
  private mutating func random() -> Float {
    seed = seed &* 6_364_136_223_846_793_005 &+ 1
    return Float(seed >> 40) / 16_777_216
  }

  /// Twist and flute each cross-section around a swept centreline. Carry
  /// distance along the limb so bark grain bends with the fork.
  private mutating func limb(_ path: [(V, Float)], sides: Int = 20) {
    var distance: Float = 0
    for i in path.indices {
      let (origin, radius) = path[i]
      let back = path[max(0, i - 1)].0
      let next = path[min(i + 1, path.count - 1)].0
      let tangent = simd_normalize(next - back)
      let right = simd_normalize(simd_cross(tangent, V(0, 0, 1)))
      let front = simd_cross(right, tangent)
      distance += simd_distance(origin, back)
      let first = Int32(wood.points.count)
      for j in 0...sides {
        let angle = 2 * Float.pi * Float(j) / Float(sides)
        let a = angle + 0.24 * sin(distance * 2.3)
        let normal = right * cos(a) + front * sin(a)
        let ribs = 0.076 * sin(5 * a + distance) + 0.041 * cos(9 * a - distance * 1.3)
        let p = origin + normal * (radius * (1 + ribs))
        let edge = max(0, normal.x * 0.65 - normal.y * 0.72 + normal.z * 0.28)
        let tint = V(0.044, 0.031, 0.029) + V(0.204, 0.105, 0.048) * edge * edge
        wood.vertex(p, normal, tint * (1 + 3.1 * ribs), angle, distance)
        if i > 0 && j < sides { wood.quad(first - Int32(sides + 1) + Int32(j), Int32(sides + 1)) }
      }
    }
  }

  private mutating func spray(_ base: V, _ tip: V, _ size: Float) {
    let elbow = (base + tip) * 0.5 + V(0.03, 0.063, -0.02)
    limb([(base, 0.034), (elbow, 0.018), (tip, 0.003)], sides: 6)
    for i in 0..<13 {
      let t = Float(i) / 12
      let origin = elbow + t * (tip - elbow)
      let a = Float(i) * 2.4 + random() * 0.72
      let direction = simd_normalize(V(cos(a), -0.26 - random() * 0.85, sin(a) * 0.66))
      let axis = simd_normalize(simd_cross(V(random() * 0.4, 0.22, 1), direction))
      let normal = simd_cross(direction, axis)
      let length = size * (0.57 + 0.64 * random())
      let width = length * (0.29 + 0.14 * random())
      let warm = random()
      let tint = V(0.32 + 0.86 * warm, 0.51 + 0.41 * warm, 0.95 - 0.51 * warm)
      let shade = (0.32 + random() * 0.42) * (0.73 + 0.38 * t)
      let first = Int32(blades.points.count)
      let arc: [Float] = [0.03, 0.54, 0.89, 1, 0.76, 0.03]
      for j in arc.indices {
        let v = Float(j) / 5
        let mid = origin + direction * (v * length) + normal * (v * (1 - v) * width)
        for k in -1...1 {
          let u = Float(k)
          let p = mid + (axis * u - normal * (0.28 * abs(u))) * (arc[j] * width)
          let n = simd_normalize(normal + axis * (0.48 * u) + direction * (v - 0.5))
          blades.vertex(p, n, tint * shade, u, v)
          if j > 0 && k < 1 { blades.quad(first + Int32((j - 1) * 3 + k + 1), 3) }
        }
      }
    }
  }

  mutating func grow() {
    let fork = V(-4.51, 4.65, 7.9)
    let bend = V(-3.82, 4.95, 7.9)
    let high = V(-3.24, 5.35, 7.87)
    limb([
      (V(-7.21, -0.37, 7.81), 0.62), (V(-6.31, 1.92, 7.83), 0.46),
      (V(-5.78, 2.81, 7.94), 0.39), (V(-5.45, 3.51, 7.92), 0.32),
      (V(-5.08, 3.99, 7.91), 0.27), (V(-4.91, 4.24, 7.88), 0.26),
      (V(-4.75, 4.45, 7.88), 0.21), (fork, 0.23), (V(-4.18, 4.8, 7.93), 0.144),
      (bend, 0.107), (V(-3.57, 5.18, 7.86), 0.092), (high, 0.074),
      (V(-2.67, 5.48, 7.87), 0.054), (V(-2.11, 5.53, 7.88), 0.012),
    ])
    limb([
      (fork, 0.169), (V(-4.34, 4.99, 7.93), 0.129), (V(-4.36, 5.29, 8.04), 0.086),
      (V(-4.53, 5.64, 8.19), 0.021),
    ])
    limb([
      (V(-4.78, 4.36, 7.89), 0.117), (V(-4.82, 4.95, 7.76), 0.091),
      (V(-5.06, 5.37, 7.65), 0.066), (V(-4.97, 5.93, 7.52), 0.027),
    ])
    for (x, y, z) in [
      (-4.83, 5.03, 7.68), (-4.27, 5.3, 7.92), (-3.98, 5.39, 7.82),
      (-3.47, 5.26, 7.88), (-3.11, 5.32, 7.76), (-2.86, 5.33, 7.97),
      (-2.51, 5.39, 7.87), (-2.16, 5.37, 7.83), (-1.91, 5.39, 7.81),
    ] {
      let target = V(Float(x), Float(y), Float(z))
      let base = target.x < -4 ? fork : target.x < -3.45 ? bend : high
      for _ in 0..<5 {
        let tip = target + V(random() - 0.5, random() - 0.5, random() - 0.5) * V(0.45, 0.28, 0.56)
        spray(base, tip, 0.209)
      }
    }
  }
}
