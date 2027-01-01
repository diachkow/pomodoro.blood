// Screenshots an app the way macOS really composites it.
// Usage: capture <pid> <out.png>
//
// ScreenCaptureKit lets us include only the app, so nothing else on the desktop is captured. The window is under the wallpaper,
// where the user never sees it.
import AppKit
import ScreenCaptureKit

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data("capture: \(message)\n".utf8))
  exit(1)
}

guard CommandLine.arguments.count == 3, let pid = pid_t(CommandLine.arguments[1]) else {
  fail("usage: capture <pid> <out.png>")
}
let out = URL(fileURLWithPath: CommandLine.arguments[2])

func onScreen() async throws -> SCShareableContent {
  try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
}

@MainActor func capture() async throws {
  // The window is briefly missing while a change of desktop settles.
  var app: [SCWindow] = []
  for _ in 0..<8 where app.isEmpty {
    app = try await onScreen().windows.filter {
      $0.owningApplication?.processID == pid && $0.frame.width > 50
    }
    if app.isEmpty { try await Task.sleep(for: .milliseconds(100)) }
  }
  guard app.allSatisfy({ $0.windowLayer < Int(CGWindowLevelForKey(.desktopWindow)) - 1 }) else {
    fail("a window is above the wallpaper, where the user can see it")
  }
  guard let first = app.first else {
    fail("process \(pid) has no window. Is the popover closed, or the display asleep or locked?")
  }
  let frame = app.reduce(first.frame) { $0.union($1.frame) }.insetBy(dx: -24, dy: -24)

  guard let display = try await onScreen().displays.first(where: { $0.frame.intersects(frame) })
  else { fail("the window is on no display") }

  let filter = SCContentFilter(display: display, including: app)
  let config = SCStreamConfiguration()
  config.sourceRect = frame.offsetBy(dx: -display.frame.minX, dy: -display.frame.minY)
  config.width = Int(frame.width * CGFloat(filter.pointPixelScale))
  config.height = Int(frame.height * CGFloat(filter.pointPixelScale))
  config.showsCursor = false
  // macOS brings the picture of a window nobody can see up to date only once somebody captures it, so the first one shows an
  // older state. After that, two that are the same mean that nothing moves any more.
  _ = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
  var image: CGImage
  var before: CFData?
  var last: CFData?
  var tries = 0
  repeat {
    if tries == 30 { fail("the popover still moves after 3 seconds") }
    before = tries == 0 ? nil : last
    try await Task.sleep(for: .milliseconds(100))
    image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
    last = image.dataProvider?.data
    tries += 1
  } while before == nil || before != last
  guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
  else { fail("could not encode the PNG") }
  try png.write(to: out)
}

if !CGPreflightScreenCaptureAccess() {
  fail("no Screen Recording permission. Grant it to your terminal in System Settings → Privacy & Security")
}
NSApplication.shared.setActivationPolicy(.accessory)
Task { @MainActor in
  do {
    try await capture()
    exit(0)
  } catch { fail("\(error)") }
}
NSApplication.shared.run()
