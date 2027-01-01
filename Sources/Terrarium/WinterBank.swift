import SceneKit
import Village

extension WinterLamp {
  var hookPosition: SCNVector3 {
    SCNVector3(point.x, Ground.height(point.x, point.z) + 0.718, point.z)
  }
}

/// The support is waiting when its maker arrives. The lamp itself stays
/// attached to the hand until the hang animation has completely settled.
final class WinterBank {
  let root = Node()
  private var display = [String: WinterLamp]()
  private var mounts = [String: Node]()

  func update(_ world: World) {
    if world.season != .winter && mounts.isEmpty { return }
    let installed = world.winterLights
    let inProgress = world.people.compactMap { $0.lampWork?.lamp }
    let all = installed + inProgress
    for key in Array(mounts.keys) where !all.contains(where: { $0.maker == key }) {
      mounts.removeValue(forKey: key)?.removeFromParentNode()
      display.removeValue(forKey: key)
    }
    for lamp in all {
      if mounts[lamp.maker] == nil {
        let hook = Node()
        hook.name = lamp.maker
        hook.position = lamp.hookPosition
        root.addChildNode(hook)
        let iron = "564535"
        let peg = hook.add(
          0.214, -0.37, 0, SCNCone(topRadius: 0.022, bottomRadius: 0.044, height: 0.88), iron)
        peg.eulerAngles.z = -0.025
        for y in [-0.56, -0.06, 0.043] {
          hook.add(0.217, y, 0, SCNCylinder(radius: 0.038, height: 0.032), "C88A46")
        }
        hook.box(0.105, 0.028, 0, 0.275, 0.037, 0.042, iron)
        hook.box(0.149, -0.042, 0, 0.035, 0.19, 0.028, iron).eulerAngles.z = 0.81
        hook.add(0, 0.005, 0, SCNCylinder(radius: 0.012, height: 0.061), "AE7136")
        mounts[lamp.maker] = hook
      }
    }
    for lamp in installed {
      guard let hook = mounts[lamp.maker] else { continue }
      if display[lamp.maker] != lamp {
        let light = hook.add(0, 0, 0)
        light.name = "Dedication"
        light.winterLight(lamp)
        let pool = hook.haze(0, -0.692, 0, 1.36, "FF942E", 0.37)
        pool.eulerAngles.x = -.pi / 2
        display[lamp.maker] = lamp
      }
      let t = world.time + lamp.point.x
      if let light = hook.childNode(withName: "Dedication", recursively: false) {
        light.eulerAngles.z = 0.048 * sin(t * 2.7) + 0.017 * sin(t * 4.2)
        light.eulerAngles.y = 0.31 * sin(t * 0.62)
      }
    }
  }
}
