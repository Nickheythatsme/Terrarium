import SceneKit

extension Landscape {
  func pond() {
    let surface = root.box(0, -0.58, 14, 90, 0.7, 27, "38717B")
    let water = surface.geometry!.firstMaterial!
    water.shaderModifiers = [
      .fragment: """
      #pragma arguments
      float phase;
      float sun;
      #pragma body
      float3 w = (scn_frame.inverseViewTransform * float4(_surface.position,1.0)).xyz;
      float x=w.x, z=w.z, t=phase;
      float r = sin(29*z+1.7*t+sin(4*x+t)+sin(3*z)) + 0.54*sin(43*z+2*x-t)+0.34*sin(72*z-5*x+2*t);
      float q=x+0.16*r+0.09*sin(13*z+t);
      float sparkle=smoothstep(0.7,1.9,r);
      float glow=exp(-3.8*abs(q+1.4))+exp(-4.8*abs(q-3.1))+exp(-3.2*abs(q+5.6))+exp(-5.0*abs(q-6.2));
      float shore=smoothstep(1.0,6.0,z+0.35*r);
      float3 col=mix(float3(0.006,0.022,0.03),float3(0.013,0.083,0.114),shore)*(1.0+sun*1.5);
      col *= 0.92+0.13*r+0.1*sin(x*1.8+z*2.0+t);
      col += float3(0.04,0.089,0.12)*sparkle;
      col += float3(1.0,0.397,0.083)*glow*(0.27+0.82*sparkle)*(1.0-sun*0.88)*(1.0-smoothstep(3.5,10.0,z+r));
      _output.color.rgb=col;
      """
    ]
    self.water = water
  }
  func bridge() {
    for i in 0...24 {
      let a = Double(i) * Double.pi / 24
      let segment = root.add(4.6 + 1.51 * cos(a), -0.28 + 0.87 * sin(a), 0)
      segment.eulerAngles.z = atan2(0.87 * cos(a), -1.51 * sin(a))
      segment.box(0, -0.05, 0, 0.215, 0.26, 1.08, i % 3 == 0 ? "978875" : "BCAF95")
      for z in [-0.55, 0.55] { segment.box(0, -0.24, z, 0.21, 0.27, 0.16, "B9AA8D") }
    }
  }
  func lantern(_ x: Double, _ y: Double, _ z: Double) {
    root.box(x, y, z, 0.16, 0.28, 0.16, "FFD487")
    for h in [-0.16, 0.16] { root.box(x, y + h, z, 0.22, 0.06, 0.22, "452F24") }
    let n = root.add(x, y, z + 0.14)
    n.light = SCNLight()
    n.light?.type = .omni
    n.light?.color = color("FFAD52")
    n.light?.attenuationEndDistance = 2.5
    lamps.append(n.light!)
  }
}
