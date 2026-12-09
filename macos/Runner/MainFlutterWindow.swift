import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(NSRect(x: windowFrame.minX, y: windowFrame.minY, width: 1180, height: 760), display: true)
    self.minSize = NSSize(width: 820, height: 480)
    self.center()

    // Kaiki draws its own title area on washi, so the title bar is
    // transparent and the content runs under the traffic lights.
    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true
    self.styleMask.insert(.fullSizeContentView)
    self.isOpaque = true
    self.backgroundColor = NSColor(srgbRed: 0xEB / 255, green: 0xE5 / 255, blue: 0xD8 / 255, alpha: 1)

    RegisterGeneratedPlugins(registry: flutterViewController)
    setUpWindowChannel(flutterViewController)

    super.awakeFromNib()
  }

  // Window dragging from Kaiki's own title area.
  private func setUpWindowChannel(_ controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "dev.ikeyu.kaiki/window",
      binaryMessenger: controller.engine.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "startDrag":
        if let event = NSApp.currentEvent ?? self?.currentEvent {
          self?.performDrag(with: event)
        }
        result(nil)
      case "zoom":
        self?.zoom(nil)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
