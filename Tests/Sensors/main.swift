import Foundation
let s=Sensors.snapshot()
print("System W, battery W, CPU, GPU, battery °C, fan 1/2, LED", [s.watts,s.batteryWatts,s.cpu,s.gpu,s.battery,s.fan1,s.fan2,Double(lightRead())].map{ $0.map{ String(format:"%.2f",$0) } ?? "n/a" })
print("SOC",s.percent ?? -1,"cycles",s.cycles ?? -1,s.chargeLabel,s.pressure)
print("Processor", Sensors.profile.label, "passive cooling", Sensors.profile.fanless)
func average(_ choice: Indicator?) -> Double {
    let initial=clock()
    for _ in 0..<30 { _=Sensors.snapshot(only:choice) }
    return 1000 * Double(clock()-initial)/Double(CLOCKS_PER_SEC)/30
}
let panel=average(nil)
let idle=average(.watts)
print(String(format:"CPU ms per sample (30 each): panel %.3f, collapsed watts %.3f",panel,idle))
