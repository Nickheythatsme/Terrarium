import SceneKit
import Village

/// Pads are gently cupped fans, split at the stem. Duplicate each fan's
/// spokes to give the radiating veins their own lighter face.
private struct LilyMesh {
  typealias V = SIMD3<Float>
  var vertices = [SCNVector3]()
  var normals = [SCNVector3]()
  var tints = [SIMD4<Float>]()
  var indices = [Int32]()

  mutating func vertex(_ p: V, _ tint: V, _ n: V = [0, 1, 0]) {
    vertices.append(SCNVector3(p))
    normals.append(SCNVector3(simd_normalize(n)))
    tints.append(SIMD4(tint, 1))
  }

  mutating func leaf(_ centre: V, _ radius: Float, _ angle: Float, _ green: V) {
    let start = Int32(vertices.count)
    vertex(centre, green * 0.47)
    for j in 0...36 {
      let a = angle + Float(j) * 0.165
      let d = V(cos(a), 0, 0.91 * sin(a))
      let wave = sin(5 * a + angle)
      let reach = radius * (1 + 0.037 * wave + 0.018 * sin(11 * a))
      let vein: Float = j % 3 == 0 ? 1.31 : 0.94
      vertex(centre + d * (0.81 * reach), green * vein, [0, 1, wave * 0.12])
      let rim = centre + d * reach + V(0, (0.048 + 0.039 * wave) * radius, 0)
      vertex(rim, green * 1.26, [0, 1, -0.15] - d * 0.31)
      if j > 0 {
        let base = start + Int32(j * 2) - 1
        indices += [start, base + 2, base, base, base + 2, base + 1, base + 1, base + 2, base + 3]
      }
    }
  }

  mutating func corolla(pink: Bool) {
    let up = V(0, 1, 0)
    for tier in 0..<3 {
      let count = [10, 8, 6][tier]
      let outer = Float(2 - tier)
      for j in 0..<count {
        let a = Float(j) * 2 * Float.pi / Float(count) + outer * 1.76
        let d = V(cos(a), 0, sin(a))
        let axis = V(-d.z, 0, d.x)
        let blush: V = pink ? [0.89, 0.18, 0.28] : [0.91, 0.65, 0.34]
        let tip: V = pink ? [1, 0.68, 0.73] : [1, 0.98, 0.84]
        let length: Float = tier == 2 ? 0.032 : 0.068 + 0.027 * outer
        for k in 0...5 {
          let u = Float(k) / 5
          let reach = 0.012 + u * length
          let width = 0.003 + sin(u * .pi) * (0.017 + 0.009 * outer)
          let h = 0.018 + (0.101 - 0.022 * outer) * u * u + 0.024 * u
          let point = d * reach + up * h
          let shade = tier == 2 ? V(1, 0.54, 0.066) : blush + (tip - blush) * u
          for side in [-1, 0, 1] {
            let n = up - d * u - axis * Float(side) * 0.46
            vertex(
              point + axis * (width * Float(side)) + up * (side == 0 ? 0 : width * 0.33), shade, n)
            if k > 0 && side != -1 {
              let b = Int32(vertices.count) - 1
              indices += [b - 4, b - 1, b, b - 4, b, b - 3]
            }
          }
        }
      }
    }
  }

  func node() -> Node {
    let pigment = SCNGeometrySource(
      data: tints.withUnsafeBytes { Data($0) }, semantic: .color,
      vectorCount: tints.count, usesFloatComponents: true, componentsPerVector: 4,
      bytesPerComponent: 4, dataOffset: 0, dataStride: MemoryLayout<SIMD4<Float>>.stride)
    let shape = SCNGeometry(
      sources: [.init(vertices: vertices), .init(normals: normals), pigment],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let material = SCNMaterial()
    material.isDoubleSided = true
    material.lightingModel = .lambert
    material.shaderModifiers = [
      .surface: """
      #pragma body
      float3 pigment = _surface.diffuse.rgb;
      _surface.emission.rgb = pigment * (0.12 + 0.32 * smoothstep(0.30,0.90,pigment.r));
      """
    ]
    shape.materials = [material]
    return Node(geometry: shape)
  }
}

final class Lilies {
  let root = Node()
  private var runner: Node?
  private var drift = [Node]()
  private var beds = [(pads: Node, flower: Node)]()
  init() {
    for (i, bed) in LilyBed.beds.enumerated() {
      var pads = LilyMesh()
      var bloom = LilyMesh()
      let count = i == 0 ? 12 : 9
      for j in 0..<count {
        let k = Float(j)
        let a = 2.39996 * k + Float(i) * 0.76
        let distance = 0.24 * sqrt(k)
        let centre = LilyMesh.V(
          cos(a) * distance, 0.009 + 0.003 * sin(5 * a), sin(a) * distance * 0.83)
        let tint: LilyMesh.V = j % 3 == 0 ? [0.19, 0.28, 0.07] : [0.095, 0.216, 0.102]
        pads.leaf(centre, 0.146 + 0.044 * sin(3.7 * a), a + 1.2, tint)
      }
      bloom.corolla(pink: bed.colour == "rose")
      let foliage = pads.node()
      let flower = bloom.node()
      foliage.name = "Lily bed"
      flower.name = bed.colour + " water lily"
      foliage.addChildNode(flower)
      root.addChildNode(foliage)
      beds.append((foliage, flower))
    }
  }

  func update(_ world: World) {
    let t = world.time
    let boat = world.boatPose
    let autumn = world.weather.russet
    let cleared = world.projects.contains { $0.lastSkim?.day == world.day }
    if autumn > 0 && world.season != .winter && !cleared {
      if drift.isEmpty { drift = Crossing.leafLine.indices.map { root.autumnLeaf($0) } }
      let caught = world.crossing?.leaves(at: t) ?? 0
      for (i, leaf) in drift.enumerated() {
        let point = Crossing.leafLine[i]
        leaf.isHidden = i < caught || i >= world.autumnLeaves
        let phase = Double(i) * 2.14 + t * 0.41
        let remaining = world.crossing?.netAboard == true ? world.crossing!.pickup(i) - t : 6
        let sway = 0.12 * Ground.fade(remaining / 4)
        leaf.position = SCNVector3(point.x + sway * sin(phase), -0.215 + 0.005 * cos(phase * 4),
          point.z + sway * cos(phase))
        leaf.eulerAngles = SCNVector3(0.09 * sin(phase), phase * 0.4, 0.09 * cos(phase))
        leaf.opacity = min(1, autumn * 3)
      }
    } else {
      for leaf in drift where !leaf.isHidden { leaf.isHidden = true }
    }
    if let run = world.runner {
      if runner == nil {
        var pads = LilyMesh(), bloom = LilyMesh()
        for i in 0..<7 {
          let a = 2.4 * Float(i)
          let d = 0.20 * sqrt(Float(i))
          pads.leaf([cos(a) * d, 0.014, sin(a) * d], 0.135, a, [0.18, 0.32, 0.11])
        }
        bloom.corolla(pink: run.shoot.colour == "rose")
        let shoot = pads.node()
        shoot.name = "New lily bed"
        shoot.addChildNode(bloom.node())
        root.addChildNode(shoot)
        runner = shoot
      }
      let centre = run.shoot.centre
      let size = run.shoot.growth(at: t) * Ground.fade((t - run.spring - 140) / 360)
      let open = run.shoot.flower(at: t)
      let gap = boat?.point.distance(centre) ?? 10
      runner?.isHidden = size < 0.01
      runner?.position = SCNVector3(centre.x + 0.02 * sin(t), -0.23 - 0.065 * Ground.fade(1 - gap), centre.z)
      runner?.scale = SCNVector3(size, size, size)
      runner?.childNodes.first?.isHidden = open < 0.015
      runner?.childNodes.first?.scale = SCNVector3(0.18 + open, min(1, open * 6), 0.18 + open)
    } else { runner?.isHidden = true }
    for (i, bed) in LilyBed.beds.enumerated() {
      let (pads, blossom) = beds[i]
      let growth = bed.growth(at: t)
      pads.isHidden = growth < 0.01
      guard !pads.isHidden else { continue }
      let a = t * 1.36 + bed.offset
      var sway = 0.014 * sin(a)
      var bob = 0.003 * cos(a)
      if let boat {
        let gap = bed.centre.distance(boat.point)
        let wave = Ground.fade(1 - gap / 2.65)
        sway += 0.108 * wave * sin(a * 2 - gap * 6)
        bob += wave * (0.009 * cos(a * 2 - gap * 6) - 0.045 * Ground.fade(1 - gap))
      }
      pads.position = SCNVector3(bed.centre.x + sway, -0.23 + bob, bed.centre.z)
      pads.eulerAngles.y = 0.055 * sin(a * 0.34)
      pads.scale = SCNVector3(growth, growth, growth)
      let open = bed.flower(at: t)
      blossom.isHidden = open < 0.015
      blossom.scale = SCNVector3(0.18 + open, min(1, open * 6) * (1.35 - open * 0.45), 0.18 + open)
    }
  }
}
