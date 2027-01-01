import SceneKit

/// Six stripped trunks share one draw. Split the rim normals at the saw cut
/// so end grain can run across the face while fibres descend to the water.
struct PierPiles {
  private var points = [SCNVector3]()
  private var normals = [SCNVector3]()
  private var uv = [CGPoint]()
  private var indices = [Int32]()

  mutating func trunk(x: Double, z: Double, height: Double, radius: Double) {
    let sides = 16
    let seed = x * 9.8 + z * 3.7
    let start = Int32(points.count)
    for i in 0...sides {
      let u = Double(i) / Double(sides)
      let a = u * 2 * .pi
      let dx = cos(a), dz = sin(a)
      let bark = 1 + 0.037 * sin(5 * a + seed) + 0.042 * cos(3 * a - seed)
      let saw = 0.007 * sin(a + seed) + 0.003 * cos(a * 4 - seed)
      let r = radius * bark
      let tip = height + saw
      // Submerged flare, dry shaft and a worn, sloping shoulder at the rim.
      for (y, width, bevel) in [
        (-0.64, r * 1.16, 0.0), (0.09, r * 1.04, 0.0),
        (tip - 0.023, r, 0.12), (tip, r - 0.018, 0.88),
      ] {
        let lean = (height - y) * 0.034
        points.append(SCNVector3(x + dx * width + lean * cos(seed), y,
                                 z + dz * width + lean * sin(seed)))
        let h = sqrt(1 - bevel * bevel)
        normals.append(SCNVector3(dx * h, bevel, dz * h))
        uv.append(CGPoint(x: u, y: y))
      }
      points.append(SCNVector3(x + dx * (r - 0.018), tip, z + dz * (r - 0.018)))
      normals.append(SCNVector3(0, 1, 0))
      uv.append(CGPoint(x: 2 + dx * 0.85 * bark, y: dz * 0.85 * bark))
      guard i > 0 else { continue }
      let prev = start + Int32((i - 1) * 5)
      for row: Int32 in 0..<3 {
        let j = prev + row
        indices += [j, j + 1, j + 6, j, j + 6, j + 5]
      }
      if i > 1 && i < sides { indices += [start + 4, prev + 9, prev + 4] }
    }
  }

  func node() -> Node {
    let geo = SCNGeometry(
      sources: [.init(vertices: points), .init(normals: normals), .init(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let material = SCNMaterial()
    material.lightingModel = .lambert
    material.diffuse.contents = color("A37955")
    material.shaderModifiers = [
      .surface: """
      #pragma body
      float2 cut=_surface.diffuseTexcoord;
      float3 timber=(scn_frame.inverseViewTransform*float4(_surface.position,1.0)).xyz;
      if(cut.x > 1.001){
        float2 disk=cut-float2(2.08,0.07);
        float r=length(disk)+0.027*sin(11.0*disk.x+disk.y*5.0);
        float rings=smoothstep(0.26,0.93,sin(r*31.4));
        float split=smoothstep(0.21,0.34,disk.x)*(1.0-smoothstep(0.012,0.048,abs(disk.y+0.32*disk.x)));
        _surface.diffuse.rgb*=float3(1.74,1.88,2.06)*(1.0-0.32*rings-0.64*split);
      }else{
        float a=cut.x*6.2831853;
        float seed=timber.x*7.3+timber.z*4.4;
        float warp=sin(cut.y*8.0+seed)+0.42*sin(19.0*cut.y+6.0*a);
        float grain=cos(a*23.0+warp);
        float split=smoothstep(0.88,0.998,cos(a*9.0+0.46*warp+seed));
        float dry=smoothstep(-0.217,-0.048,cut.y+0.018*grain);
        float bleach=smoothstep(0.12,0.47,cut.y+0.032*warp);
        float wear=0.85+0.19*cos(7.0*a+seed)+0.17*grain-0.35*split;
        _surface.diffuse.rgb*=wear*mix(float3(0.22,0.32,0.35),float3(1.0),dry);
        _surface.diffuse.rgb*=1.0+bleach*float3(0.16,0.39,0.63);
      }
      _surface.emission.rgb=_surface.diffuse.rgb*0.105;
      """
    ]
    geo.materials = [material]
    return Node(geometry: geo)
  }
}
