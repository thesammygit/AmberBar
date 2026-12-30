import AppKit

@main
final class MonitorApp:NSObject,NSApplicationDelegate {
    private var status:StatusItem?
    private static let delegate=MonitorApp()
    static func main() {
        if CommandLine.arguments == [CommandLine.arguments[0],"--check-device"] {
            guard lightRead() >= 0 else {
                print("No supported MagSafe light detected. Connect MagSafe 3 and try again.")
                exit(1)
            }
            print("MagSafe light detected.")
            exit(0)
        }
        if CommandLine.arguments == [CommandLine.arguments[0],"--status"] {
            LightClient().fetch { report in
                guard let r=report else { print("Light helper unavailable"); exit(1) }
                print("mode=\(r.mode.rawValue) state=\(r.state.rawValue) observed=\(lightRead()) revision=\(r.revision)")
                exit(r.state == .failed ? 1 : 0)
            }
            dispatchMain()
        }
        let app=NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.delegate=delegate
        app.run()
    }
    func applicationDidFinishLaunching(_ notification:Notification) {
        let ui=StatusItem()
        status=ui
        if CommandLine.arguments.contains("--panel") {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.5){ui.show()}
        }
        #if PREVIEW
        if CommandLine.arguments.contains("--capture") { DispatchQueue.main.asyncAfter(deadline:.now()+0.8) { Preview.capture(ui) } }
        #endif
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        status?.show()
        return true
    }
}
