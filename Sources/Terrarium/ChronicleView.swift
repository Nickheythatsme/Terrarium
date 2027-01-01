import AppKit
import Village

/// A page held open at the instant the reader arrived. New entries appear
/// on the next opening, keeping the reader's place as the village moves.
final class ChronicleView: NSView {
  let landing: Bool
  private let scroll = NSScrollView()
  let page: NSTextView = ChroniclePage()
  private let ink = color("FFF2D8")
  private let brass = color("EDC384")
  private let paper = color("E1D7C4")

  static func serif(_ size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    guard let face = base.fontDescriptor.withDesign(.serif) else { return base }
    return NSFont(descriptor: face, size: size) ?? base
  }

  init(frame: NSRect, world: World, landing: Bool = false) {
    self.landing = landing
    super.init(frame: frame)
    autoresizingMask = landing ? [.height, .maxXMargin] : [.height, .minXMargin]
    wantsLayer = true
    layer?.cornerRadius = 15
    layer?.masksToBounds = true
    layer?.backgroundColor = color("1E201D").withAlphaComponent(0.96).cgColor
    layer?.borderColor = brass.withAlphaComponent(0.29).cgColor
    layer?.borderWidth = 1

    // Keep the heading and keyboard hint visible when reading older years.
    func label(_ value: String, font: NSFont, tone: NSColor, x: CGFloat, top: CGFloat) {
      let text = NSTextField(labelWithString: value)
      text.font = font
      text.textColor = tone
      text.sizeToFit()
      text.frame.origin = NSPoint(x: x, y: bounds.height - top - text.frame.height)
      text.autoresizingMask = [.minYMargin]
      addSubview(text)
    }
    label(
      "MILLPOND    /    YEAR \(world.year + 1)", font: .systemFont(ofSize: 11, weight: .semibold),
      tone: brass, x: 23, top: 21)
    label(
      landing ? "T   Close" : "K   Close", font: .systemFont(ofSize: 12, weight: .medium),
      tone: paper, x: bounds.width - 78, top: 20)
    let bank = world.reedReserve != nil ? "The reed bank"
      : world.projects.contains(where: { $0.isBoathouse }) ? "Reed Boathouse" : "The east bank"
    label(landing ? bank : "Village chronicle", font: Self.serif(27, weight: .medium), tone: ink, x: 22, top: 40)
    let rule = NSView(
      frame: NSRect(x: 25, y: bounds.height - 90, width: bounds.width - 50, height: 1))
    rule.autoresizingMask = [.minYMargin, .width]
    rule.wantsLayer = true
    rule.layer?.backgroundColor = brass.withAlphaComponent(0.35).cgColor
    addSubview(rule)

    scroll.frame = NSRect(x: 0, y: 9, width: bounds.width, height: max(1, bounds.height - 100))
    scroll.autoresizingMask = [.width, .height]
    scroll.drawsBackground = false
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.scrollerKnobStyle = .light
    addSubview(scroll)
    page.frame = NSRect(origin: .zero, size: scroll.contentSize)
    page.drawsBackground = false
    page.isEditable = false
    page.isSelectable = false
    page.isVerticallyResizable = true
    page.isHorizontallyResizable = false
    page.autoresizingMask = [.width]
    page.textContainerInset = NSSize(width: 20, height: 19)
    page.textContainer?.widthTracksTextView = true
    scroll.documentView = page
    page.textStorage?.setAttributedString(entries(world))
    page.scrollToBeginningOfDocument(nil)
  }

  required init?(coder: NSCoder) { nil }

  private func entries(_ world: World) -> NSAttributedString {
    let result = NSMutableAttributedString()
    func paragraph(
      _ text: String, _ font: NSFont, _ tone: NSColor, after: CGFloat,
      tracking: CGFloat = 0, divider: Bool = false
    ) {
      let style = NSMutableParagraphStyle()
      style.lineSpacing = 2
      style.paragraphSpacing = after
      if divider { style.alignment = .center }
      result.append(
        NSAttributedString(
          string: text + "\n",
          attributes: [
            .font: font, .foregroundColor: tone, .paragraphStyle: style, .kern: tracking,
          ]))
    }
    let small = NSFont.systemFont(ofSize: 11, weight: .semibold)
    let body = Self.serif(16)
    if landing {
      let chapters = world.landingStory
      guard !chapters.isEmpty else {
        paragraph("The empty bank", Self.serif(20, weight: .medium), ink, after: 6)
        paragraph("When the village decides what to do with the east bank, its story will start here.", body, paper, after: 0)
        return result
      }
      let print = NSTextAttachment()
      print.image = landingPrint(world)
      print.bounds = NSRect(x: 0, y: 0, width: 326, height: 92)
      result.append(NSAttributedString(attachment: print))
      paragraph("", small, brass, after: 12)
      var previousDay: Int?
      for chapter in chapters {
        if chapter.day != previousDay {
          paragraph("DAY \(chapter.day)", small, brass, after: 5, tracking: 1.1)
          previousDay = chapter.day
        }
        paragraph(chapter.title, Self.serif(20, weight: .medium), ink, after: 5)
        paragraph(chapter.text, body, paper, after: 19)
      }
      return result
    }
    let records = world.chronicleEntries
    if records.isEmpty {
      paragraph("The first page", Self.serif(20, weight: .medium), ink, after: 6)
      paragraph(
        "As neighbours share gifts and build together, their stories will gather here.",
        body, paper, after: 0)
    }
    var lastVisit = world.lastVisit
    for entry in records.reversed() {
      if let cutoff = lastVisit, entry.time <= cutoff {
        paragraph(
          "—   Reopened here   —", .systemFont(ofSize: 13, weight: .medium), brass,
          after: 23, tracking: 0.45, divider: true)
        lastVisit = nil
      }
      paragraph(
        "DAY \(entry.day)    ·    \(entry.kind.uppercased())", small, brass,
        after: 5, tracking: 1.1)
      paragraph(entry.title, Self.serif(20, weight: .medium), ink, after: 5)
      paragraph(entry.text, body, paper, after: 25)
    }
    return result
  }
}

/// A click on the page must not take the village's keyboard controls away.
private final class ChroniclePage: NSTextView {
  override var acceptsFirstResponder: Bool { false }
  override func mouseDown(with event: NSEvent) {}
}
