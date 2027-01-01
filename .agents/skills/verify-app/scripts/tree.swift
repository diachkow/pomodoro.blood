// Prints what VoiceOver sees in the windows of an app, and where the middle of each thing is, in points from the top left corner
// of its window.
// Usage: tree <pid>
import AppKit

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data("tree: \(message)\n".utf8))
  exit(1)
}

func get(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
  var value: CFTypeRef?
  return AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success ? value : nil
}

func frame(_ element: AXUIElement) -> CGRect? {
  guard let place = get(element, "AXPosition"), let size = get(element, "AXSize") else { return nil }
  var rect = CGRect.zero
  AXValueGetValue(place as! AXValue, .cgPoint, &rect.origin)
  AXValueGetValue(size as! AXValue, .cgSize, &rect.size)
  return rect
}

func show(_ element: AXUIElement, in window: CGRect, depth: Int) {
  var facts = ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXLabel", "AXValue", "AXFocused", "AXSelected"].compactMap { key in
    get(element, key).map { "\(key.dropFirst(2))=\($0)" }
  }
  if let at = frame(element) { facts.append("click \(Int(at.midX - window.minX)) \(Int(at.midY - window.minY))") }
  print(String(repeating: "  ", count: depth) + facts.joined(separator: " | "))
  for child in (get(element, "AXChildren") as? [AXUIElement]) ?? [] { show(child, in: window, depth: depth + 1) }
}

guard CommandLine.arguments.count == 2, let pid = pid_t(CommandLine.arguments[1]) else { fail("usage: tree <pid>") }
guard AXIsProcessTrusted() else {
  fail("no Accessibility permission. Grant it to your terminal in System Settings → Privacy & Security")
}
let windows = (get(AXUIElementCreateApplication(pid), "AXWindows") as? [AXUIElement]) ?? []
if windows.isEmpty { fail("no window. Is the popover closed?") }
for window in windows { show(window, in: frame(window) ?? .zero, depth: 0) }
