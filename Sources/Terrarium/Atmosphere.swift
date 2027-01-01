import AppKit
import SceneKit

extension Node {
  // Premultiplied radial sprite for suspended smoke, lantern scatter and pollen.
  static let softSpot: NSImage = {
    let image = NSImage(size: NSSize(width: 128, height: 128))
    image.lockFocus()
    NSGradient(colors: [
      NSColor.white, NSColor.white.withAlphaComponent(0.64), NSColor.white.withAlphaComponent(0.23),
      NSColor.white.withAlphaComponent(0.048), NSColor.white.withAlphaComponent(0),
    ])!.draw(in: NSRect(x: 0, y: 0, width: 128, height: 128), relativeCenterPosition: .zero)
    image.unlockFocus()
    return image
  }()
  @discardableResult func haze(
    _ x: Double, _ y: Double, _ z: Double, _ width: Double, _ tint: String, _ opacity: Double
  ) -> Node {
    let n = add(x, y, z, SCNPlane(width: width, height: width))
    let m = n.geometry!.firstMaterial!
    m.lightingModel = .constant
    m.diffuse.contents = Node.softSpot
    m.multiply.contents = color(tint)
    m.writesToDepthBuffer = false
    m.blendMode = .add
    m.isDoubleSided = true
    n.castsShadow = false
    n.opacity = opacity
    n.renderingOrder = 8
    n.categoryBitMask = 2
    return n
  }

  func contact(
    _ x: Double, _ y: Double, _ z: Double, width: Double, depth: Double, opacity: Double = 0.62
  ) {
    let spot = haze(x, y, z, width, "170F18", opacity)
    spot.eulerAngles.x = -.pi / 2
    spot.scale.y = depth / width
    spot.geometry?.firstMaterial?.blendMode = .alpha
    spot.renderingOrder = 1
  }

  func frontage(_ width: Double, _ bakery: Bool) {
    let w = width / 2
    let wood = "694332"
    for side in [-1.0, 1] {
      box(side * w, 0.42, 0.98, 0.18, 0.81, 0.15, "7D6857")
      box(side * (w - 0.24), 1.48, 0.99, 0.105, 0.66, 0.085, wood).eulerAngles.z = -side * 0.79
      box(0.62 + side * 0.516, 1.06, 0.994, 0.18, 0.81, 0.066, "58655B")
      for k in 0...2 {
        box(0.62 + side * 0.516, 0.77 + Double(k) * 0.29, 1.034, 0.18, 0.035, 0.04, wood)
      }
    }
    for i in 0..<6 {
      box(-0.814 + Double(i) * 0.105, 0.8, 0.992, 0.095, 1.23, 0.044, bakery ? "A96531" : "506563")
    }
    for x in [-0.908, -0.196] { box(x, 0.77, 1, 0.083, 1.28, 0.102, wood) }
    box(-0.552, 1.44, 1, 0.84, 0.089, 0.11, wood)
    for a in [-0.092, 0.092] {
      for b in [-0.094, 0.094] {
        box(-0.55 + a, 1.16 + b, 1.02, 0.15, 0.151, 0.02, "FFD487")
      }
    }
    for k in 0..<3 {
      box(
        -width * 0.29, 2.87 + Double(k) * 0.16, -0.3, 0.41, 0.15, 0.43, k == 2 ? "B8A491" : "83675D"
      )
    }
    box(-width * 0.29, 3.29, -0.3, 0.53, 0.1, 0.54, "AF9785")
    haze(0.62, 1.07, 1.23, 2.15, "FF922C", 0.22)
    haze(-0.56, 1.08, 1.13, 1.4, "FF9D34", 0.14)
    if bakery {
      box(0.58, 1.11, 1.18, 1.24, 0.73, 0.042, "FFD487")
      for i in 0..<2 {
        box(0.56, 0.76 + Double(i) * 0.34, 1.29, 1.31, 0.066, 0.28, wood)
        for k in 0..<5 {
          let loaf = ball(
            0.08 + Double(k) * 0.238, 0.855 + Double(i) * 0.34, 1.345, 0.114, 0.081, 0.103, "EB9D47"
          )
          loaf.geometry?.firstMaterial?.emission.contents = color("AD5E19")
        }
      }
      haze(0.19, 1.24, 1.91, 3.1, "FF8B22", 0.14)
      haze(-0.79, 0.73, 1.91, 1.9, "FFB456", 0.1)
    }
  }
}

extension SCNMaterial {
  func grain() {
    shaderModifiers = [
      .surface: """
      #pragma body
      float3 xyz=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
      float s=xyz.x+xyz.z*0.8;
      float h=xyz.y+0.25*xyz.z;
      float speckle=fract(sin(dot(floor(xyz*143.0),float3(7.63,5.37,9.94)))*24893.723);
      float rings=sin(h*81.0+2.0*sin(4.0*s+7.0*h)+0.7*sin(12.0*s+13.0*h));
      float stain=sin(15.0*h+sin(8.0*s))*cos(13.2*s+sin(9.0*h));
      _surface.diffuse.rgb*=0.9+0.16*speckle+0.086*rings+0.092*stain;
      """
    ]
  }
}
