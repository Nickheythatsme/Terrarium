import AppKit
import SceneKit

/// A close alder on the near bank. The long edge of the trunk follows the
/// waterline out of view, with a fork reaching back over the mill silhouette.
extension Landscape {
  // Carry the framing sprays in Foliage.swift with the carved fork. Leave
  // a finger of clear sky between the low leaves and the mill chimney.
  static let alderOffset = SIMD3<Float>(0.43, 0.08, 0)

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
      float mottling = sin(4.3*u+v*3.8)*cos(8.5*v+2.8*sin(3.7*u));
      _surface.diffuse.rgb *= 0.59+0.33*ridge+0.08*splinter-0.21*fissure+0.19*mottling;
      _surface.emission.rgb = _surface.diffuse.rgb * float3(0.27,0.23,0.16);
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
      node.simdPosition = Self.alderOffset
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
        let tint = V(0.032, 0.034, 0.033) + V(0.188, 0.114, 0.047) * edge * edge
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
    // The tree grows from the west bank. The long fork curls back towards
    // the mill so the landing view sees its underside above the chimney.
    let fork = V(-6.65, 4.03, 4.25)
    let bend = V(-5.89, 4.41, 4.18)
    let high = V(-4.86, 5.15, 3.95)
    let arch = V(-3.59, 5.53, 3.10)
    let twig = V(-2.34, 5.43, 2.94)
    limb([
      (V(-9.68, -0.58, 4.22), 0.76), (V(-9.21, 1.13, 4.18), 0.58),
      (V(-8.44, 2.17, 4.18), 0.48), (V(-7.71, 2.94, 4.17), 0.44),
      (V(-7.27, 3.46, 4.18), 0.39), (V(-7.02, 3.73, 4.25), 0.38),
      (fork, 0.35), (V(-6.19, 4.32, 4.18), 0.22), (bend, 0.18),
      (V(-5.48, 4.57, 4.18), 0.135), (V(-5.22, 4.74, 4.18), 0.12),
      (V(-5.01, 4.87, 4.18), 0.096), (high, 0.086),
      (V(-4.45, 5.27, 3.76), 0.075), (V(-4.11, 5.48, 3.43), 0.063),
      (arch, 0.058), (V(-2.96, 5.65, 2.95), 0.049), (twig, 0.029),
      (V(-1.98, 5.39, 2.87), 0.013),
    ])
    let upright = V(-6.46, 4.85, 4.53)
    limb([
      (V(-6.92, 3.84, 4.22), 0.266), (V(-6.79, 4.02, 4.29), 0.216),
      (V(-6.57, 4.43, 4.42), 0.183), (upright, 0.137), (V(-6.11, 5.50, 4.46), 0.076),
      (V(-5.81, 5.98, 4.38), 0.024),
    ])
    let spur = V(-5.81, 4.81, 4.24)
    limb([
      (bend, 0.112), (spur, 0.084), (V(-5.86, 5.11, 4.25), 0.055),
      (V(-5.71, 5.42, 4.11), 0.014),
    ])
    let low = V(-5.84, 4.21, 4.03)
    limb([(fork, 0.093), (V(-6.25, 4.13, 4.13), 0.065), (low, 0.039),
          (V(-5.39, 4.16, 4.09), 0.009)], sides: 10)

    // Leave a gap over the chimney for the smoke and a smaller pool of sky
    // between the high sprays and the light-catching tips under the fork.
    let clusters: [(V, V, Float)] = [
      (upright, V(-6.98, 4.97, 4.46), 0.32), (upright, V(-6.40, 5.08, 4.27), 0.31),
      (upright, V(-6.18, 5.06, 4.21), 0.27), (spur, V(-5.63, 5.13, 4.32), 0.29),
      (spur, V(-5.39, 5.12, 4.21), 0.26), (low, V(-5.51, 4.20, 4.04), 0.19),
      (high, V(-4.80, 5.15, 4.07), 0.26), (high, V(-4.45, 5.29, 3.83), 0.28),
      (arch, V(-3.39, 5.38, 3.06), 0.28), (arch, V(-2.88, 5.44, 2.94), 0.29),
      (twig, V(-2.55, 5.28, 2.87), 0.31), (twig, V(-2.21, 5.27, 2.82), 0.29),
      (twig, V(-1.84, 5.22, 2.79), 0.26),
    ]
    for (base, target, size) in clusters {
      for _ in 0..<5 {
        let tip = target + V(random() - 0.5, random() - 0.5, random() - 0.5) * V(0.49, 0.29, 0.53)
        spray(base, tip, size)
      }
    }
  }
}
