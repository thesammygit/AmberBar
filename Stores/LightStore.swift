import Foundation
enum GestureAction: Equatable { case showPanel,choose(Mode) }
struct LightStore {
    private(set) var report:LightReport?
    private(set) var issue:String?
    private(set) var pending:Mode?
    private var generation=0
    private var inFlight=false
    var selected:Mode? { report?.mode }
    private(set) var retryMode:Mode?
    func click(option:Bool) -> GestureAction {
        guard option, let selected else { return .showPanel }
        return .choose(selected == .night ? .apple : .night)
    }
    mutating func begin(_ mode:Mode?) -> Int? {
        guard pending == nil, !inFlight || mode != nil else {return nil}
        generation += 1
        inFlight=true
        if let mode { retryMode=mode }
        pending=mode
        return generation
    }
    mutating func receive(_ response:LightReport?,for id:Int) -> Bool {
        guard id == generation, inFlight else { return false }
        defer { pending=nil; inFlight=false }
        report=response
        guard let result=response else {
            issue="Light helper unavailable"
            return true
        }
        if result.state == .failed || (pending != nil && result.mode != pending) {
            issue="Couldn’t confirm the change"
        } else if result.state == .unavailable {
            issue="Can’t read the indicator"
        } else { issue=nil; retryMode=nil }
        return true
    }
    mutating func disconnect() {
        inFlight=false
        generation += 1
        report=nil
        retryMode=nil
        pending=nil
        issue=nil
    }
}
enum Indicator:String,CaseIterable {
    case watts="Power",temperature="CPU temperature",fans="Fan speed",icon="Icon only"
    func label(_ s:Snapshot?) -> String {
        switch self {
        case .watts: return s?.watts.map {String(format:"%.0f W",$0)} ?? "—"
        case .temperature: return s?.cpu.map {String(format:"%.0f°",$0)} ?? "—"
        case .fans: return [s?.fan1,s?.fan2].compactMap{$0}.max().map {String(format:"%.0f rpm",$0)} ?? "—"
        case .icon: return ""
        }
    }
}
