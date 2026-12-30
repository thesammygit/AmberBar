import Foundation
final class Controller {
    var mode: Mode
    let power: () -> Supply
    let read: () -> Int
    let write: (Int) -> Bool
    let save: (Mode) -> Bool
    init(mode: Mode, power: @escaping () -> Supply, read: @escaping () -> Int, write: @escaping (Int) -> Bool, save: @escaping (Mode) -> Bool) {
        self.mode = mode
        self.power = power
        self.read = read
        self.write = write
        self.save = save
    }
    func observe(last: LightReport) -> LightReport {
        let source=power(), led=read()
        let state:LightState
        if led < 0 { state = .unavailable }
        else if source.connected == false { state = .unplugged }
        else if source.connected != true || source.capable != true || source.charging == nil ||
                    source.fault || ![0,1,3,4,6].contains(led) { state = .warning }
        else if last.state == .failed && awaiting != led { state = .failed }
        else { state = .active }
        return LightReport(mode:mode,state:state,led:led,revision:revision)
    }
    // A successful SMC write can return before the physical LED updates.
    // Poll only on transitions, never repeat the write to confirm it.
    private var awaiting: Int?
    private func settled(_ target:Int) -> Int {
        var value = -1
        for i in 0..<12 {
            Thread.sleep(forTimeInterval:0.08)
            value=read()
            if target == 0 {
                if value == 3 || value == 0 || (value == 4 && i >= 3) { break }
            } else if target == value { break }
        }
        return value
    }
    private var revision: UInt64 = 0
    private var releasePending = true

    // Calls are serialized on the service's main run loop. A status request never
    // changes hardware. Only wake/power events, the timer and explicit choices do.
    func update(_ request: Mode? = nil) -> LightReport {
        revision &+= 1
        awaiting=nil
        var led = read()
        let supply = power()
        func report(_ state: LightState) -> LightReport {
            LightReport(mode:mode,state:state,led:led,revision:revision)
        }
        if let request, request != mode {
            guard save(request) else { return report(.failed) }
            mode = request
            releasePending = true
        }
        guard led >= 0 else { return report(.unavailable) }
        guard [0,1,3,4,6].contains(led) else { return report(.warning) }
        let detached = supply.connected == false
        let unreliable = supply.connected != true || supply.capable != true || supply.charging == nil || supply.fault
        if mode == .apple || unreliable {
            // Automatic is a command. Firmware may report a concrete color immediately.
            if releasePending {
                if led != 0 && led != 3 {
                    guard write(0) else { return report(.failed) }
                    led = settled(0)
                    guard [0,3,4].contains(led) else { return report(.failed) }
                }
                releasePending = false
            }
            return report(detached ? .unplugged : unreliable ? .warning : .active)
        }
        let target = mode == .off ? 1 : (mode == .night && supply.charging == true ? 6 : 4)
        releasePending = true
        if led != target {
            guard write(target) else { return report(.failed) }
            led = settled(target)
            guard led == target else { awaiting=target; return report(.failed) }
        }
        return report(.active)
    }
}
