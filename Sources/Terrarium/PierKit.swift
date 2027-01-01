import AppKit
import SceneKit

extension SCNNode {
  /// Same oil lamp as the one on the skiff. The broader foot sits on the
  /// pier's low oak stand and the globe centres on the pond's reflected light.
  func pierLamp() {
    skiffLamp()
    guard let lamp = childNode(withName: "Skiff lantern", recursively: false) else { return }
    lamp.name = "Pier lantern"
    lamp.position = SCNVector3(-4.627, 0.546, 5.00)
    lamp.scale = SCNVector3(1.45, 1.075, 1.45)
    lamp.eulerAngles.y = 0.52
  }

  /// The cooper tapers each stave so its upper edge meets the flared lip.
  /// All tackle is packed behind the rim, away from the walking lane.
  func pierCreel() {
    let basket = add(-4.12, 0.135, 5.16)
    basket.name = "Fishing creel"
    basket.eulerAngles.y = 0.94
    let kit = SCNNode()
    func finish(_ hex: String, sheen: String? = nil) -> SCNMaterial {
      let m = SCNMaterial()
      m.diffuse.contents = color(hex)
      m.emission.contents = color(hex)
      m.emission.intensity = 0.21
      if let sheen {
        m.lightingModel = .blinn
        m.specular.contents = color(sheen)
        m.shininess = 0.34
      }
      return m
    }
    let brass = finish("D0974D", sheen: "FFDF92")
    let iron = finish("49382F", sheen: "AD8764")
    let leather = finish("8F4D2C")
    let oak = ["946039", "AE7644", "B7804A", "8F5A3C", "BB8557"].map { finish($0) }
    for wood in oak {
      wood.shaderModifiers = [
        .surface: """
        #pragma body
        float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1.0)).xyz;
        float a=atan2(p.x+4.12,p.z-5.16);
        float grain=sin(133.0*a+1.4*sin(26.0*a+7.0*p.y));
        float patina=(0.76+0.14*grain+0.09*cos(83.0*a-4.0*p.y))*(0.65+0.35*smoothstep(0.155,0.285,p.y));
        _surface.diffuse.rgb*=patina;
        _surface.emission.rgb*=patina;
        """
      ]
    }
    func mount(_ shape: SCNGeometry, _ m: SCNMaterial, _ x: Double, _ y: Double, _ z: Double)
      -> SCNNode
    {
      shape.firstMaterial = m
      let n = SCNNode(geometry: shape)
      n.position = SCNVector3(x, y, z)
      kit.addChildNode(n)
      return n
    }
    func ring(_ y: Double, _ radius: Double, _ height: Double, _ m: SCNMaterial) {
      let hoop = SCNTube(innerRadius: radius - 0.012, outerRadius: radius, height: height)
      hoop.radialSegmentCount = 28
      _ = mount(hoop, m, 0, y, 0)
    }
    let vessel = SCNCone(topRadius: 0.166, bottomRadius: 0.129, height: 0.239)
    vessel.radialSegmentCount = 28
    _ = mount(vessel, finish("38221A"), 0, 0.123, 0)
    let path = NSBezierPath()
    path.move(to: NSPoint(x: -0.029, y: 0))
    path.line(to: NSPoint(x: 0.029, y: 0))
    path.line(to: NSPoint(x: 0.038, y: 0.303))
    path.line(to: NSPoint(x: -0.038, y: 0.303))
    path.close()
    for i in 0..<14 {
      let angle = Double(i) * .pi / 7
      let stave = SCNShape(path: path, extrusionDepth: 0.019)
      stave.chamferRadius = 0.0025
      let piece = mount(stave, oak[i % oak.count], 0.132 * sin(angle), 0, 0.132 * cos(angle))
      piece.eulerAngles = SCNVector3(0.137, angle, 0)
      for (r, h) in [(0.154, 0.044), (0.182, 0.245)] {
        let stud = SCNSphere(radius: 0.0065)
        stud.segmentCount = 6
        _ = mount(stud, brass, r * sin(angle), h, r * cos(angle))
      }
    }
    ring(0.044, 0.155, 0.026, iron)
    ring(0.245, 0.183, 0.028, iron)
    ring(0.258, 0.184, 0.005, brass)
    ring(0.298, 0.189, 0.013, oak[2])
    for sign in [-1.0, 1] {
      let pin = SCNCylinder(radius: 0.016, height: 0.04)
      pin.radialSegmentCount = 10
      mount(pin, brass, sign * 0.181, 0.245, 0).eulerAngles.z = .pi / 2
    }

    // A swinging half hoop with a thick leather handhold.
    func bail(_ k: Int) -> SIMD3<Float> {
      let a = Float(k) * .pi / 16
      return [0.19 * cos(a), 0.245 + 0.262 * sin(a), -0.045 * sin(a)]
    }
    for k in 0..<16 {
      let a = bail(k)
      let b = bail(k + 1)
      let grip = (6..<10).contains(k)
      let cable = SCNCylinder(
        radius: grip ? 0.015 : 0.0075, height: Double(simd_distance(a, b)) + 0.004)
      cable.radialSegmentCount = 7
      let link = mount(cable, grip ? leather : brass, 0, 0, 0)
      link.simdPosition = (a + b) / 2
      link.simdOrientation = simd_quatf(from: [0, 1, 0], to: simd_normalize(b - a))
    }
    // A spare painted float and a spool of flax line.
    let spool = SCNCylinder(radius: 0.045, height: 0.083)
    spool.radialSegmentCount = 12
    _ = mount(spool, finish("D8B77F"), 0.067, 0.282, -0.026)
    for h in [0.251, 0.32] {
      let end = SCNCylinder(radius: 0.052, height: 0.012)
      end.radialSegmentCount = 14
      _ = mount(end, oak[0], 0.067, h, -0.026)
    }
    _ = mount(SCNCylinder(radius: 0.014, height: 0.026), brass, 0.067, 0.336, -0.026)
    kit.ball(-0.067, 0.291, 0.063, 0.043, 0.064, 0.043, "F2DEAD")
    kit.ball(-0.067, 0.322, 0.063, 0.044, 0.046, 0.044, "F05128")
    kit.box(-0.067, 0.375, 0.063, 0.014, 0.064, 0.014, "FEBC52")
    basket.addChildNode(kit.flattenedClone())
  }
}
