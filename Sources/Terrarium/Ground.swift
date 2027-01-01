import SceneKit

enum Ground {
  static func fade(_ x: Double) -> Double {
    let f = max(0, min(1, x))
    return f * f * (3 - 2 * f)
  }
  static func lane(_ x: Double) -> Double {
    let bend = 0.14 * sin(1.21 * x + 0.45) + 0.095 * sin(0.67 * x)
    let edge = fade((x - 5.97) / 0.65)
    return bend * (1 - edge) + edge * 0.69
  }
  static func shore(_ x: Double) -> Double { 1.28 + 0.14 * cos(x * 1.9) + 0.13 * sin(x * 3.13) }
  static func channel(_ z: Double) -> Double {
    4.6 + 0.24 * sin(z * 1.25) + 0.61 * fade((-z - 1.2) / 2.5)
  }
  static func height(_ x: Double, _ z: Double) -> Double {
    let hillside = fade((-z - 2.8) / 3.8)
    let hill = (0.36 + 0.41 * cos(0.83 * x + 2.77) + 0.11 * sin(2.3 * x + z)) * hillside
    let edge = abs(x - channel(z)) - 0.82 - 0.19 * cos(2 * z)
    let river = fade((0.29 - edge) / 0.66) * fade((z + 3.7) / 1.7)
    let pond = fade((z - shore(x) + 0.34) / 0.55)
    let moss =
      (0.05 * sin(x * 3.2 + z) * cos(z * 4.25) + 0.048 * sin(x * 1.95 + z * 3.1))
      * fade(abs(z - lane(x)) * 1.8)
    let terrace = 0.89 * fade((3 - abs(x - 0.62)) / 1.68) * fade((-z - 3.18) / 2.2)
    let east = 0.92 * fade((x - 6.2) / 1.65) * fade((-z - 1.7) / 2.15)
    let land = hill + east + terrace + moss - 0.54 * max(river, pond)
    let edgeDist = abs(x - channel(z)) - streamWidth(z)
    let cut = fade((-z - 1.1) / 0.62) * fade((0.41 - edgeDist) / 0.65)
    let bed = shelf(z) - 0.21 + 0.44 * fade((edgeDist + 0.21) / 0.34)
    return land * (1 - cut) + bed * cut
  }

  static func surface() -> SCNGeometry {
    let width = 280
    let depth = 158
    var points = [SCNVector3]()
    var normals = [SCNVector3]()
    var indices = [Int32]()
    for j in 0...depth {
      for i in 0...width {
        let x = Double(i) / 10 - 14
        let z = Double(j) / 10 - 13
        let dx = height(x - 0.04, z) - height(x + 0.04, z)
        let dz = height(x, z - 0.04) - height(x, z + 0.04)
        let length = sqrt(dx * dx + dz * dz + 0.0064)
        points.append(SCNVector3(x, height(x, z), z))
        normals.append(SCNVector3(dx / length, 0.08 / length, dz / length))
        if i < width && j < depth {
          let a = Int32(points.count - 1)
          let b = a + Int32(width + 1)
          indices += [a, b, a + 1, b, b + 1, a + 1]
        }
      }
    }
    let mesh = SCNGeometry(
      sources: [SCNGeometrySource(vertices: points), SCNGeometrySource(normals: normals)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let grass = SCNMaterial()
    grass.name = "meadow"
    grass.lightingModel = .lambert
    grass.shaderModifiers = [
      .surface: """
      #pragma arguments
      float frost;
      float russet;
      float3 resident0;
      float3 resident1;
      float3 resident2;
      float3 resident3;
      float3 resident4;

      #pragma body
      float3 pt=(scn_frame.inverseViewTransform * float4(_surface.position,1)).xyz;
      float2 uv=pt.xz;
      float grain=fract(sin(dot(floor(uv*96.0),float2(8.17,4.18)))*26491.723);
      float mottling=cos(uv.x*8.4+sin(uv.y*12.2))*sin(uv.y*6.5)+0.5*sin(19.7*uv.x+10.5*uv.y);
      float path=abs(uv.y-mix(0.14*sin(1.21*uv.x+0.45)+0.095*sin(0.67*uv.x),0.69,smoothstep(5.97,6.62,uv.x)));
      float road=1.0-smoothstep(0.29,0.51,path+0.046*mottling+0.06*grain);
      float3 meadow=mix(float3(0.06,0.121,0.036),float3(0.287,0.36,0.095),0.52+0.22*mottling+0.14*cos(1.7*uv.x));
      float3 clay=float3(0.42,0.256,0.117)*(1.0+0.08*mottling);
      meadow=mix(meadow,float3(0.32,0.14,0.03)*(0.77+0.17*mottling),russet*0.58);
      float3 ground=mix(meadow,clay,road)*(0.81+0.38*grain);
      _surface.diffuse.rgb=mix(ground,float3(0.75,0.83,0.96)*(0.93+0.055*mottling),frost*(1.0-0.64*road));
      float3 residents[5]={resident0,resident1,resident2,resident3,resident4};
      float shade=1.0;
      for(int i=0;i<5;i++){
        float3 delta=(pt-residents[i])*float3(2.45,4.0,3.85);
        shade*=1.0-0.69*exp(-2.1*dot(delta,delta));
      }
      float2 walls[5]={float2(-7.58,-1.72),float2(-0.88,-2.24),float2(2.65,-2.85),float2(3.36,-5.76),float2(-3.6,-6.28)};
      float widths[5]={1.7,1.55,1.17,1.02,1.29};
      for(int i=0;i<5;i++){
        float2 d=max(abs(uv-walls[i])-float2(widths[i],1.0),float2(0.0));
        shade*=1.0-0.58*exp(-5.0*dot(d,d));
      }
      _surface.diffuse.rgb*=shade;
      """
    ]
    mesh.materials = [grass]
    return mesh
  }
}

extension Landscape {
  func banks() {
    let bank = Node()
    let palette = ["6A6560", "827F72", "908473", "5D6966", "A09A89", "5F703D", "768744", "485838"]
      .map { hex in
        let m = SCNMaterial()
        m.diffuse.contents = color(hex)
        m.granite()
        m.shaderModifiers?[.geometry] = """
          #pragma body
          float3 v=_geometry.position.xyz;
          float rough=0.018*sin(v.x*17+cos(v.z*13))*sin(v.y*19+v.z*21)+0.009*cos(v.x*36+v.z*18);
          _geometry.position.xyz+=rough*_geometry.normal;
          """
        m.lightingModel = .lambert
        return m
      }
    func stone(_ x: Double, _ y: Double, _ z: Double, _ size: Double, moss: Bool) {
      let blob = bank.ball(x, y, z, size, 0.7 * size, 0.85 * size, "72716A")
      blob.eulerAngles = SCNVector3(rand() * 0.55, rand() * 3, rand() * 0.72 - 0.36)
      blob.geometry?.firstMaterial = palette[Int(rand() * 5)]
      if moss {
        for _ in 0...3 {
          let tuft = bank.ball(
            x + (rand() - 0.5) * size, y + 0.48 * size, z + (rand() - 0.5) * size, 0.44 * size,
            0.185 * size, 0.43 * size, "76914B")
          tuft.geometry?.firstMaterial = palette[5 + Int(rand() * 3)]
        }
      }
    }
    for _ in 0..<210 {
      let x = rand() * 24 - 12
      if abs(x - 4.6) < 1.23 || abs(x + 6.3) < 0.79 || abs(x + 4) < 0.64 { continue }
      let z = Ground.shore(x) + rand() * 0.54 - 0.1
      let size = 0.08 + pow(rand(), 2) * 0.42
      stone(x, -0.23 + rand() * 0.08, z, size, moss: rand() < 0.43)
    }
    for side in [-1.0, 1] {
      for _ in 0..<48 {
        let z = rand() * 4 - 3
        stone(
          Ground.channel(z) + side * (0.86 + rand() * 0.21), -0.14, z, 0.12 + rand() * 0.26,
          moss: rand() < 0.5)
      }
    }
    for _ in 0..<200 {
      let x = rand() * 20 - 10
      let z = Ground.lane(x) + (rand() - 0.5) * 0.86
      if abs(x - 4.6) < 1.45 { continue }
      let p = bank.ball(
        x, Ground.height(x, z) + 0.003, z, 0.04 + rand() * 0.15, 0.018, 0.048 + rand() * 0.085,
        "908679")
      p.geometry?.firstMaterial = palette[Int(rand() * 5)]
    }
    // Outcrops rise above the pebble line. Leave a cove below the wheel
    // and breaks in the sill where the millstream and piers enter the pond.
    let layoutSeed = seed
    defer { seed = layoutSeed }
    for (x, z, size) in [
      (-8.25, 1.76, 0.78), (-7.98, 2.17, 0.52), (-7.74, 2.42, 0.44), (-7.72, 2.81, 0.53),
      (-7.08, 3.13, 0.37), (-7.1, 3.49, 0.49), (-6.67, 3.72, 0.31),
      (-5.06, 1.27, 0.42), (-2.75, 1.38, 0.56), (-2.15, 1.54, 0.32),
      (-1.04, 1.15, 0.43), (0.41, 1.4, 0.32), (1.37, 1.13, 0.38), (2.21, 1.48, 0.65),
      (2.78, 1.49, 0.42), (3.34, 1.29, 0.31), (6.36, 1.31, 0.35), (6.79, 1.28, 0.54),
      (-5.75, 7.99, 0.67), (-5.08, 8.36, 0.59), (-4.38, 8.49, 0.4), (-3.82, 8.94, 0.38),
      (5.35, 8.14, 0.47), (4.83, 8.51, 0.6), (4.17, 8.95, 0.57),
    ] {
      let y = -0.205 + size * 0.17
      stone(x, y, z, size, moss: true)
      for _ in 0..<5 {
        let angle = rand() * Double.pi * 2
        let r = size * (rand() * 0.54 + 0.72)
        stone(
          x + r * cos(angle), -0.245, z + 0.72 * r * sin(angle), size * (0.18 + rand() * 0.27),
          moss: rand() < 0.24)
      }
    }
    root.addChildNode(bank.flattenedClone())
  }
}
