import AppKit
import Village

/// A small two-ink illustration for the landing chapter. The drawing is
/// a snapshot, just like the text on the open page.
func landingPrint(_ world: World) -> NSImage {
  let building = world.projects.first { $0.isBoathouse }
  let planted = world.reedReserve?.planted != nil
  let flowering = world.reedReserve?.flowered != nil
  let blue = color("78BDD7")
  let oak = color("D19E64")
  let straw = color("FBE0A2")
  let shade = color("283D40")
  let paper = color("1E201D")
  return NSImage(size: NSSize(width: 326, height: 92), flipped: true) { _ in
    typealias XY = (CGFloat, CGFloat)
    func pen(_ ink: NSColor, _ width: CGFloat, _ points: XY...) {
      let path = NSBezierPath()
      path.lineCapStyle = .round
      path.lineJoinStyle = .round
      path.move(to: NSPoint(x: points[0].0, y: points[0].1))
      for (x, y) in points.dropFirst() { path.line(to: NSPoint(x: x, y: y)) }
      if width == 0 {
        path.close()
        ink.setFill()
        path.fill()
      } else {
        ink.setStroke()
        path.lineWidth = width
        path.stroke()
      }
    }
    func dot(_ ink: NSColor, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
      ink.setFill()
      NSBezierPath(ovalIn: NSRect(x: x-r, y: y-r, width: 2*r, height: 2*r)).fill()
    }
    func shine(_ x: CGFloat, _ y: CGFloat, _ ink: NSColor) {
      for i in 0..<8 {
        let f = CGFloat(i)
        let mid = x + 2 * sin(f * 4)
        let d = (9-f) * (0.42 + 0.2 * cos(f * 3))
        pen(ink.withAlphaComponent(0.84 - 0.09*f), 1, (mid-d, y+2*f), (mid+d, y+2*f))
      }
    }

    // Thin margins dissolve into the page.
    dot(straw, 83, 22, 9)
    dot(paper, 87, 19, 8)
    for (x, y) in [(49, 24), (109, 15), (129, 28), (264, 18), (63, 37)] {
      dot(straw, CGFloat(x), CGFloat(y), 0.8)
    }
    for i in 0..<51 {
      let t = CGFloat(i)
      let x = 12 + t * 6
      let h = 9 + 6 * cos(0.31*t) + 5 * sin(1.3*t) + 9 * sin(t*0.67)
      guard h > 3 else { continue }
      for j in 0..<5 {
        let y = 58 - h + CGFloat(j) * h * 0.19
        let w = h * (0.066 + CGFloat(j) * 0.036)
        pen(shade, 0, (x, y), (x-w, y+h*0.31), (x+w, y+h*0.31))
      }
    }
    for i in 1..<86 {
      let t = CGFloat(i)
      let x = 16 + 3.42*t
      let y = 60 + (10 + 9 * sin(t*1.94)) * sin(t * .pi / 86)
      pen(blue.withAlphaComponent(0.34), 0.68, (x-4, y), (x+7+5*cos(t), y))
    }
    shine(81, 60, straw)

    for side: CGFloat in [-1, 1] {
      for j in 0..<13 {
        let t = CGFloat(j)
        let x = 163 + side * (136 + 5*cos(4*t))
        let y = 70 - 6*cos(t)
        let dx = 19 * sin(t * 1.9)
        let h = 15 + 11*cos(t*1.6)
        pen(oak, 0.82, (x, y), (x+dx*0.3, y-h*0.6), (x+dx, y-h))
        if j % 4 == 0 { pen(straw, 2.8, (x+dx, y-h), (x+dx*1.18, y-h-4)) }
      }
    }

    guard let site = building else {
      reedPrint(planted: planted, flowering: flowering)
      shine(156, 66, oak)
      shine(237, 69, straw)
      if flowering { shine(204, 71, blue) }
      return true
    }
    let stage = site.pieces
    let roof = site.roof == "386B89" ? blue : color(site.roof).blended(withFraction: 0.39, of: straw)!
    let strake = site.commission?.savedPaint == nil ? roof : blue
    let fish = site.commission?.sign != nil

    // The gable faces the water, the right eave recedes towards the trees.
    if stage >= 1 {
      for x: CGFloat in [159, 174, 215, 230] {
        pen(oak, 3, (x, 62), (x, 72))
        pen(straw, 0.75, (x-1, 62), (x-1, 70))
      }
    }
    if stage >= 2 {
      pen(paper, 0, (152, 68), (177, 57), (254, 57), (226, 68))
      for y: CGFloat in [60, 63, 66, 68] {
        let a = 152 + (68-y)*2
        pen(oak, 1, (a, y), (a+75, y))
      }
    }
    if stage >= 3 {
      pen(oak, 2, (245, 57), (245, 29))
      pen(oak, 2, (188, 57), (188, 29))
    }
    if stage >= 4 {
      for x: CGFloat in [165, 222] { pen(oak, 3, (x, 63), (x, 34)) }
    }
    if stage >= 5 { pen(straw, 1.5, (165, 34), (222, 34), (245, 29), (188, 29)) }
    if stage >= 6 {
      pen(oak, 1.5, (165, 34), (194, 10), (222, 34))
      pen(oak, 1.5, (194, 10), (217, 6), (245, 29))
    }
    if stage >= 8 {
      pen(paper, 0, (166, 62), (166, 34), (194, 10), (222, 34), (222, 62))
      for x in stride(from: 171, through: 219, by: 4) {
        let a = CGFloat(x)
        pen(oak.withAlphaComponent(0.38), 0.75, (a, 13 + abs(a-194)*0.79), (a, 59))
      }
      pen(straw, 1.7, (165, 34), (222, 34))
    }
    if stage >= 9 {
      pen(shade, 0, (222, 34), (245, 29), (245, 57), (222, 63))
      for i in 0...6 {
        let x = CGFloat(i)*3.8
        pen(oak, 0.75, (222+x, 34-x*0.21), (222+x, 63-x*0.26))
      }
    }
    if stage >= 11 { pen(roof, 3, (159, 37), (194, 9)) }
    if stage >= 12 {
      pen(roof.withAlphaComponent(0.65), 0, (193, 9), (218, 5), (251, 31), (228, 37))
      for j in 0...5 {
        let t = CGFloat(j)
        let x = 194 + t*6.7
        let y = 9 + t*5.4
        pen(roof, 1.1, (x, y), (x+24, y-4-t*0.35))
      }
      pen(straw, 1.35, (158, 37), (194, 8), (229, 37))
    }
    if stage >= 13 {
      for x: CGFloat in [171, 216] {
        pen(roof, 8, (x, 39), (x, 57))
        for y: CGFloat in [40, 56] { pen(oak, 1.2, (x-4, y), (x+4, y)) }
        let sign: CGFloat = x < 194 ? 1 : -1
        switch site.design?.eaves {
        case .lanterns where stage >= 14:
          pen(oak, 1, (x, 34), (x, 38))
          dot(straw, x, 40, 2.35)
          shine(x, 65, straw)
        case .flowering where stage >= 15:
          pen(oak, 2, (x-5, 40), (x+5, 40))
          for i in 0..<8 {
            let t = CGFloat(i)
            dot(i % 2 == 0 ? straw : color("E89A7A"), x + sign * (4 - t*1.5), 37 + max(0, t-4)*3, 1.5)
          }
        case .carved:
          pen(straw, 1.4, (x, 47), (x + 2*sign, 41), (x + 10*sign, 37), (x, 37))
        default: break
        }
      }
      if fish {
        pen(oak, 5, (186, 34), (202, 34))
        pen(paper, 0, (187, 32), (192, 34), (196, 32), (201, 34), (196, 36), (192, 34), (187, 36))
      }
    }
    if stage >= 14 {
      for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(194, 23, 4), (191, 46, 8)] {
        dot(straw, x, y, r)
        pen(paper, 1, (x-r, y), (x+r, y))
        pen(paper, 1, (x, y-r), (x, y+r))
      }
      shine(191, 69, straw)
    }
    if stage >= 15, let pact = site.netPact {
      // Leave the skiff and the two lit windows clear. The line hangs
      // between the near corner of the slip and a peg above the water.
      pen(oak, 2.4, (132, 37), (133, 66))
      pen(straw, 0.8, (131, 38), (132, 61))
      pen(straw, 1.1, (130, 38), (134, 38))
      func knot(_ col: Int, _ row: Int) -> XY {
        let u = CGFloat(col) / 8
        let v = CGFloat(row) / 4
        let bow = sin(.pi * u)
        return (132 + 33*u + v*(1-3*u), 40 - 3*u + 15*v + (5+v)*bow)
      }
      for row in 0..<4 {
        for col in stride(from: row % 2, through: 8, by: 2) {
          let start = knot(col, row)
          if col > 0 { pen(blue, 0.75, start, knot(col-1, row+1)) }
          if col < 8 { pen(straw, 0.75, start, knot(col+1, row+1)) }
        }
      }
      for (col, tint) in [(2, pact.firstColour), (6, pact.secondColour)] {
        let top = knot(col, 0), foot = knot(col, 2)
        let left = knot(col-1, 1), right = knot(col+1, 1)
        pen(color(tint), 0, top, right, foot, left)
        pen(straw, 0.65, left, foot, right)
      }
      for col in stride(from: 0, to: 8, by: 2) {
        pen(oak, 1.4, knot(col, 0), knot(col+2, 0))
        pen(blue, 0.75, knot(col, 4), knot(col+2, 4))
        let (x, y) = knot(col+1, 0)
        dot(oak, x, y, 1.85)
        dot(straw, x-0.4, y-0.55, 1.02)
      }
    }
    if stage >= 16 {
      pen(paper, 0, (53, 63), (67, 76), (111, 78), (128, 65), (94, 67))
      pen(strake, 0, (54, 63), (76, 67), (110, 67), (128, 64), (118, 73), (73, 73), (61, 71))
      pen(straw, 1.5, (53, 62), (68, 66), (97, 68), (119, 66), (129, 63))
      pen(oak, 1.25, (53, 62), (64, 74), (82, 77), (111, 77), (121, 72), (129, 63))
      pen(straw, 1.3, (108, 59), (81, 79))
      pen(oak, 3, (81, 79), (74, 83))
      pen(oak, 0.9, (61, 64), (62, 55), (68, 55), (69, 66))
      pen(straw, 3, (65, 57), (65, 62))
      pen(oak, 0.8, (60, 55), (65, 51), (70, 55))
      shine(65, 76, straw)
      shine(102, 79, strake)
    }
    if site.mallards != nil {
      // The two birds slip out of the reeds below the far end of the landing.
      func mallard(_ x: CGFloat, _ y: CGFloat, drake: Bool) {
        let wake = blue.withAlphaComponent(0.54)
        pen(wake, 0.8, (x+5, y-1), (x+15, y-2), (x+21, y-4))
        pen(wake, 0.8, (x+3, y+1), (x+12, y+2), (x+23, y+2.6))
        pen(oak.withAlphaComponent(0.57), 1, (x-5, y+2), (x+2, y+2))
        pen(straw.withAlphaComponent(0.35), 0.8, (x-7, y+4), (x-3, y+4))
        pen(drake ? straw : oak, 0, (x-6, y-5), (x-2, y-4), (x+4, y-4),
            (x+9, y-6), (x+6, y-1), (x+3, y), (x-5, y), (x-7, y-2))
        pen(shade, 0, (x-2, y-3), (x+6, y-4), (x+3, y-2))
        dot(oak, x-5, y-2.5, 2.4)
        dot(drake ? blue : straw, x-5.5, y-6.5, 2.6)
        pen(straw, 1.2, (x-10, y-5.5), (x-7, y-6))
        dot(paper, x-6.5, y-7, 0.74)
        if drake { pen(straw, 0.95, (x-7, y-4.3), (x-4, y-4.3)) }
        pen(blue, 0.8, (x-9, y), (x+8, y))
      }
      mallard(270, 70, drake: false)
      mallard(246, 80, drake: true)
    }
    return true
  }
}

/// The higher waterline leaves the moonlit channel open on the left.
/// Keep the first unplanted page sparse. A pressed iris stays in the book
/// once the villagers have seen the first flowers, even after winter.
private func reedPrint(planted: Bool, flowering: Bool) {
  let brass = color("E8B774"), straw = color("FBE0A2")
  let russet = color("B76740"), jade = color("609389"), mint = color("A7C899")
  let violet = color("9680E3"), pearl = color("E9DEFF"), gold = color("FFB632")
  let shadow = color("223537")

  func stroke(_ ink: NSColor, _ width: CGFloat, _ a: NSPoint, _ b: NSPoint) {
    let p = NSBezierPath()
    p.lineCapStyle = .round
    p.lineWidth = width
    p.move(to: a)
    p.line(to: b)
    ink.setStroke()
    p.stroke()
  }
  // A tapered, curved lancet. Its bow controls which way the blade bends.
  func leaf(_ ink: NSColor, _ base: NSPoint, _ tip: NSPoint, _ width: CGFloat, _ bow: CGFloat) {
    let middle = NSPoint(x: (base.x+tip.x)/2+bow, y: (base.y+tip.y)/2)
    let p = NSBezierPath()
    p.move(to: base)
    p.curve(to: tip, controlPoint1: NSPoint(x: middle.x-width, y: middle.y),
      controlPoint2: NSPoint(x: middle.x-width, y: tip.y))
    p.curve(to: base, controlPoint1: NSPoint(x: middle.x+width, y: middle.y),
      controlPoint2: NSPoint(x: middle.x+width, y: middle.y))
    p.close()
    ink.setFill()
    p.fill()
  }
  func fan(_ x: CGFloat, _ y: CGFloat, _ height: CGFloat) {
    let foot = NSPoint(x: x, y: y)
    for k in -3...3 {
      let i = CGFloat(k)
      let length = height * (0.83 + 0.13 * sin(x+i*5) - 0.14*abs(i))
      let end = NSPoint(x: x+i*height*0.14, y: y-length)
      leaf(k.isMultiple(of: 2) ? jade : mint, foot, end, 1.4, -i*1.3)
    }
  }
  func cattail(_ x: CGFloat, _ y: CGFloat, _ lean: CGFloat, _ length: CGFloat) {
    let tip = NSPoint(x: x+lean, y: y)
    stroke(brass, 1.2, NSPoint(x: x, y: 65), tip)
    let end = NSPoint(x: tip.x+lean*0.32, y: y-length)
    stroke(straw, 0.85, end, NSPoint(x: end.x+lean*0.12, y: end.y-4))
    stroke(russet, 5.8, tip, end)
    stroke(brass, 1.1, NSPoint(x: tip.x-1, y: y-1), NSPoint(x: end.x-1, y: end.y))
  }
  func iris(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat) {
    func xy(_ dx: CGFloat, _ dy: CGFloat) -> NSPoint {
      NSPoint(x: x+dx*size, y: y+dy*size)
    }
    stroke(mint, 1.2, NSPoint(x: x-2, y: 65), xy(0, 0))
    leaf(jade, xy(-1, 14), xy(5, 3), 1.35, 1)
    if !flowering {
      leaf(mint, xy(0, 3), xy(-3, -8), 2.6, 1)
      return
    }
    for side: CGFloat in [-1, 1] {
      leaf(pearl, xy(0, 0), xy(side*6, -11), 2.5, side)
      leaf(violet, xy(0, -1), xy(side*13, 5), 4, side*3)
      stroke(gold, 1.4, xy(0, 0), xy(side*5, 1))
    }
    leaf(pearl, xy(0, 0), xy(1, -14), 2.4, 0)
    leaf(violet, xy(0, -1), xy(-1, 10), 4.7, 0)
    stroke(gold, 2, xy(0, -1), xy(0, 4))
  }

  shadow.setFill()
  NSBezierPath(ovalIn: NSRect(x: 112, y: 55, width: 159, height: 13)).fill()
  for x: CGFloat in [128, 138, 163, 181, 236, 253] {
    fan(x, 62, 15+6*sin(x))
  }
  if planted {
    cattail(153, 34, -7, 13)
    cattail(159, 29, 2, 17)
    cattail(171, 39, 8, 13)
    cattail(243, 37, -4, 14)
    iris(198, 28, 1.16)
    iris(221, 41, 0.84)
    fan(154, 65, 32)
    fan(199, 67, 31)
    fan(234, 66, 23)
  }
  stroke(jade, 1.3, NSPoint(x: 118, y: 64), NSPoint(x: 182, y: 64))
  stroke(mint, 1, NSPoint(x: 178, y: 68), NSPoint(x: 245, y: 68))
}
