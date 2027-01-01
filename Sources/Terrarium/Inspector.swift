import AppKit

extension NSTextView {
  /// Retain the original text and scroll position as village events arrive.
  func displayRecord(_ value: String) {
    guard string != value, let storage = textStorage else { return }
    let style = NSMutableParagraphStyle()
    style.lineSpacing = 2
    let paper = color("E9DFCD"), brass = color("EDC384")
    let body = ChronicleView.serif(15)
    let text = NSMutableAttributedString(string: value, attributes: [
      .paragraphStyle: style, .font: body, .foregroundColor: paper,
    ])
    let ns = value as NSString
    let header = ns.range(of: "\n").location
    if header != NSNotFound {
      text.addAttributes([.font: ChronicleView.serif(22, weight: .medium),
                          .foregroundColor: color("FFF2D8")], range: NSRange(location: 0, length: header))
    }
    if value.hasPrefix("REED BOATHOUSE\n") {
      let label = ns.range(of: "REED BOATHOUSE")
      text.addAttributes([.font: NSFont.systemFont(ofSize: 11, weight: .semibold),
                          .foregroundColor: brass, .kern: 1.2], range: label)
      let title = ns.range(of: "The skiff")
      if title.location != NSNotFound {
        text.addAttributes([.font: ChronicleView.serif(27, weight: .medium),
                            .foregroundColor: color("FFF2D8")], range: title)
      }
    }
    let end = ns.range(of: "\n", options: .backwards)
    if end.location != NSNotFound && value.hasSuffix("I  Close") {
      let start = NSMaxRange(end)
      text.addAttributes([.foregroundColor: brass, .font: NSFont.systemFont(ofSize: 12, weight: .medium)],
        range: NSRange(location: start, length: ns.length - start))
    }
    storage.setAttributedString(text)
  }
}
