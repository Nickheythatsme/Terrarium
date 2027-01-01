import SceneKit

/// A single static mesh for the shore. UVs carry exposure and moss coverage
/// so crevices stay shaded in the reflected camera and in close-ups.
struct Waterline {
  typealias V = SIMD3<Float>
  struct Rock {
    let center: V
    let radius: Float
    let height: Float
    let heading: Float
    let tilt: Float
    let tint: Float
    let patches: [V]
  }
  var rocks = [Rock]()
  mutating func add(
    _ x: Double, _ y: Double, _ z: Double, _ size: Double, moss: Bool, random: () -> Double
  ) {
    let h = Float(0.52 + random() * 0.44)
    let a = Float(random() * 6.28)
    let tilt = Float(random() * 0.48 - 0.24)
    let tint = Float(0.7 + random() * 0.65)
    let patches = (0..<(moss ? 4 : 0)).map { _ in
      V(Float(random() - 0.5), Float(0.24 + 0.34 * random()), Float(random() - 0.5))
    }
    rocks.append(
      Rock(
        center: V(Float(x), Float(y), Float(z)), radius: Float(size), height: h, heading: a,
        tilt: tilt, tint: tint, patches: patches))
  }

  func mesh() -> SCNGeometry {
    var points = [SCNVector3]()
    var normals = [SCNVector3]()
    var indices = [Int32]()
    var uv = [CGPoint]()
    for (id, rock) in rocks.enumerated() {
      let neighbors = rocks.indices.filter { j in
        j != id
          && simd_distance(rock.center, rocks[j].center) < rock.radius * 1.36 + rocks[j].radius
            * 1.44
      }
      let first = Int32(points.count)
      let count = rock.radius > 0.34 ? 14 : 8
      let a = rock.heading
      let heights: [Float] = [-1, -0.54, 0, 0.53, 0.86, 1]
      var offsets = [V]()
      for (row, y) in heights.enumerated() {
        for col in 0..<count {
          let b = Float(col) * 2 * .pi / Float(count)
          let width = pow(1 - abs(y * y * y), 0.38 as Float)
          let r = width * (1 + 0.09 * cos(3 * b + a) + 0.063 * sin(5 * b + 2 * y - a))
          let x = r * cos(b + a)
          let z = r * sin(b + a) * (0.81 + 0.11 * sin(a))
          let lift = y * rock.height + x * rock.tilt + 0.075 * r * sin(4 * b + y + a)
          offsets.append(V(x + y * 0.11 * sin(a), lift, z))
          if row == 0 { continue }
          let i = first + Int32(row * count + col)
          let j = first + Int32(row * count + (col + 1) % count)
          let step = Int32(count)
          if row > 1 { indices += [i - step, i, j - step] }
          if row < heights.count - 1 { indices += [i, j, j - step] }
        }
      }
      for (i, v) in offsets.enumerated() {
        let point = rock.center + v * rock.radius
        let row = i / count
        let base = row * count
        let tangent = offsets[base + (i + 1) % count] - offsets[base + (i + count - 1) % count]
        let n: V
        if row == 0 || row == heights.count - 1 {
          n = V(0, heights[row], 0)
        } else {
          n = simd_normalize(simd_cross(offsets[i + count] - offsets[i - count], tangent))
        }
        var exposure: Float = 1
        for j in neighbors {
          let other = rocks[j]
          let delta = (point - other.center) / V(1, other.height, 0.84)
          let gap = (simd_length(delta) - other.radius) / (0.05 + 0.54 * other.radius)
          exposure *= 0.42 + 0.58 * min(1, max(0, gap))
        }
        var moss: Float = 0
        for patch in rock.patches {
          moss = max(moss, 1.73 - 1.68 * simd_distance(v, patch))
        }
        points.append(SCNVector3(point))
        normals.append(SCNVector3(n))
        uv.append(CGPoint(x: CGFloat(rock.tint * max(0.53, exposure)), y: CGFloat(moss)))
      }
    }
    let geo = SCNGeometry(
      sources: [
        SCNGeometrySource(vertices: points), SCNGeometrySource(normals: normals),
        SCNGeometrySource(textureCoordinates: uv),
      ], elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let mat = SCNMaterial()
    mat.name = "outcrops"
    mat.lightingModel = .lambert
    mat.shaderModifiers = [
      .surface: """
      #pragma arguments
      float frost;
      #pragma body
      float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
      float3 n=(scn_frame.inverseViewTransform*float4(_surface.normal,0)).xyz;
      float2 attr=_surface.diffuseTexcoord;
      // Vary the wash across the tops too. A front-only projection
      // stretches the moss into long lines on a horizontal shelf.
      float2 q=p.xy+p.z*float2(0.58,-0.73);
      q+=0.023*sin(18.0*p.zx+1.35*sin(29.0*p.yz));
      float2 veins=q*21.0+1.9*sin(14.0*q.yx)+0.47*sin(53.0*q);
      float strata=sin(veins.x)*cos(veins.y);
      float grain=fract(sin(dot(floor(p*162.0),float3(17.53,8.95,11.23)))*8531.2);
      float grit=sin(87*q.x+sin(q.y*48))*cos(62*q.y+sin(q.x*86));
      float3 stone=mix(float3(0.143,0.164,0.185),float3(0.242,0.198,0.143),0.44+0.38*strata);
      float wet=smoothstep(-0.211,-0.117,p.y+0.017*strata+0.009*grit);
      float cover=smoothstep(0.68,0.94,attr.y+0.48*n.y+0.21*strata+0.21*grit+0.24*(grain-0.5));
      float3 peat=mix(float3(0.055,0.083,0.014),float3(0.24,0.296,0.048),0.54+0.36*grit+0.21*strata);
      float bloom=smoothstep(0.72,1.0,n.y)*cover*(0.76+0.33*grain);
      peat+=float3(0.056,0.051,0.004)*bloom;
      float3 pigment=mix(stone,peat,cover*wet);
      float snow=smoothstep(0.44,0.82,n.y+0.12*strata+0.1*grit)*wet*frost;
      pigment=mix(pigment,float3(0.78,0.83,0.96),snow);
      _surface.diffuse.rgb=pigment*attr.x*(0.55+0.45*wet)*(0.79+0.46*grain+0.11*grit);
      """
    ]
    geo.materials = [mat]
    return geo
  }
}

extension Waterline {
  /// Project each rock's waterline onto a static, single-channel shadow map.
  /// The shader looks it up in pond coordinates before adding rain highlights.
  func contactMap() -> SCNMaterialProperty {
    let scale = 32
    let w = 24 * scale
    let h = 16 * scale
    let desc = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .r8Unorm, width: w, height: h, mipmapped: false)
    desc.storageMode = .shared
    guard let map = MTLCreateSystemDefaultDevice()?.makeTexture(descriptor: desc) else {
      return SCNMaterialProperty(contents: NSColor.black)
    }
    var mask = [UInt8](repeating: 0, count: w * h)
    for rock in rocks {
      let depth = abs(rock.center.y + 0.23) / (rock.height * rock.radius)
      if depth >= 1 { continue }
      let r = rock.radius * sqrt(1 - depth * depth) * Float(scale)
      let x = (rock.center.x + 12) * Float(scale)
      let y = (rock.center.z + 4) * Float(scale)
      let reach = Int(ceil(1.4 * r)) + 6
      for j in (Int(y) - reach)...(Int(y) + reach) where j >= 0 && j < h {
        for i in (Int(x) - reach)...(Int(x) + reach) where i >= 0 && i < w {
          let dx = Float(i) + 0.5 - x
          let dy = (Float(j) + 0.5 - y) * 1.17
          let gap = sqrt(dx * dx + dy * dy) - 0.74 * r
          let t = min(1, max(0, gap / (5 + 0.58 * r)))
          let shade = UInt8(255 * (1 - t * t * (3 - 2 * t)))
          mask[j * w + i] = max(mask[j * w + i], shade)
        }
      }
    }
    map.replace(
      region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: mask, bytesPerRow: w)
    return SCNMaterialProperty(contents: map)
  }
}
