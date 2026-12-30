import Foundation
func portableTests(){
    let air=HardwareProfile(chip:"Apple M2",fans:0)
    check(air.label=="M2" && air.fanless,"M2 without fans")
    check(!air.indicators.contains(.fans),"no fan menu on Air")
    let d:[String:Any]=["PowerTelemetryData":["SystemLoad":8150]]
    let values=["Tp1h":55.0,"Tp05":45.0,"Tg0j":42.0,"TB0T":32.0,"F0Ac":2000.0]
    let s=Snapshot(d,profile:air){values[$0] ?? .nan}
    check(s.fan1==nil && s.fan2==nil && s.cpu==50 && s.gpu==42,"M2 computes available temperatures, hides fans")
    let newer=HardwareProfile(chip:"Apple M4",fans:nil)
    check(newer.label=="M4" && newer.fanless,"fanless Apple silicon Air even without fan key")
    check(HardwareProfile(chip:"Apple M3 Pro",fans:2).fanless == false,"active cooling on Pro")
    check(!HardwareProfile(chip:"Apple M1 Pro",fans:2).fanless,"M1 Pro fan rows")
    let future=HardwareProfile(chip:"Apple M99",fans:0)
    check(future.cpuKeys.isEmpty && future.gpuKeys.isEmpty,"unknown chips omit unverified mappings")
    var keys=[String]()
    for mode in [Indicator.watts,.icon,.fans,.temperature] {
        keys=[]
        let point=Snapshot(d,profile:air,only:mode){ key in keys.append(key);return values[key] ?? .nan }
        check(point.watts==8.15,"always record power")
        check(mode == .temperature ? keys==air.cpuKeys : keys.isEmpty,"skip hidden sensors for "+mode.rawValue)
    }
}
