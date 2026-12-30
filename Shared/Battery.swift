import Foundation
import IOKit

func batteryProperties() -> [String:Any] {
    let b = IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("AppleSmartBattery"))
    guard b != 0 else { return [:] }
    defer { IOObjectRelease(b) }
    var properties: Unmanaged<CFMutableDictionary>?
    guard IORegistryEntryCreateCFProperties(b, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS else { return [:] }
    return properties?.takeRetainedValue() as? [String:Any] ?? [:]
}
extension Supply {
    init(_ properties:[String:Any]) {
        func flag(_ name:String) -> Bool? { (properties[name] as? NSNumber)?.boolValue }
        self.init(connected:flag("ExternalConnected"),capable:flag("ExternalChargeCapable"),
                  charging:flag("IsCharging"),
                  fault:flag("BatteryInstalled") != true || flag("ChargingFault") == true ||
                  flag("PermanentFailureStatus") == true || properties["ErrorCondition"] != nil)
    }
}
