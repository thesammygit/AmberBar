import Foundation

var count = 0
var failures = 0
func check(_ result: @autoclosure () -> Bool, _ name:String) {
    count += 1
    if !result() { failures += 1; print("FAIL",name) }
}
func finish() {
    print("\(count) checks, \(failures) failed")
    if failures != 0 { exit(1) }
}
func policyTests() {
    var source = Supply(connected:true,capable:true,charging:false,fault:false)
    var led=4, writes=[Int](), saved=Mode.night, permit=true, storage=true
    func restart() -> Controller {
        Controller(mode:saved, power:{source},read:{led},write:{ value in
            writes.append(value)
            if permit { led = value == 0 ? 3 : value }
            return permit
        },save:{ if storage {saved=$0}; return storage })
    }
    var c=restart()
    check(c.update().state == .active && writes.isEmpty,"already solid")
    let apple=c.update(.apple)
    check(apple.mode == .apple && apple.state == .active && apple.led == 3 && writes == [0],"handoff accepts firmware color")
    led=4; source.charging=true
    for _ in 0...4 { _=c.update() }
    check(c.update(.apple).mode == .apple && writes == [0],"Apple survives callback, repeated selection and timer")
    check(c.update(.night).led == 6 && saved == .night,"night charging")
    check(c.update().revision > apple.revision && writes == [0,6],"no repeated writes")
    source.charging=false
    check(c.update().led == 4,"paused at any percentage")
    source.connected=false
    check(c.update().state == .unplugged && writes.last==0,"release when disconnected")
    check(c.update(.apple).state == .unplugged && saved == .apple,"offline Apple choice")
    check(c.update(.night).state == .unplugged && saved == .night,"offline Night choice")
    c=restart()
    source.connected=true
    check(c.update().led == 4,"restart then reconnect")
    source.fault=true
    check(c.update().state == .warning && writes.last==0,"fault gives control back")
    source.fault=false; led=7
    let n=writes.count
    check(c.update().state == .warning && writes.count==n,"leave unknown mode alone")
    led=4; source.charging=nil
    check(c.update().state == .warning && writes.last==0,"missing readings leave control to firmware")
    source.charging=true; permit=false
    check(c.update().state == .failed,"report write failure")
    permit=true; _=c.update()
    check(led==6,"recover after failure")
    storage=false
    check(c.update(.off).state == .failed && saved == .night && led == 6,"storage failure leaves policy")
    storage=true
    check(c.update(.off).led == 1 && c.update(.solid).led == 4,"advanced controls")
    led = -1
    check(c.update().state == .unavailable,"read failure")
    led=4
    _=c.update(.apple); c=restart(); _=c.update()
    check(c.mode == .apple && led==3,"remember Apple on restart")
    let before=c.update()
    led=4; let w=writes.count
    check(c.observe(last:before).led==4 && writes.count==w,"live color after firmware reset without writing")
    source.connected=false
    check(c.observe(last:before).state == .unplugged,"fresh cable status")
    led = -1; source.connected=true
    check(c.observe(last:before).state == .unavailable,"discard stale LED when read unavailable")
}
func firmwareTiming() {
    var actual=3, requested=3, remaining=0, writes=0
    var delay=3
    let c=Controller(mode:.apple,power:{Supply(connected:true,capable:true,charging:false,fault:false)},read:{
        if remaining>0 {remaining -= 1; return actual}
        actual=requested; return actual
    },write:{value in requested=value==0 ? 3 : value; remaining=delay; writes += 1; return true},save:{_ in true})
    let night=c.update(.night)
    check(night.led==4 && night.state == .active && writes==1,"confirm delayed Night readback without extra writes")
    actual=4; requested=4; remaining=0; delay=1
    let apple=c.update(.apple)
    check(apple.led==3 && apple.state == .active,"let Apple color settle")
    delay=2
    let off=c.update(.off)
    check(off.led==1 && off.state == .active,"off waits for confirmation")
    delay=50
    let stuck=c.update(.night)
    check(stuck.state == .failed,"bounded wait times out on real mismatch")
    remaining=0
    check(c.observe(last:stuck).state == .active,"late confirmation clears warning")
}
