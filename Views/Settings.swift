import SwiftUI
import ServiceManagement

struct SettingsPanel:View {
    @ObservedObject var model:Monitor
    @State private var removalError=false
    var body:some View {
        VStack(alignment:.leading,spacing:13) {
            Text("Menu bar").font(.headline)
            Picker("Show",selection:$model.indicator) {
                ForEach(model.profile.indicators,id:\.self) { option in Text(option.rawValue).tag(option) }
            }.pickerStyle(.menu)
            Toggle("Open at login",isOn:Binding(get:{model.login},set:model.setLogin)).toggleStyle(.switch).controlSize(.small)
            if let note=model.loginNote {
                Button(note){ SMAppService.openSystemSettingsLoginItems() }.buttonStyle(.link).font(.caption)
            }
            Divider()
            Text("More light options").font(.headline)
            HStack {
                ForEach([Mode.solid,.off],id:\.self){ option in
                    Button { model.query(option) } label:{
                        Label(option.title,systemImage:model.light.selected==option ? "checkmark.circle.fill":option == .solid ? "sun.max":"lightbulb.slash")
                            .frame(maxWidth:.infinity)
                    }
                }
            }.disabled(model.light.pending != nil)
            Text(model.light.issue ?? ("Current mode · "+(model.light.selected?.title ?? "Connecting…"))).font(.callout)
            Text("Your choice stays active when you quit AmberBar. The helper only changes the light. Firmware can take over during sleep.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            Divider()
            Text("Sensor history stays in memory for 15 minutes. A dash means a reading is unavailable. Temperatures average the available sensors.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            Button("Uninstall AmberBar…",role:.destructive) {
                let removal=URL(fileURLWithPath:"/Library/PrivilegedHelperTools/local.amberbar/Uninstall AmberBar.command")
                if !NSWorkspace.shared.open(removal) { removalError=true }
            }.buttonStyle(.plain).foregroundStyle(.red)
            Text(removalError ? "Uninstaller unavailable." : "Requires administrator approval.").font(.caption).foregroundStyle(.secondary)
        }.padding(18)
    }
}
