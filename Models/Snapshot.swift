import Foundation

struct Snapshot {
    var watts, batteryWatts, cpu, gpu, battery, fan1, fan2:Double?
    var percent,cycles:Int?
    var supply: Supply
    var full:Bool
    var pressure:String
    var chargeLabel:String {
        if supply.connected == false { return "On battery" }
        if supply.fault { return "Check battery" }
        if supply.charging == true { return "Charging" }
        if full { return "Fully charged" }
        if supply.charging == false { return "Not charging" }
        return "Unavailable"
    }
    init(_ d:[String:Any],profile:HardwareProfile,only:Indicator?=nil,sensor:(String)->Double) {
        supply=Supply(d)
        full = (d["FullyCharged"] as? NSNumber)?.boolValue == true
        func valid(_ d:Double?, _ range:ClosedRange<Double>) -> Double? {
            guard let d, d.isFinite, range.contains(d) else { return nil }
            return d
        }
        func mean(_ keys:[String])->Double? {
            let values=keys.compactMap{valid(sensor($0),5...125)}
            return values.isEmpty ? nil : values.reduce(0,+)/Double(values.count)
        }
        if only == nil || only == .temperature { cpu=mean(profile.cpuKeys) }
        if only == nil {
            gpu=mean(profile.gpuKeys)
            battery=mean(["TB0T","TB1T","TB2T"])
        }
        if !profile.fanless && (only == nil || only == .fans) {
            fan1=valid(sensor("F0Ac"),0...12000)
            fan2=valid(sensor("F1Ac"),0...12000)
        }
        let power=d["PowerTelemetryData"] as? [String:Any]
        watts=valid((power?["SystemLoad"] as? NSNumber)?.doubleValue,1...300000).map{$0/1000}
        if let volts=valid((d["Voltage"] as? NSNumber)?.doubleValue,5000...25000),
           let amps=(d["InstantAmperage"] ?? d["Amperage"]) as? NSNumber,
           let ma=valid(Double(amps.int64Value),-30000...30000) {
            batteryWatts=valid(volts*ma/1_000_000,-300...300)
        }
        percent=valid((d["CurrentCapacity"] as? NSNumber)?.doubleValue,0...100).map{Int($0)}
        cycles=valid((d["CycleCount"] as? NSNumber)?.doubleValue,0...100000).map{Int($0)}
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: pressure="Nominal"
        case .fair: pressure="Fair"
        case .serious: pressure="Serious"
        case .critical: pressure="Critical"
        @unknown default: pressure="Unavailable"
        }
    }
}
