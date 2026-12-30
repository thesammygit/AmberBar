import Foundation

enum Mode: String, Codable, CaseIterable {
    case apple, night, solid, off
    var title: String {
        switch self {
        case .apple: return "Apple Default"
        case .night: return "Night Mode"
        case .solid: return "Solid amber"
        case .off: return "Off"
        }
    }
}
enum LightState: String, Codable { case active, unplugged, warning, unavailable, failed }
struct LightReport: Codable, Equatable {
    let mode: Mode
    let state: LightState
    let led: Int
    let revision: UInt64
    var description: String {
        switch state {
        case .unplugged: return "Saved for reconnect"
        case .warning: return "Check charging status"
        case .unavailable: return "Light unavailable"
        case .failed: return "Change unconfirmed"
        case .active:
            return [0:"System controlled",1:"Light off",3:"Green",4:"Solid amber",6:"Slow amber blink"][led] ?? "Check indicator"
        }
    }
}
struct Supply {
    var connected: Bool?
    var capable: Bool?
    var charging: Bool?
    var fault: Bool
}
@objc protocol LightProtocol {
    func status(reply: @escaping (Data) -> Void)
    func setMode(_ name: String, reply: @escaping (Data) -> Void)
}
