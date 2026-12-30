import Foundation
func sensorTests() {
    let pro=HardwareProfile(chip:"Apple M1 Pro",fans:2)
    var d:[String:Any]=["Voltage":12000,"InstantAmperage":Int64(-1250),"CurrentCapacity":79,
       "PowerTelemetryData":["SystemLoad":21230,"SystemPowerIn":41230],"AdapterDetails":["Watts":96],
       "IsCharging":false,"ExternalConnected":true,"BatteryInstalled":true,"CycleCount":250]
    let values=["Tp01":67.0,"Tp05":77.0,"Tp09":0.0,"Tg05":55.0,"F0Ac":0.0,"F1Ac":1900.0,"TB0T":33.0]
    let sample=Snapshot(d,profile:pro){values[$0] ?? .nan}
    check(sample.watts==21.23 && sample.batteryWatts == -15,"system load and discharge")
    check(sample.cpu==72 && sample.gpu==55 && sample.battery==33,"temperature averages exclude missing keys")
    check(sample.fan1==0 && sample.fan2==1900,"preserve actual zero fan")
    check(sample.percent==79 && sample.cycles==250 && sample.chargeLabel=="Not charging","charging independent of SOC")
    d["InstantAmperage"]=2000; d["IsCharging"]=true
    d["PowerTelemetryData"]=["SystemPowerIn":45678]
    let other=Snapshot(d,profile:pro){_ in .nan}
    check(other.batteryWatts==24 && other.watts==nil && other.chargeLabel=="Charging","never substitute input watts")
    check(other.cpu==nil && other.gpu==nil && other.fan1==nil,"missing fields unavailable")
    let missing=Snapshot([:],profile:pro){_ in .infinity}
    check(missing.batteryWatts==nil && missing.percent==nil && missing.fan1==nil && missing.watts==nil,"no false zeros")
    var history=History()
    for i in 0...902 { history.add(Double(i),at:Date(timeIntervalSince1970:Double(i))) }
    check(history.samples.count==901 && history.samples.first?.watts==2,"evict at 15 minutes")
    history.add(nil,at:Date(timeIntervalSince1970:903))
    check(history.latest == Date(timeIntervalSince1970:903),"chart advances even while data missing")
    history.add(21,at:Date(timeIntervalSince1970:904))
    check(history.samples.last?.segment != history.samples.first?.segment,"gap for missing values")
    history.add(12,at:Date(timeIntervalSince1970:950))
    check(history.samples.last?.segment != history.samples.dropLast().last?.segment,"sleep gap")
    check(history.isStale(at:Date(timeIntervalSince1970:980)),"stale sample")
    history.add(22,at:Date(timeIntervalSince1970:905))
    check(history.samples.count==1,"clock moved backwards")
}
