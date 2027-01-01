import SceneKit

/// The undisturbed east shallows. Stems start below the waterline so they
/// stay rooted as the previous year's straw gives way to the spring blades.
final class ReedHaven {
  let root = Node()
  private let reeds = Node(), shoots = Node(), iris = Node()
  private let rock: SCNMaterial
  private var wind = [SCNMaterial]()

  init(seed: UInt64 = 0) {
    var state = seed &+ 15739
    func unit() -> Double {
      state = state &* 6364136223846793005 &+ 1442695040888963407
      return Double(state >> 32) / 4294967296
    }

    // The toe of the shelf breaks into two crescents with a pool between.
    var line = Waterline()
    for (x, z, r) in [(7.27, 1.61, 0.31), (7.5, 1.88, 0.23), (7.82, 1.48, 0.25),
                      (8.35, 1.39, 0.21), (8.62, 1.63, 0.37), (8.99, 1.81, 0.27),
                      (9.21, 2.03, 0.19), (9.36, 1.65, 0.26)] {
      line.add(x, -0.18, z, r, moss: true, random: unit)
      for j in 0..<5 {
        let angle = unit() * 0.41 + Double(j) * 0.72
        line.add(x + r * cos(angle), -0.24, z + r * sin(angle), r * (0.22 + 0.35 * unit()),
                 moss: j % 2 == 0, random: unit)
      }
    }
    let stones = line.mesh()
    // Seasons tracks the main bank by name. Keep this shelf independent.
    rock = stones.firstMaterial!
    rock.name = "Reed shallows"
    rock.setValue(Float(0), forKey: "frost")
    root.name = "Reed haven"
    reeds.name = "Cattails"
    iris.name = "Water irises"
    root.addChildNode(reeds)
    shoots.name = "Iris shoots"
    root.addChildNode(shoots)
    root.addChildNode(iris)
    root.addChildNode(Node(geometry: stones))

    typealias V = SIMD3<Float>
    let up = V(0, 1, 0)
    var leaves = EdgeLeaves()
    var blades = [EdgeLeaves(), EdgeLeaves(), EdgeLeaves()]
    var stalks = PetalMesh(), spikes = PetalMesh(), chaff = PetalMesh()
    var stems = PetalMesh(), falls = PetalMesh(), standards = PetalMesh(), gold = PetalMesh()
    let pockets: [(Double, Double, Double, Int, Int)] = [
      (7.24, 1.56, 0.78, 3, 0), (7.49, 1.72, 1.04, 4, 0), (7.73, 1.96, 0.52, 0, 4),
      (7.94, 1.55, 0.56, 1, 2), (8.33, 1.57, 0.48, 0, 3), (8.69, 1.68, 0.90, 3, 0),
      (8.81, 1.97, 0.56, 0, 5), (9.08, 1.77, 1.12, 5, 0), (9.31, 1.93, 0.64, 2, 0)
    ]
    for (x, z, height, n, flowers) in pockets {
      let phase = unit() * 6.28
      for i in 0..<22 {
        let a = phase + Double(i) * 2.39996
        let r = 0.035 + unit() * 0.105
        let h = height * (0.49 + 0.56 * unit())
        if flowers > 0 && i % 2 == 0 {
          leaves.blade(x + r * cos(a), -0.255, z + r * sin(a), a, h, 0.029, false)
        }
        blades[i % 3].blade(x + r * cos(a), -0.26, z + r * sin(a), a, h,
                            0.012 + 0.016 * unit(), i % 6 == 2)
      }
      for i in 0..<(n + flowers) {
        let angle = Float(phase + Double(i) * 2.4)
        let side = V(cos(angle), 0, sin(angle))
        let foot = V(Float(x), -0.29, Float(z)) + side * 0.074
        let length = Float(height * (0.79 + unit() * 0.28))
        let axis = simd_normalize(up + side * Float(unit() * 0.21 + 0.08))
        let turn = simd_quatf(from: up, to: axis)
        let head = foot + axis * length
        if i < n {
          let tip = Float(0.086 + unit() * 0.04)
          let width = Float(0.025 + unit() * 0.01)
          stalks.ellipsoid(foot + axis * length * 0.5, [0.012, length * 0.52, 0.012], turn)
          spikes.ellipsoid(head, [width, tip, width], turn)
          chaff.ellipsoid(head + axis * tip, [0.008, 0.051, 0.008], turn)
          for j in 0..<7 {
            let a = angle + Float(j) * 2.4
            let tuft = turn.act(V(width * cos(a), tip * (Float(j) - 3) * 0.21, width * sin(a)))
            chaff.ellipsoid(head + tuft, [0.004, 0.012, 0.004], turn)
          }
        } else {
          stems.ellipsoid(foot + axis * length * 0.5, [0.009, length * 0.52, 0.009], turn)
          // Three upright standards, three folded falls with golden guides.
          for k in 0..<3 {
            let spin = turn * simd_quatf(angle: angle + Float(k) * 2.0944, axis: up)
            let lip = spin * simd_quatf(angle: 0.47, axis: V(1, 0, 0))
            let bud = spin * simd_quatf(angle: 0.32, axis: V(1, 0, 0))
            falls.ellipsoid(head + spin.act([0, -0.011, 0.041]), [0.032, 0.013, 0.052], lip)
            gold.ellipsoid(head + spin.act([0, 0.009, 0.028]), [0.009, 0.006, 0.028], lip)
            standards.ellipsoid(head + spin.act([0, 0.034, 0.015]), [0.022, 0.044, 0.011], bud)
          }
        }
      }
    }

    // Low sedges fill the gaps behind the shelf. Keep the path behind them open.
    for (x, z) in [(7.57, 1.33), (7.91, 1.26), (8.17, 1.28), (8.50, 1.32), (9.05, 1.45)] {
      for i in 0..<18 {
        let a = unit() * 6.28
        blades[i % 3].blade(x + 0.13 * cos(a), -0.09, z + 0.09 * sin(a),
          a, 0.17 + 0.21 * unit(), 0.009 + 0.012 * unit(), i % 4 == 0)
      }
    }
    for (batch, tint) in zip(blades, ["496C44", "8EA649", "ADAF57"]) {
      let geometry = batch.geometry(tint)
      wind.append(geometry.firstMaterial!)
      reeds.addChildNode(Node(geometry: geometry))
    }
    func plant(_ group: Node, _ mesh: PetalMesh, _ hex: String) {
      let mat = SCNMaterial()
      mat.lightingModel = .lambert
      mat.diffuse.contents = color(hex)
      mat.emission.contents = color(hex)
      mat.emission.intensity = 0.24
      mat.shaderModifiers = [
        .geometry: """
        #pragma arguments
        float breeze;
        #pragma body
        float3 p = _geometry.position.xyz;
        float h = max(0.0, p.y + 0.23);
        _geometry.position.x += 0.034*h*h*sin(1.31*breeze + p.x*1.6 + p.z*0.64);
        """,
        .surface: """
        #pragma body
        float3 p = (scn_frame.inverseViewTransform * float4(_surface.position, 1.0)).xyz;
        float openSky = smoothstep(-0.23, 0.18, p.y);
        float grain = sin(132.0*p.y + 3.1*sin(93.0*p.x)) * sin(174.0*p.z + 35.0*p.x);
        _surface.diffuse.rgb *= (0.42 + 0.58*openSky) * (1.0 + 0.16*grain);
        _surface.emission.rgb *= openSky;
        """
      ]
      wind.append(mat)
      group.addChildNode(mesh.node(mat))
    }
    plant(reeds, stalks, "ADA354")
    plant(reeds, spikes, "9E542E")
    plant(reeds, chaff, "EBC380")
    let fans = leaves.geometry("A9BA58")
    wind.append(fans.firstMaterial!)
    shoots.addChildNode(Node(geometry: fans))
    plant(shoots, stems, "8DA14F")
    plant(iris, falls, "9680E3")
    plant(iris, standards, "E9DEFF")
    plant(iris, gold, "FFB632")
    shallows(line)
    root.enumerateChildNodes { node, _ in node.castsShadow = false }
  }

  // One batch of shallow-water marks for the actual rocks and two exposed
  // root fans. Distance in the local UVs follows each footprint. The reflected
  // camera skips the layer, just as it skips the surface of the pond.
  private func shallows(_ line: Waterline) {
    var vertices = [SCNVector3](), uv = [CGPoint](), indices = [Int32]()
    func pool(_ x: Double, _ z: Double, _ radius: Double) {
      let start = Int32(vertices.count)
      for v in [-2.0, 2.0] {
        for u in [-2.0, 2.0] {
          vertices.append(SCNVector3(x + radius * u, -0.226, z + 0.85 * radius * v))
          uv.append(CGPoint(x: u, y: v))
        }
      }
      indices += [start, start + 2, start + 1, start + 1, start + 2, start + 3]
    }
    for stone in line.rocks {
      pool(Double(stone.center.x), Double(stone.center.z), Double(stone.radius))
    }
    pool(7.73, 1.96, 0.15)
    pool(8.81, 1.97, 0.15)
    let surface = SCNGeometry(
      sources: [.init(vertices: vertices), .init(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let layer = root.add(0, 0, 0, surface, "FFFFFF")
    layer.categoryBitMask = 2
    layer.renderingOrder = 1
    let mat = surface.firstMaterial!
    mat.lightingModel = .constant
    mat.blendMode = .alpha
    mat.writesToDepthBuffer = false
    mat.shaderModifiers = [
      .fragment: """
      #pragma arguments
      float breeze;
      #pragma transparent
      #pragma body
      float2 p = (scn_frame.inverseViewTransform * float4(_surface.position,1.0)).xz;
      float d = length(_surface.diffuseTexcoord);
      float w = max(0.024, fwidth(d));
      float drift = sin(20.0*p.x + 8.0*p.y + breeze*1.3) + 0.46*sin(41.0*p.y - breeze*2.2);
      float r = d + 0.055*drift;
      float shade = 0.51*(1.0-smoothstep(0.68, 1.75, r));
      float wave = abs(r - 1.18 - 0.09*sin(6.0*p.x-breeze*1.6));
      float rim = 1.0-smoothstep(0.0, 0.04+w, wave);
      float sparkle = rim*smoothstep(-0.34, 0.98, drift)*(1.0-smoothstep(0.06,0.29,w));
      float alpha = shade + 0.22*sparkle;
      _output.color = float4(float3(0.008,0.023,0.025)*shade + float3(0.10,0.15,0.15)*sparkle,alpha);
      """
    ]
    wind.append(mat)
  }

  func update(time: Double, growth: Double, spread: Double, frost: Double) {
    for material in wind { material.setValue(Float(time), forKey: "breeze") }
    rock.setValue(Float(frost), forKey: "frost")
    let fullness = 0.68 + 0.32 * spread
    reeds.scale.y = fullness
    reeds.position.y = -0.23 * (1 - fullness)
    shoots.isHidden = spread <= 0
    shoots.scale.y = 0.15 + 0.85 * spread
    shoots.position.y = -0.23 * (1 - shoots.scale.y)
    iris.isHidden = growth < 0.05
    iris.opacity = growth
    iris.scale.y = shoots.scale.y
    iris.position.y = -0.23 * (1 - iris.scale.y)
  }
}
