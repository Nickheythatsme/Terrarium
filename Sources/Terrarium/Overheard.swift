import AppKit
import Village

/// A quiet subtitle while following one neighbour. The whole scene stays draggable.
final class Overheard: NSView {
  private var line = NSAttributedString()
  private var textBounds = NSRect.zero
  private var lastWidth = CGFloat.zero

  override func hitTest(_ point: NSPoint) -> NSView? { nil }

  func show(_ chat: Conversation?, at time: Double, in view: NSView) {
    guard let chat else { isHidden = true; return }
    isHidden = false
    let name = chat.speaker(at: time)
    let words = "   “" + chat.line(at: time) + "”"
    guard name + words != line.string || lastWidth != view.bounds.width else { return }
    lastWidth = view.bounds.width
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.lineSpacing = 3
    let sentence = NSMutableAttributedString(string: name, attributes: [
      .font: NSFont.systemFont(ofSize: 15, weight: .semibold),
      .foregroundColor: color("F1C785"), .paragraphStyle: style])
    let base = NSFont.systemFont(ofSize: 18)
    let face = base.fontDescriptor.withDesign(.serif) ?? base.fontDescriptor
    sentence.append(NSAttributedString(string: words, attributes: [
      .font: NSFont(descriptor: face, size: 18) ?? base,
      .foregroundColor: color("FFF3DB"), .paragraphStyle: style]))
    line = sentence
    let width = max(100, min(700, lastWidth - 78))
    let size = line.boundingRect(with: NSSize(width: width, height: 180),
      options: [.usesLineFragmentOrigin, .usesFontLeading]).size
    textBounds = NSRect(x: 20, y: 12, width: ceil(size.width) + 2, height: ceil(size.height) + 2)
    frame = NSRect(x: floor((lastWidth - textBounds.width - 40) / 2), y: 26,
                   width: textBounds.width + 40, height: textBounds.height + 24)
    needsDisplay = true
  }

  override func draw(_ dirtyRect: NSRect) {
    let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 13, yRadius: 13)
    color("161C1D").withAlphaComponent(0.88).setFill()
    shape.fill()
    color("EDC384").withAlphaComponent(0.38).setStroke()
    shape.stroke()
    line.draw(with: textBounds, options: [.usesLineFragmentOrigin, .usesFontLeading])
  }
}
