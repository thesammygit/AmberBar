import Foundation
#if PREVIEW
let serviceName = "local.amberbar.preview"
#else
let serviceName = "local.magsafe.amber"
#endif
func accepted(_ user:uid_t,owner:uid_t,hash:String) -> Bool {
    user == owner && owner > 0 && hash.utf8.count == 40 &&
        hash.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
}
func requirement(_ hash:String) -> String { "cdhash H\"" + hash + "\"" }

final class PendingReply {
    private let lock = NSLock()
    private var pending = true
    func run(_ completion:()->Void) {
        lock.lock()
        let first=pending
        pending=false
        lock.unlock()
        if first { completion() }
    }
}
