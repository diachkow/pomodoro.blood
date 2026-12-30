// Draws the app's icon in every size macOS wants: the moon from the panel with the leaves of a tomato. Number 5 in
// docs/sketches/4-icons.html. Every size has cells of its own, since a smaller copy of a large one would blur.
// Usage: icon <folder.iconset>
import AppKit

typealias Color = (r: UInt8, g: UInt8, b: UInt8)
let red: Color = (220, 31, 58), glint: Color = (255, 226, 218), bone: Color = (227, 225, 221), ground: Color = (16, 14, 14)

struct Crater { let x, y, r: Double }
// The same as in pkg/panel/engraving.blood.
let craters = [
  (-0.45, -0.34, 0.16), (0.1, -0.55, 0.09), (0.42, -0.18, 0.12), (-0.12, -0.05, 0.065), (-0.58, 0.2, 0.085), (0.02, 0.4, 0.15),
  (0.5, 0.36, 0.08), (-0.3, 0.6, 0.07), (0.66, 0.06, 0.05), (0.24, 0.1, 0.045), (-0.76, -0.06, 0.05), (0.3, -0.72, 0.05),
  (-0.18, -0.72, 0.06), (0.36, 0.7, 0.06), (-0.28, 0.2, 0.04), (-0.14, -0.4, 0.035), (0.18, -0.26, 0.05), (-0.4, 0.02, 0.035),
  (0.28, 0.52, 0.035), (-0.02, 0.74, 0.05), (0.7, -0.3, 0.06), (-0.62, 0.46, 0.05), (0.5, -0.5, 0.04), (-0.02, 0.14, 0.03),
].map { Crater(x: $0.0, y: $0.1, r: $0.2) }

/// 0 to 1, spread as evenly as possible over 8 × 8 cells.
func threshold(_ x: Int, _ y: Int) -> Double {
  let a = (x ^ y) & 7, b = y & 7
  var n = 0
  for bit in 0..<3 { n = (n << 2) | (((a >> bit) & 1) << 1) | ((b >> bit) & 1) }
  return (Double(n) + 0.5) / 64
}

/// How bright the full moon is at a place on it, from -1 to 1. Nil beside it. `radius` is in cells: craters too small for them are left out.
func moon(_ x: Double, _ y: Double, radius: Double) -> Double? {
  let q = x * x + y * y
  if q > 1 { return nil }
  let l = (1 - q).squareRoot()
  var v = 0.4 + 0.36 * pow(l, 0.7) + 0.1 * (-x * 0.5 - y * 0.6)
  v = min(0.78, v - 0.2 * max(0, sin(x * 3.1 + 1) * cos(y * 3.7 - x * 1.9)))
  for c in craters where c.r * radius >= 2.2 {
    let dx = x - c.x, dy = y - c.y, d = hypot(dx, dy) / c.r
    if d >= 1.25 { continue }
    let s = (dx * -0.45 + dy * -0.5) / (c.r * d + 0.001)
    v += d < 1 ? -0.16 - 0.6 * s * d * d : 2 * max(0, s) * (1.25 - d)
  }
  return min(0.9, l < 0.1 ? v * l / 0.1 : v)
}

/// Leaves that hang over the top of the fruit, none like the other, and a stalk that leans.
let leaves: [CGPoint] = {
  let tips: [(angle: Double, long: Double)] = [(-14, 0.235), (32, 0.2), (78, 0.185), (126, 0.205), (168, 0.19), (203, 0.225)]
  func at(_ angle: Double, _ far: Double, _ sag: Double) -> CGPoint { CGPoint(x: 0.5 + far * cos(angle), y: 0.272 + far * 0.66 * sin(angle) + sag) }
  var points: [CGPoint] = []
  for (i, tip) in tips.enumerated() {
    let a = tip.angle * .pi / 180
    points += [at(a - 0.3, tip.long * 0.55, 0), at(a, tip.long, 0.024), at(a + 0.22, tip.long * 0.55, 0.008)]
    if i + 1 < tips.count { points.append(at((tip.angle + tips[i + 1].angle) / 2 * .pi / 180, 0.062, 0)) }
  }
  return points
}()
let stalk = [(0.468, 0.272), (0.489, 0.205), (0.522, 0.128), (0.578, 0.142), (0.545, 0.21), (0.535, 0.272)].map { CGPoint(x: $0.0, y: $0.1) }

func shape(_ points: [CGPoint]) -> CGPath {
  let path = CGMutablePath()
  path.addLines(between: points)
  path.closeSubpath()
  return path
}
let leafShape = shape(leaves), stalkShape = shape(stalk)

/// The colour of a cell, at a place from 0 to 1 counted from the top left, on a square of `cells`.
func color(_ x: Double, _ y: Double, _ limit: Double, cells: Int) -> Color {
  func isLeaf(_ dx: Double, _ dy: Double) -> Bool { leafShape.contains(CGPoint(x: x + dx, y: y + dy), using: .evenOdd) }
  if isLeaf(0, 0) || stalkShape.contains(CGPoint(x: x, y: y)) { return bone }
  // The leaves need a dark rim, or they would run into the red.
  let rim = max(0.017, 1 / Double(cells))
  if (0..<12).contains(where: { isLeaf(rim * cos(Double($0) * .pi / 6), rim * sin(Double($0) * .pi / 6)) }) { return ground }
  guard let v = moon((x - 0.5) / 0.375, (y - 0.56) / 0.335, radius: Double(cells) * 0.35) else { return ground }
  if v > 0.8 && (v - 0.8) / 0.2 > limit { return glint }
  return v / 0.72 > limit ? red : ground
}

/// `cells` × `cells` pixels. `isFlat` leaves out the pattern, which would only be dirt on a few cells.
func engrave(cells: Int, isFlat: Bool) -> CGImage {
  var bytes: [UInt8] = []
  for y in 0..<cells {
    for x in 0..<cells {
      let limit = isFlat ? 0.5 : threshold(x, y)
      let c = color((Double(x) + 0.5) / Double(cells), (Double(y) + 0.5) / Double(cells), limit, cells: cells)
      bytes += [c.r, c.g, c.b, 255]
    }
  }
  return CGImage(width: cells, height: cells, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: cells * 4,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
    provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
}

func gray(_ white: CGFloat, _ alpha: CGFloat) -> CGColor { CGColor(srgbRed: white, green: white, blue: white, alpha: alpha) }

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for points in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let pixels = points * scale
    let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Apple's grid: the square takes 824 of 1024, with corners of 185. Not rounded to whole pixels, or macOS 26 doesn't
    // recognise it and puts a frame around the small sizes.
    let margin = Double(pixels) * 100 / 1024
    let side = Double(pixels) - 2 * margin
    let square = CGRect(x: margin, y: margin, width: side, height: side)
    let round = side * 185 / 824
    context.addPath(CGPath(roundedRect: square, cornerWidth: round, cornerHeight: round, transform: nil))
    context.clip()
    context.setFillColor(CGColor(srgbRed: 16 / 255, green: 14 / 255, blue: 14 / 255, alpha: 1))
    context.fill(square)
    let cell = max(1, (side / 116).rounded())
    let cells = Int(side / cell)
    let used = Double(cells) * cell
    // The cells do stand on whole pixels.
    let corner = ((Double(pixels) - used) / 2).rounded()
    // The smallest has too few pixels for a drawing of its own, so there a copy is better.
    let isTiny = cells < 20
    context.interpolationQuality = isTiny ? .high : .none
    context.draw(engrave(cells: isTiny ? 8 * cells : cells, isFlat: cells < 40), in: CGRect(x: corner, y: corner, width: used, height: used))
    // Or a black icon has no edge on a dark background.
    let line = max(1, side / 256)
    context.setStrokeColor(gray(1, 0.13))
    context.setLineWidth(2 * line) // the outer half is cut off
    context.addPath(CGPath(roundedRect: square, cornerWidth: round, cornerHeight: round, transform: nil))
    context.strokePath()
    let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
    let image = NSBitmapImageRep(cgImage: context.makeImage()!)
    try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
  }
}
