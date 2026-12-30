import Foundation
enum Sensors {
    static let profile:HardwareProfile = {
        var name=[CChar](repeating:0,count:128)
        var size=name.count
        let chip=sysctlbyname("machdep.cpu.brand_string",&name,&size,nil,0)==0 ? String(cString:name) : ""
        let c=sensorOpen()
        defer { sensorClose(c) }
        let count=sensorRead(c,"FNum")
        return HardwareProfile(chip:chip,fans:(0...8).contains(count) ? Int(count):nil)
    }()
    static func snapshot(only:Indicator?=nil)->Snapshot {
        let needsSMC = only == nil || only == .temperature || (only == .fans && !profile.fanless)
        let c=needsSMC ? sensorOpen():0
        defer { sensorClose(c) }
        return Snapshot(batteryProperties(),profile:profile,only:only) { sensorRead(c,$0) }
    }
}
