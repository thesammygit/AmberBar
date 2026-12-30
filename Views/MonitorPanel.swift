import SwiftUI
import Charts

struct MonitorPanel:View {
    @ObservedObject var model:Monitor
    @Environment(\.colorScheme) private var scheme
    var accent:Color { scheme == .dark ? Color(red:1,green:0.72,blue:0.32) : Color(red:0.65,green:0.32,blue:0.015) }
    var sample:Snapshot? {model.sample}
    var body:some View {
        VStack(spacing:0) {
            HStack(spacing:8) {
                Image(systemName:"waveform.path.ecg").font(.system(size:15,weight:.semibold)).foregroundStyle(accent)
                Text("AmberBar").font(.system(size:14,weight:.semibold))
                Spacer()
                if model.page == .settings {
                    Button("Done"){model.page = .dashboard}.keyboardShortcut(.defaultAction)
                } else {
                    Text(model.profile.label).font(.system(size:11,weight:.medium)).foregroundStyle(.secondary)
                    Button {model.dismissPanel()} label: {
                        Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary)
                    }.keyboardShortcut(.cancelAction).buttonStyle(.plain).accessibilityLabel("Close panel")
                }
            }.frame(height:22).padding(.horizontal,18).padding(.vertical,12)
            Divider()
            if model.page == .settings {
                SettingsPanel(model:model)
            } else {
                VStack(spacing:15) {
                    lightSection
                    Divider()
                    PowerPlot(history:model.history,watts:sample?.watts,accent:accent)
                    Divider()
                    measurements
                }.padding(.horizontal,18).padding(.vertical,15)
            }
            Spacer(minLength:0)
            Divider()
            HStack {
                if model.page == .dashboard {
                    Button { model.syncLogin(); model.page = .settings } label: {
                        Label("Settings…", systemImage:"gearshape")
                    }.keyboardShortcut(",",modifiers:.command)
                }
                Spacer()
                Button("Quit AmberBar") {NSApp.terminate(nil)}.keyboardShortcut("q",modifiers:.command)
            }.buttonStyle(.plain).foregroundStyle(.secondary).font(.system(size:12)).padding(.horizontal,18).frame(height:39)
        }
        .frame(width:348,height:536,alignment:.top)
        .background(.regularMaterial)
    }

    var lightSection:some View {
        VStack(alignment:.leading,spacing:8) {
            HStack {
                Text("MagSafe light").font(.headline)
                Spacer()
                Button { showHelp.toggle() } label:{Image(systemName:"info.circle").foregroundStyle(.secondary)}
                    .buttonStyle(.plain).accessibilityLabel("About the charging light")
                    .popover(isPresented:$showHelp) {
                        Text("Night Mode blinks slowly while charging and stays solid amber when charging stops. Apple Default returns control to macOS.\n\nApple also uses repeated amber flashes to signal possible charging problems. Check the battery menu if charging seems unusual.")
                            .font(.callout).lineSpacing(2).frame(width:250).fixedSize(horizontal:false,vertical:true).padding()
                    }
            }
            HStack(spacing:3) {
                choice(.apple,icon:"apple.logo")
                choice(.night,icon:"moon.fill")
            }
            .padding(3).background(.primary.opacity(0.065),in:RoundedRectangle(cornerRadius:10))
            statusLine.frame(height:16)
            Text("Option-click the menu bar item to switch").font(.system(size:11)).foregroundStyle(.secondary)
        }
    }
    @State private var showHelp=false
    func choice(_ mode:Mode,icon:String)->some View {
        let active=model.light.selected == mode && model.light.issue == nil
        return Button {
            model.query(mode)
        } label: {
            HStack(spacing:6) {
                Image(systemName:icon).font(.system(size:12)).foregroundStyle(active && mode == .night ? accent:Color.primary)
                Text(mode.title).font(.system(size:12,weight:active ? .semibold:.regular))
                if active {Image(systemName:"checkmark").font(.system(size:10,weight:.bold))}
            }.frame(maxWidth:.infinity,minHeight:29)
                .background {
                    if active {
                        RoundedRectangle(cornerRadius:7)
                            .fill(scheme == .dark ? Color.white.opacity(0.15):Color.white.opacity(0.96))
                            .shadow(color:.black.opacity(0.09),radius:2,y:1)
                    }
                }.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mode.title)
        .accessibilityAddTraits(active ? .isSelected:[])
        .disabled(model.light.pending != nil)
        .keyboardShortcut(mode == .apple ? "1":"2",modifiers:.command)
    }
    @ViewBuilder var statusLine:some View {
        HStack(spacing:5) {
            if let target=model.light.pending {
                Text("Switching to "+target.title+"…")
            } else if let issue=model.light.issue {
                Image(systemName:"exclamationmark.triangle.fill").foregroundStyle(accent)
                Text(issue)
                Spacer()
                Button("Retry"){ model.query(model.light.retryMode) }.buttonStyle(.link)
            } else if let report=model.light.report {
                let observed=report.led

                let label=[0:"Apple controls light",1:"Light off",3:"Green",4:"Solid amber",6:"Slow amber blink"][observed]
                let disconnected=report.state == .unplugged
                let warning=report.state == .warning || sample?.supply.fault == true || (label==nil && !disconnected)
                Circle().fill(warning ? Color.red:disconnected ? Color.secondary:observed==3 ? Color.green:observed==4 || observed==6 ? Color.orange:Color.secondary)
                    .frame(width:7,height:7)
                Text(warning ? "Check charging status":disconnected ? "Saved for reconnect":label ?? report.description)
                if let sample {
                    Text("·")
                    Text(sample.chargeLabel)
                    if let pct=sample.percent { Text("·  \(pct)%") }
                }
            } else { Text("Connecting to light…") }
        }.foregroundStyle(.secondary).font(.system(size:11.5)).lineLimit(1).minimumScaleFactor(0.85)
    }
    var measurements:some View {
        VStack(spacing:12) {
            HStack(spacing:16) {
                metric("CPU",temp(sample?.cpu),icon:"cpu")
                metric("GPU",temp(sample?.gpu),icon:"square.stack.3d.up")
            }
            if model.profile.fanless {
                HStack {
                    Label("Fanless cooling",systemImage:"wind").foregroundStyle(.secondary)
                    Spacer()
                    Text("Passive").fontWeight(.medium)
                }.font(.system(size:12)).frame(minHeight:18)
            } else {
                HStack(spacing:16) {
                    metric("Fan 1",rpm(sample?.fan1),icon:"fanblades")
                    metric("Fan 2",rpm(sample?.fan2),icon:"fanblades")
                }
            }
            HStack(spacing:16) {
                metric("Battery",temp(sample?.battery),icon:"thermometer.medium")
                metric("Cycles",sample?.cycles.map(String.init) ?? "—",icon:"arrow.triangle.2.circlepath")
            }
            HStack(spacing:16) {
                metric("Net flow",batteryPower,icon:"battery.75percent")
                    .help("Battery power · positive while charging, negative while discharging")
                metric("Thermal",sample?.pressure ?? "—",icon:"waveform.path")
                    .help("macOS thermal pressure")
            }
        }.frame(height:108)
    }
    var batteryPower:String {
        guard let w=sample?.batteryWatts else {return "—"}
        return abs(w)<0.05 ? "0 W":String(format:"%+.1f W",w)
    }
    func temp(_ t:Double?)->String {t.map{String(format:"%.0f °C",$0)} ?? "—"}
    func rpm(_ n:Double?)->String {n.map{String(format:"%.0f rpm",$0)} ?? "—"}
    func metric(_ title:String,_ value:String,icon:String)->some View {
        HStack(spacing:5) {
            Image(systemName:icon).frame(width:15).font(.system(size:12)).foregroundStyle(.secondary)
            Text(title).foregroundStyle(.secondary)
            Spacer(minLength:2)
            Text(value).fontWeight(.medium).monospacedDigit()
        }
        .font(.system(size:12)).lineLimit(1).minimumScaleFactor(0.8)
        .frame(maxWidth:.infinity,minHeight:18)
        .accessibilityElement(children:.combine)
    }
}

struct PowerPlot:View {
    let history:History
    let watts:Double?
    let accent:Color
    var body:some View {
        VStack(alignment:.leading,spacing:7) {
            HStack(alignment:.firstTextBaseline) {
                Text("System power").font(.headline)
                Spacer()
                Text(watts.map{String(format:"%.1f",$0)} ?? "—")
                    .font(.system(size:25,weight:.medium,design:.rounded)).monospacedDigit()
                + Text(" W").font(.system(size:14,weight:.medium)).foregroundColor(.secondary)
            }
            let last=history.latest ?? Date()
            let span=min(900.0,max(60.0,ceil(last.timeIntervalSince(history.samples.first?.id ?? last)/60)*60))
            let peak=history.samples.map(\.watts).max() ?? 1
            Chart {
                ForEach(history.samples) { p in
                    AreaMark(x:.value("Time",p.id),y:.value("Watts",p.watts),series:.value("Section",p.segment),stacking:.unstacked)
                        .foregroundStyle(LinearGradient(colors:[accent.opacity(0.29),accent.opacity(0.015)],startPoint:.top,endPoint:.bottom))
                    LineMark(x:.value("Time",p.id),y:.value("Watts",p.watts),series:.value("Section",p.segment))
                        .lineStyle(StrokeStyle(lineWidth:1.8,lineCap:.round,lineJoin:.round)).foregroundStyle(accent)
                }
                if let p=history.samples.last, watts != nil {
                    PointMark(x:.value("Time",p.id),y:.value("Watts",p.watts)).foregroundStyle(accent).symbolSize(24)
                }
            }
            .chartXScale(domain:last.addingTimeInterval(-span)...last, range:.plotDimension(startPadding:3,endPadding:4))
            .chartYScale(domain:0...max(10,ceil(peak*1.15)))
            .chartXAxis(.hidden).chartYAxis(.hidden)
            .background {
                VStack(spacing:0) {
                    ForEach(0..<3,id:\.self) { _ in Divider().opacity(0.55); Spacer() }
                    Divider().opacity(0.55)
                }
            }
            .overlay { if history.samples.isEmpty { Text("Waiting for power data").font(.caption).foregroundStyle(.secondary) } }
            .frame(height:64)
            HStack {
                Text("\(Int(span/60)) min ago")
                Spacer()
                if !history.samples.isEmpty { Text(String(format:"Peak %.1f W",peak)) }
                Spacer()
                Text("Now")
            }.font(.system(size:10.5)).foregroundStyle(.secondary).monospacedDigit()
        }
    }
}
