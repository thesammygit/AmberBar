import Foundation

struct HardwareProfile {
    let label:String
    let fanless:Bool
    let cpuKeys:[String]
    let gpuKeys:[String]
    var indicators:[Indicator] { Indicator.allCases.filter{ !fanless || $0 != .fans } }

    // Family-specific candidate keys. Each individual reading must also be
    // present and plausible. Sensor naming is not a public Apple interface.
    init(chip:String, fans:Int?) {
        let name=chip.replacingOccurrences(of:"Apple ",with:"")
        label=name.isEmpty ? "Mac" : name
        fanless=fans.map{$0 == 0} ?? ["M2","M3","M4","M5"].contains(name)
        switch name.split(separator:" ").first {
        case "M1":
            cpuKeys=["Tp01","Tp05","Tp09","Tp0D","Tp0H","Tp0L","Tp0P","Tp0T","Tp0X","Tp0b"]
            gpuKeys=["Tg05","Tg0D","Tg0L","Tg0T"]
        case "M2":
            cpuKeys=["Tp01","Tp05","Tp09","Tp0D","Tp0X","Tp0b","Tp0f","Tp0j","Tp1h","Tp1t","Tp1p","Tp1l"]
            gpuKeys=["Tg0f","Tg0j"]
        case "M3":
            cpuKeys=["Tp04","Tp05","Tp06","Tp0C","Tp0D","Tp0E","Tp0K","Tp0L","Tp0M","Te04","Te05","Te06","Te0G","Te0H","Te0I"]
            gpuKeys=["Tg04","Tg05","Tg0C","Tg0D","Tg0K","Tg0L"]
        case "M4":
            cpuKeys=["Tp01","Tp05","Tp09","Tp0D","Tp0V","Tp0Y","Tp0b","Tp0e","Te05","Te0S","Te09","Te0H"]
            gpuKeys=["Tg0G","Tg0H","Tg1U","Tg1k","Tg0K","Tg0L","Tg0d","Tg0e","Tg0j","Tg0k"]
        case "M5":
            cpuKeys=["Tp00","Tp04","Tp08","Tp0C","Tp0G","Tp0K","Tp0O","Tp0R","Tp0U","Tp0X","Tp0a","Tp0d","Tp0g","Tp0j","Tp0m","Tp0p","Tp0u","Tp0y"]
            gpuKeys=[]
        default:
            cpuKeys=[];gpuKeys=[]
        }
    }
}
