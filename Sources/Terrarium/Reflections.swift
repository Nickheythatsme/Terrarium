import AppKit
import SceneKit

/// A reflected camera below the surface. Exclude ground and water so they
/// don't occlude the buildings when seen from below the shoreline.
final class Reflection {
  let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
  let eye = Node()
  let texture = SCNMaterialProperty(contents: NSColor.black)
  lazy var queue = renderer.device?.makeCommandQueue()
  var buffers = [MTLTexture]()
  var current = 0
  var pending: MTLCommandBuffer?
  var displayed = 0
  var failed = 0
  var nextTime = -1.0
  var lastStage = [Int]()
  var lastAspect = 0.0
  init() {
    eye.camera = SCNCamera()
    eye.camera?.categoryBitMask = 1
    eye.camera?.zNear = 1
    eye.camera?.zFar = 85
    eye.camera?.fieldOfView = 25.4
    eye.position = SCNVector3(0, -7.61, 24)
    eye.look(at: SCNVector3(0, -0.82, 0))
    texture.wrapS = .clamp
    texture.wrapT = .clamp
    renderer.pointOfView = eye
  }
  func refresh(scene: SCNScene, time: Double, stages: [Int], aspect: Double) {
    if let pending {
      guard pending.status == .completed || pending.status == .error else { return }
      if pending.status == .completed {
        texture.contents = buffers[current]
        displayed += 1
      } else {
        failed += 1
      }
      self.pending = nil
    }
    guard time >= nextTime || stages != lastStage || abs(lastAspect - aspect) > 0.01 else { return }
    guard let device = renderer.device, let command = queue?.makeCommandBuffer() else { return }
    if renderer.scene == nil { renderer.scene = scene }
    let start = ProcessInfo.processInfo.systemUptime
    let width = max(128, min(1536, Int(round(320 * aspect))))
    let first = buffers.isEmpty
    if buffers.first?.width != width {
      let descriptor = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: .bgra8Unorm_srgb, width: width, height: 320, mipmapped: false)
      descriptor.usage = [.renderTarget, .shaderRead]
      descriptor.storageMode = .private
      let replacement = (0..<3).compactMap { _ in device.makeTexture(descriptor: descriptor) }
      guard replacement.count == 3 else { return }
      buffers = replacement
    }
    current = (current + 1) % buffers.count
    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = buffers[current]
    pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].storeAction = .store
    renderer.render(
      atTime: time, viewport: CGRect(x: 0, y: 0, width: width, height: 320), commandBuffer: command,
      passDescriptor: pass)
    command.commit()
    if first {
      command.waitUntilCompleted()
      if command.status == .completed {
        texture.contents = buffers[current]
        displayed += 1
      } else {
        failed += 1
      }
      if preview { print("Reflection ms:", (ProcessInfo.processInfo.systemUptime - start) * 1000) }
    } else {
      pending = command
    }
    lastStage = stages
    lastAspect = aspect
    nextTime = time + 0.32
  }
}
