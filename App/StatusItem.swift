import AppKit
import SwiftUI

final class StatusItem:NSObject,NSPopoverDelegate {
    private let item=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let panel=NSPopover()
    let model=Monitor()

    override init() {
        super.init()
        item.autosaveName="AmberBar"
        item.button?.target=self
        item.button?.action=#selector(activate(_:))
        item.button?.font=NSFont.monospacedDigitSystemFont(ofSize:13,weight:.medium)
        panel.behavior = .transient
        panel.animates=false
        panel.delegate=self
        model.dismissPanel={ [weak self] in self?.panel.performClose(nil) }
        model.changed={ [weak self] in self?.render() }
        model.showFailure={ [weak self] in self?.show() }
        model.start()
        render()
    }
    func render() {
        guard let button=item.button else {return}
        let value=model.indicator.label(model.sample)
        let mode=model.light.selected
        let glyph:String
        if model.light.issue != nil || model.light.report?.state == .warning {glyph="exclamationmark.triangle"}
        else { switch mode {
        case .night: glyph="moon.fill"
        case .solid: glyph="sun.max.fill"
        case .off: glyph="lightbulb.slash"
        default:glyph="bolt.fill"
        }}
        let symbol=NSImage(systemSymbolName:glyph,accessibilityDescription:nil)
        symbol?.isTemplate=true
        button.image=symbol
        button.imagePosition=value.isEmpty ? .imageOnly:.imageLeading
        button.title=value.isEmpty ? "" : " "+value
        let desc="AmberBar · "+(model.light.issue ?? mode?.title ?? "Connecting")
        button.toolTip=desc+"\nOption-click to switch light mode"
        button.setAccessibilityLabel(desc+" "+value)
    }
    @objc private func activate(_ button:NSStatusBarButton) {
        switch model.light.click(option:NSApp.currentEvent?.modifierFlags.contains(.option)==true) {
        case .choose(let mode): model.query(mode)
        case .showPanel:
            if panel.isShown {panel.performClose(nil)} else {show()}
        }
    }
    func show() {
        guard let button=item.button else {return}
        model.page = .dashboard
        guard !panel.isShown else {return}
        model.schedule(true)
        panel.contentViewController=NSHostingController(rootView:MonitorPanel(model:model))
        panel.contentSize=NSSize(width:348,height:536)
        NSApp.activate(ignoringOtherApps:true)
        #if PREVIEW
        NSLog("Status button %@ window %@",NSStringFromRect(button.bounds),NSStringFromRect(button.window?.frame ?? .zero))
        #endif
        panel.show(relativeTo:button.bounds,of:button,preferredEdge:.minY)
        panel.contentViewController?.view.window?.makeKey()
    }
    func popoverDidClose(_ notification:Notification) {
        panel.contentViewController=nil
        model.schedule(false)
        model.page = .dashboard
    }
}
