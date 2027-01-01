import AppKit
import SceneKit
import Village

/// Fixed particles are wrapped by the vertex shader using simulation time.
/// Pausing freezes both precipitation and wind, including in previews.
final class Seasons {
  let fall = Node()
  private let snow: SCNMaterial
  private let rain: SCNMaterial
  private var tagged = [SCNMaterial]()
  private var stages = [Int]()
  private var tint = -1
  private weak var shore: SCNMaterial?
  private weak var surface: SCNMaterial?
  init() {
    let flakes = Self.cloud(count: 1024, wet: false)
    let drops = Self.cloud(count: 1850, wet: true)
    snow = flakes.firstMaterial!
    rain = drops.firstMaterial!
    for g in [flakes, drops] {
      let layer = Node(geometry: g)
      layer.castsShadow = false
      layer.categoryBitMask = 2
      layer.boundingBox = (SCNVector3(-16, -1, -10), SCNVector3(16, 12, 12))
      fall.addChildNode(layer)
    }
  }
  private static func cloud(count: Int, wet: Bool) -> SCNGeometry {
    var vertices = [SCNVector3]()
    var uv = [CGPoint]()
    var indices = [Int32]()
    var seed: UInt64 = 31
    func value() -> Double {
      seed = seed &* 6_364_136_223_846_793_005 &+ 1
      return Double(seed >> 11) / 9_007_199_254_740_992
    }
    for _ in 0..<count {
      let x = value() * 26 - 13
      let y = value() * 8
      let z = value() * 18 - 8
      let r = wet ? 0.006 : 0.009 + value() * 0.014
      let h = wet ? 0.136 : r
      let i = Int32(vertices.count)
      for (u, v) in [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)] {
        vertices.append(
          SCNVector3(x + r * (u * 2 - 1) + (wet ? -0.036 * v : 0), y + h * (v * 2 - 1), z))
        uv.append(CGPoint(x: u, y: v))
      }
      indices += [i, i + 1, i + 2, i + 2, i + 1, i + 3]
    }
    let geometry = SCNGeometry(
      sources: [SCNGeometrySource(vertices: vertices), SCNGeometrySource(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let m = SCNMaterial()
    m.diffuse.contents = Node.softSpot
    m.lightingModel = .constant
    m.writesToDepthBuffer = false
    m.blendMode = .add
    m.shaderModifiers = [
      .geometry: """
      #pragma arguments
      float clockTime;
      float velocity;
      #pragma body
      float3 p=_geometry.position.xyz;
      float y0=p.y-(2*_geometry.texcoords[0].y-1)*\(wet ? "0.136":"0.0");
      float travel=clockTime*velocity*(0.92+0.15*sin(p.z*37.0));
      float height=8.0*fract((y0-travel)/8.0)-0.2;
      _geometry.position.y=height+(p.y-y0);
      _geometry.position.x+=\(wet ? "0.12*(8.0-height)":"0.38*sin(clockTime*0.73+p.z*31.0)+0.13*cos(height+p.z)");
      """
    ]
    m.setValue(Float(wet ? 7 : 0.62), forKey: "velocity")
    geometry.materials = [m]
    return geometry
  }
  func update(_ scene: SCNScene, world: World, stages newStages: [Int]) {
    let sky = world.weather
    for (layer, m, amount) in [
      (fall.childNodes[0], snow, sky.snowfall), (fall.childNodes[1], rain, sky.drizzle),
    ] {
      layer.isHidden = amount < 0.001
      if !layer.isHidden {
        layer.opacity = amount * (m === snow ? 0.92 : 0.26)
        m.setValue(Float(world.time), forKey: "clockTime")
      }
    }
    let key = Int(sky.frost * 60) * 100 + Int(sky.russet * 60)
    if tagged.isEmpty || stages != newStages {
      tagged = []
      var seen = Set<ObjectIdentifier>()
      scene.rootNode.enumerateChildNodes { node, _ in
        for m in node.geometry?.materials ?? [] {
          if m.name == "outcrops" { self.shore = m }
          if m.name == "meadow" { self.surface = m }
          guard let name = m.name, name.hasPrefix("canopy") || name.hasPrefix("shingle"),
            seen.insert(ObjectIdentifier(m)).inserted
          else { continue }
          self.tagged.append(m)
        }
      }
      stages = newStages
      tint = -1
    }
    if tint != key {
      tint = key
      shore?.setValue(Float(sky.frost), forKey: "frost")
      surface?.setValue(Float(sky.frost), forKey: "frost")
      surface?.setValue(Float(sky.russet), forKey: "russet")
      for mat in tagged {
        guard let key = mat.name else { continue }
        let leaf = key.hasPrefix("canopy")
        var original = color(String(key.suffix(6)))
        if !leaf, key.count == 14, let variant = key.dropFirst(7).first?.wholeNumberValue {
          original = original.blended(withFraction: 0.024 * Double(variant), of: .white) ?? original
        }
        let autumn = key.last?.isNumber == true ? "C2732A" : "984D29"
        let warm =
          original.blended(withFraction: leaf ? sky.russet * 0.78 : 0, of: color(autumn))
          ?? original
        mat.diffuse.contents = warm.blended(
          withFraction: sky.frost * (leaf ? 0.64 : 0.86), of: color("DBE9F3"))
      }
    }
    scene.fogStartDistance = 22.5 - 6.5 * sky.drizzle - 4 * sky.snowfall
    scene.fogEndDistance = 37.5 - 8.5 * sky.drizzle - 8 * sky.snowfall
  }
}
