import Foundation

func serviceTests() {
    let hash = String(repeating:"a",count:40)
    check(accepted(1001,owner:1001,hash:hash),"accept installing user")
    check(!accepted(1002,owner:1001,hash:hash),"refuse another account")
    check(!accepted(1001,owner:1001,hash:"bad"),"refuse invalid client signature config")
    check(!accepted(1001,owner:1001,hash:String(repeating:"Z",count:40)),"require hex")
    check(Mode(rawValue:"6") == nil && Mode(rawValue:"write") == nil,"no arbitrary values")
    let request=PendingReply()
    var returned = [Int]()
    request.run { returned.append(1) }
    request.run { returned.append(2) }
    check(returned == [1],"late result after timeout ignored")
    let url = URL(fileURLWithPath:NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:url) }
    let prefs=Preferences(url:url)
    check(prefs.save(.night) && Preferences(url:url).read() == .night,"persist Night")
    check(prefs.save(.apple) && Preferences(url:url).read() == .apple,"persist Default")
}
