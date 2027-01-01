import SceneKit
import Village

/// Cut all panels against the same fitted form. The seams, welt pockets
/// and brass fasteners move with the cloth, including on a seated figure.
private struct Garment {
  typealias V = SIMD3<Float>
  typealias Dye = SIMD4<Float>
  var vertices = [SCNVector3]()
  var normals = [SCNVector3]()
  var colours = [Dye]()
  var uv = [CGPoint]()
  var faces = [Int32]()

  static func dye(_ hex: String, _ value: Float = 1) -> Dye {
    let c = color(hex)
    func linear(_ x: CGFloat) -> Float { pow(Float(x), 2.2) * value }
    return Dye(linear(c.redComponent), linear(c.greenComponent), linear(c.blueComponent), 1)
  }

  // U follows the weft around the waist. Keep the texture in garment
  // coordinates so that the weave never slides as the wearer turns.
  mutating func panel(
    _ nx: Int, _ ny: Int, _ dye: Dye, wrap: Bool = false,
    _ point: (Double, Double) -> V
  ) {
    let first = vertices.count
    let stride = nx + 1
    for j in 0...ny {
      for i in 0...nx {
        let u = Double(i) / Double(nx)
        let v = Double(j) / Double(ny)
        let p = point(u, v)
        vertices.append(SCNVector3(p))
        colours.append(dye)
        uv.append(CGPoint(x: u * Double(nx), y: v * Double(ny)))
        if i > 0 && j > 0 {
          let d = Int32(vertices.count - 1)
          let b = d - Int32(stride)
          faces += [b - 1, b, d, b - 1, d, d - 1]
        }
      }
    }
    for j in 0...ny {
      for i in 0...nx {
        let k = first + j * stride + i
        let left = i == 0 ? (wrap ? k + nx - 1 : k) : k - 1
        let right = i == nx ? (wrap ? k - nx + 1 : k) : k + 1
        let tangent = V(vertices[right]) - V(vertices[left])
        let up = V(vertices[j == ny ? k : k + stride]) - V(vertices[j == 0 ? k : k - stride])
        let n = simd_cross(tangent, up)
        normals.append(SCNVector3(simd_length_squared(n) > 1e-18 ? simd_normalize(n) : V(0, 0, 1)))
      }
    }
  }

  func node() -> Node {
    let rgba = SCNGeometrySource(
      data: colours.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: colours.count,
      usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0,
      dataStride: MemoryLayout<Dye>.stride)
    let mesh = SCNGeometry(
      sources: [
        .init(vertices: vertices), .init(normals: normals), .init(textureCoordinates: uv), rgba,
      ],
      elements: [SCNGeometryElement(indices: faces, primitiveType: .triangles)])
    let cloth = SCNMaterial()
    cloth.isDoubleSided = true
    cloth.lightingModel = .lambert
    cloth.diffuse.contents = NSColor.white
    cloth.shaderModifiers = [
      .surface: """
      #pragma body
      float2 yarn = _surface.diffuseTexcoord;
      float warp = sin(16.0*yarn.x+0.52*sin(3.7*yarn.y));
      float weft = cos(12.0*yarn.y+0.52*sin(3.7*yarn.x));
      float marl = sin(2.62*yarn.x + 1.3*yarn.y)*sin(1.46*yarn.y - 1.7*yarn.x);
      _surface.diffuse.rgb *= 0.99+0.064*warp*weft+0.045*marl;
      _surface.emission.rgb = _surface.diffuse.rgb*0.103;
      """
    ]
    mesh.firstMaterial = cloth
    let n = Node(geometry: mesh)
    n.name = "Tailored coat"
    return n
  }
}

extension Villager {
  func dress(_ p: Person, trim: String) {
    typealias V = Garment.V
    let baker = p.name == "Bram"
    let carver = p.name == "Alden"
    let angler = p.name == "Kit"
    let apron = carver || baker
    let pleated = p.name == "Rose" || p.name == "Elowen"
    let base = pleated ? -0.052 : -0.019
    let coat = Garment.dye(p.coat)
    let piping = Garment.dye(p.coat, 0.48)
    let scarf = Garment.dye(trim)
    let brass = Garment.dye("F8BB57")
    let full = Double.pi * 2
    var suit = Garment()

    func form(_ a: Double, _ y: Double, _ layer: Double = 0) -> V {
      let skirt = Ground.fade((0.125 - y) / 0.18)
      let shoulder = Ground.fade((y - 0.202) / 0.13)
      let waist = exp(-pow((y - 0.108) / 0.076, 2))
      let roll = 0.006 * sin(8 * a + 2 * y) + 0.004 * sin(13 * a - 4 * y)
      let pleat = roll * (0.24 + skirt * (pleated ? 1.38 : 0.53))
      let ease = (baker ? 0.009 : 0) + layer + pleat
      let w = 0.176 + ease + skirt * (pleated ? 0.030 : 0.006) - waist * 0.018 - shoulder * 0.064
      let d = 0.148 + ease + skirt * 0.013 - waist * 0.011 - shoulder * 0.044
      let hem = y + skirt * (0.004 * cos(5 * a) + 0.003 * sin(9 * a))
      return V(Float(w * sin(a)), Float(hem), Float(d * cos(a)))
    }
    suit.panel(40, 14, coat, wrap: true) { u, v in
      form(u * full, base + (0.331 - base) * v)
    }
    suit.panel(40, 2, piping, wrap: true) { u, v in
      form(u * full, base + 0.022 * v, 0.004)
    }
    suit.panel(40, 1, pleated ? scarf : Garment.dye(p.coat, 1.42), wrap: true) { u, v in
      form(u * full, base + 0.012 + 0.004 * v, 0.006)
    }
    // Turn the lining under the hem, hiding the roots of the legs.
    suit.panel(40, 1, piping, wrap: true) { u, v in
      let edge = form(u * full, base)
      return edge * V(Float(v), 1, Float(v))
    }
    func pin(_ a: Double, _ y: Double, _ layer: Double) {
      let centre = form(a, y, layer)
      suit.panel(8, 4, brass, wrap: true) { u, v in
        let t = (v - 0.5) * 3.08
        return centre + V(
          Float(sin(full * u) * cos(t)), Float(sin(t)), Float(cos(full * u) * cos(t))) * 0.011
      }
    }
    if apron {
      let linen = Garment.dye(baker ? "F6E5C1" : "794732")
      let welt = Garment.dye(baker ? "C8A174" : "482A22")
      suit.panel(32, 2, welt, wrap: true) { u, v in form(u * full, 0.103 + 0.034 * v, 0.006) }
      for side in [-1.0, 1] {
        suit.panel(3, 6, linen) { u, v in
          form(side * (0.51 + 0.32 * v) + (u - 0.5) * 0.21, 0.195 + 0.112 * v, 0.009)
        }
        pin(side * 0.52, 0.206, 0.016)
      }
      suit.panel(20, 10, linen) { u, v in
        let width = 1.23 - 0.58 * Ground.fade((v - 0.48) / 0.48)
        return form((2 * u - 1) * width, base - 0.009 + v * (0.233 - base), 0.012)
      }
      // A double tool pocket on the leather apron, a single flour pocket on linen.
      suit.panel(12, 4, Garment.dye(baker ? "E6CEA4" : "603728")) { u, v in
        form((u - 0.5) * 1.04, 0.028 + 0.068 * v + 0.012 * pow(2 * u - 1, 2), 0.018 + 0.009 * v)
      }
      suit.panel(12, 1, welt) { u, v in
        form((u - 0.5) * 1.04, 0.09 + 0.01 * v + 0.012 * pow(2 * u - 1, 2), 0.029)
      }
      if carver {
        suit.panel(1, 3, welt) { u, v in form(0.125 + 0.03 * u, 0.03 + 0.065 * v, 0.03) }
      }
    } else {
      suit.panel(3, 12, piping) { u, v in form((u - 0.5) * 0.18, base + 0.023 + 0.257 * v, 0.005) }
      if pleated {
        suit.panel(36, 2, piping, wrap: true) { u, v in form(u * full, 0.091 + 0.03 * v, 0.007) }
        suit.panel(36, 1, scarf, wrap: true) { u, v in form(u * full, 0.103 + 0.006 * v, 0.009) }
      }
      for y in [0.055, 0.135, 0.209] { pin(0, y, 0.011) }
      for side in [-1.0, 1] {
        suit.panel(7, 2, piping) { u, v in
          form(
            side * 0.779 + 0.475 * (u - 0.5), 0.049 + 0.017 * v + side * (u - 0.5) * 0.037, 0.006)
        }
      }
    }
    // The long end of Kit's knitted scarf hangs over the back of the coat.
    let knot = angler ? 3.71 : -0.74
    suit.panel(6, 8, scarf) { u, v in
      let a = knot + (u - 0.5) * 0.42 + 0.31 * (1 - v)
      let low = angler ? 0.113 : 0.182
      return form(a, low + v * (0.282 - low), 0.024 + 0.011 * sin(.pi * u))
    }
    suit.panel(32, 8, scarf, wrap: true) { u, v in
      let a = full * u
      let radius = 0.135 + 0.041 * sin(v * .pi) + 0.006 * sin(v * 3 * .pi)
      let y = 0.244 + 0.09 * v + 0.014 * sin(a + 0.5) + 0.005 * cos(a * 3 + v * 3)
      return V(Float(radius * sin(a)), Float(y), Float((radius - 0.006) * cos(a)))
    }
    body.addChildNode(suit.node())
  }
}
