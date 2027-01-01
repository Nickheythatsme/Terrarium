import SceneKit
import Village

extension Node {
  func shelfBundle(_ trim: String) {
    for i in 0..<3 {
      box(0, Double(i - 1) * 0.043, 0, 0.54, 0.041, 0.153, i == 2 ? trim : "AA7043")
    }
    for side in [-1.0, 1] {
      box(side * 0.195, 0, 0, 0.018, 0.138, 0.164, "D7B376")
    }
  }

  func mountShelf(_ project: Project, fitter: Person?, stage: Int) {
    let x = project.shelfPost.x - project.site.x
    if let worker = fitter {
      let stool = add(worker.destination.x - project.site.x, 0.18, 2.04)
      stool.name = "Joiner's step"
      for side in [-1.0, 1] {
        stool.box(side * 0.145 - 0.065, 0.147, 0, 0.061, 0.304, 0.29, "895836")
          .eulerAngles.z = side * 0.12
      }
      stool.box(0.15, 0.31, 0, 0.82, 0.051, 0.36, "C79662")
      for z in [-0.1, 0.1] {
        stool.box(0.27, 0.17, z, 0.46, 0.055, 0.045, "754A31").eulerAngles.z = 0.55
      }
      stool.box(0, 0.12, 0, 0.32, 0.047, 0.045, "794B30")
      if stage < 2 { stool.add(0, 0.065, 0.34).shelfBundle(worker.coat) }
    }
    guard stage > 0 else { return }
    let mount = add(x, 1.12, 1.38)
    mount.name = "Swallow shelf"
    mount.box(0, -0.126, -0.13, 0.451, 0.248, 0.26, "68412E")
    mount.nestingShelf(stage: stage, trim: project.shelf?.trim ?? fitter?.coat ?? "895836")
  }
}
