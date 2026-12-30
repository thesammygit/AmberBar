import AppKit
enum Preview {
    static func capture(_ ui:StatusItem) {
        ui.show()
        NSLog("Launched: %@, visible=%d, size=%@",Bundle.main.bundleURL.path,ui.panel.isShown ? 1:0,NSStringFromSize(ui.panel.contentSize))
        for (index,appearance) in [NSAppearance.Name.aqua,.darkAqua,.darkAqua].enumerated() {
            DispatchQueue.main.asyncAfter(deadline:.now()+Double(index)*1.2+1.8) {
                guard let view=ui.panel.contentViewController?.view else {exit(1)}
                if index==2 { ui.model.page = .settings }
                view.window?.appearance=NSAppearance(named:appearance)
                DispatchQueue.main.asyncAfter(deadline:.now()+0.6){
                    NSLog("view %@ visible %d",NSStringFromRect(view.bounds),ui.panel.isShown ? 1:0)
                    guard let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds) else {exit(1)}
                    view.cacheDisplay(in:view.bounds,to:rep)
                    let dest=Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("panel-\(index).png")
                    do {try rep.representation(using:.png,properties:[:])?.write(to:dest)} catch { NSLog("%@", String(describing:error)) }
                    if index == 2 { NSApp.terminate(nil) }
                }
            }
        }
    }
}
