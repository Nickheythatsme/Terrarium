import SceneKit
import Village

/// Cool air pools in the stream hollow. Separate depth layers let a passing
/// branch, the stone terraces and each line of firs interrupt the drift.
final class ValleyMist {
  private let material = SCNMaterial()
  let node: Node

  init() {
    var points = [SCNVector3]()
    var uv = [CGPoint]()
    var indices = [Int32]()
    // Translucent layers share a single draw, in back-to-front order.
    for (x, y, z, width, height) in [
      (4.3, 4.4, -14.6, 23.0, 3.45),
      (0.0, 3.1, -12.9, 29.0, 4.28),
      (6.1, 3.98, -11.8, 18.3, 4.65),
      (6.5, 2.77, -9.15, 10.8, 4.1),
      (-4.6, 2.91, -8.7, 14.5, 3.95),
      (5.7, 2.21, -7.6, 6.6, 3.24),
      (5.3, 1.36, -5.28, 4.7, 1.81),
      (5.15, 0.81, -3.95, 3.7, 1.24)
    ] {
      let base = Int32(points.count)
      for dy in [-1.0, 1] {
        for dx in [-1.0, 1] {
          points.append(SCNVector3(x + width * dx / 2, y + height * dy / 2, z))
          uv.append(CGPoint(x: dx, y: dy))
        }
      }
      indices += [0, 1, 2, 1, 3, 2].map { base + Int32($0) }
    }
    let mist = SCNGeometry(
      sources: [.init(vertices: points), .init(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    material.lightingModel = .constant
    material.blendMode = .add
    material.writesToDepthBuffer = false
    material.shaderModifiers = [
      .fragment: """
      #pragma arguments
      float drift;
      float density;
      float daylight;
      #pragma transparent
      #pragma body
      float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
      float2 uv=_surface.diffuseTexcoord;
      float x=p.x+0.17*p.z-drift;
      float ridge=0.13*sin(x*1.53+p.z)+0.11*sin(3.22*x+0.79*drift);
      float curl=sin(2.91*x+1.1*p.z+2.4*uv.y)+0.53*cos(5.1*x+5.3*uv.y+drift);
      float y=uv.y-ridge*(1.0-abs(uv.y));
      float veil=(1.0-smoothstep(0.03,1.0,abs(y)))*(1.0-smoothstep(0.18,1.0,abs(uv.x)));
      float depth=smoothstep(3.7,11.2,-p.z);
      float alpha=density*veil*(0.8+0.15*curl)*(0.29+0.71*depth);
      float3 air=mix(float3(0.041,0.165,0.325),float3(0.37,0.52,0.61),daylight);
      _output.color=float4(air*alpha,alpha);
      """
    ]
    mist.materials = [material]
    node = Node(geometry: mist)
    node.name = "ambient glow"
    node.castsShadow = false
    node.categoryBitMask = 2
    node.renderingOrder = 4
    node.opacity = 0.92
  }

  func update(_ t: Double, daylight: Double, weather: Weather) {
    let dusk = 1 - daylight
    let moisture = weather.drizzle * 0.19 + weather.snowfall * 0.08
    let weight = 0.08 + 0.32 * dusk + moisture + 0.025 * sin(t * 0.032)
    material.setValue(Float(0.046 * t + 0.24 * sin(t * 0.063)), forKey: "drift")
    material.setValue(Float(weight), forKey: "density")
    material.setValue(Float(daylight), forKey: "daylight")
  }
}
