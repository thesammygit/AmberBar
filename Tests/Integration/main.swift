import Foundation
let target=CommandLine.arguments.last!
let client=LightClient()
client.fetch(Mode(rawValue:target)) { report in
    if target=="refused" { print("rejected:",report == nil); exit(report == nil ? 0 : 1) }
    guard let r=report else { print("service unavailable"); exit(1) }
    print(r.mode.rawValue,r.state.rawValue,r.led,r.revision)
    exit(r.mode.rawValue==target && r.state == .active ? 0:1)
}
dispatchMain()
