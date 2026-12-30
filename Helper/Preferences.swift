import Foundation
struct Preferences {
    let url:URL
    func save(_ value:Mode)->Bool {
        do {
            try Data(value.rawValue.utf8).write(to:url,options:.atomic)
            return true
        } catch { return false }
    }
    func read()->Mode? {
        guard let data=try? Data(contentsOf:url), data.count < 32 else { return nil }
        return Mode(rawValue:String(decoding:data,as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines))
    }
}
