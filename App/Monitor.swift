import AppKit
import ServiceManagement
import Combine

final class Monitor:ObservableObject {
    @Published private(set) var sample:Snapshot?
    @Published private(set) var history=History()
    @Published private(set) var light=LightStore()
    @Published var page:Page = .dashboard
    enum Page { case dashboard,settings }
    @Published var indicator=Indicator(rawValue:UserDefaults.standard.string(forKey:"indicator") ?? "") ?? .watts {
        didSet { UserDefaults.standard.set(indicator.rawValue, forKey:"indicator"); changed() }
    }
    @Published private(set) var login=false
    @Published var loginNote:String?
    var dismissPanel:()->Void = {}
    var changed:()->Void = {}
    var showFailure:()->Void = {}
    let profile=Sensors.profile
    private let client=LightClient()
    private let sampling=DispatchQueue(label:"local.amberbar.sample",qos:.utility)
    private var timer:Timer?
    private var reading=false
    private var sleeping=false
    private var epoch=0
    private var lastUpdate=Date.distantPast
    private var visible=false
    private var listeners=[NSObjectProtocol]()

    func start() {
        if profile.fanless && indicator == .fans { indicator = .watts }
        let workspace=NSWorkspace.shared.notificationCenter
        listeners.append(workspace.addObserver(forName:NSWorkspace.willSleepNotification,object:nil,queue:.main){[weak self] _ in
            guard let self else { return }
            sleeping=true; timer?.invalidate(); epoch += 1; reading=false
            sample=nil; history.breakLine(); light.disconnect(); changed()
        })
        listeners.append(workspace.addObserver(forName:NSWorkspace.didWakeNotification,object:nil,queue:.main){[weak self] _ in
            guard let self else { return }
            sleeping=false; schedule(visible)
        })
        schedule(false)
    }
    func schedule(_ showing:Bool) {
        timer?.invalidate()
        if visible != showing { epoch += 1; reading=false }
        visible=showing
        guard !sleeping else {return}
        refresh()
        let t=Timer(timeInterval:showing ? 2:15,repeats:true){[weak self] _ in self?.refresh() }
        t.tolerance=showing ? 0.25:1
        timer=t
        RunLoop.main.add(t,forMode:.common)
    }
    func refresh() {
        guard !sleeping else {return}
        query()
        if Date().timeIntervalSince(lastUpdate) > (visible ? 7 : 22) { sample=nil; changed() }
        guard !reading else {return}
        reading=true
        let ticket=epoch
        let only:Indicator?=visible ? nil:indicator
        sampling.async { [weak self] in
            let values=Sensors.snapshot(only:only)
            DispatchQueue.main.async { [weak self] in
                guard let self else {return}
                guard ticket==epoch && !sleeping else {return}
                reading=false
                lastUpdate=Date()
                sample=values
                history.add(values.watts,at:lastUpdate)
                changed()
            }
        }
    }
    func query(_ choice:Mode?=nil) {
        guard !sleeping, let ticket=light.begin(choice) else { return }
        client.fetch(choice) { [weak self] reply in
            guard let self, light.receive(reply,for:ticket) else {return}
            changed()
            if choice != nil {
                if light.issue != nil || reply?.state == .warning { showFailure() }
                DispatchQueue.main.asyncAfter(deadline:.now()+0.45) { [weak self] in self?.refresh() }
            }
        }
    }
    func syncLogin() {
        let status=SMAppService.mainApp.status
        login=status == .enabled
        loginNote=status == .requiresApproval ? "Allow AmberBar in System Settings → Login Items." : nil
    }
    func setLogin(_ enabled:Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            syncLogin()
        } catch {
            syncLogin()
            loginNote="Couldn’t update Login Items. Check System Settings."
        }
    }
}
