import Foundation
func interactionTests() {
    var s=LightStore()
    let apple=LightReport(mode:.apple,state:.active,led:4,revision:2)
    let night=LightReport(mode:.night,state:.active,led:4,revision:3)
    check(s.click(option:false) == .showPanel,"click opens panel")
    check(s.click(option:true) == .showPanel,"unknown mode opens panel")
    let start=s.begin(nil)!
    _=s.receive(apple,for:start)
    check(s.click(option:true) == .choose(.night),"Option-click enters Night")
    let old=s.begin(nil)!
    check(s.begin(nil)==nil,"poll cannot supersede a pending read before timeout")
    guard let choice=s.begin(.night) else {check(false,"switch supersedes read");return}
    check(s.begin(.apple)==nil && s.begin(nil)==nil,"block duplicates and reads during change")
    _=s.receive(night,for:choice)
    _=s.receive(apple,for:old)
    check(s.report==night && s.click(option:true) == .choose(.apple),"ignore old reply")
    guard let failed=s.begin(.apple) else { check(false,"allow retry");return }
    _=s.receive(nil,for:failed)
    check(s.report==nil && s.issue != nil && s.selected==nil,"missing helper no false success")
    guard let wrong=s.begin(.night) else {check(false,"allow choice after error");return}
    _=s.receive(apple,for:wrong)
    check(s.issue != nil && s.selected != .night,"reject unintended mode")
    check(s.retryMode == .night,"retry failed mode selection")
    let retry=s.begin(nil)!
    _=s.receive(apple,for:retry)
    check(s.issue==nil && s.selected == .apple,"refresh after failure")
    let slow=s.begin(nil)!
    _=s.begin(nil)
    _=s.receive(nil,for:slow)
    check(s.selected==nil && s.issue != nil,"hung service clears previous success")
    check(s.click(option:false) == .showPanel,"plain click never changes light")
    check(Indicator.watts.label(nil)=="—" && Indicator.icon.label(nil)=="","compact labels")
}
