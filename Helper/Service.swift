import Foundation
import IOKit.ps

final class Service: NSObject, NSXPCListenerDelegate, LightProtocol {
    let controller:Controller
    let owner:uid_t
    let clientHash:String
    var report:LightReport
    init(controller:Controller, owner:uid_t, hash:String) {
        self.controller=controller
        self.owner=owner
        self.clientHash=hash
        self.report=controller.update()
    }
    func listener(_ listener:NSXPCListener, shouldAcceptNewConnection connection:NSXPCConnection) -> Bool {
        guard accepted(connection.effectiveUserIdentifier,owner:owner,hash:clientHash) else { return false }
        connection.setCodeSigningRequirement(requirement(clientHash))
        connection.exportedInterface=NSXPCInterface(with:LightProtocol.self)
        connection.exportedObject=self
        connection.resume()
        return true
    }
    func tick() { report=controller.update() }
    func status(reply:@escaping (Data)->Void) {
        DispatchQueue.main.async { reply((try? JSONEncoder().encode(self.controller.observe(last:self.report))) ?? Data()) }
    }
    func setMode(_ name:String,reply:@escaping (Data)->Void) {
        guard name.utf8.count <= 5, let choice=Mode(rawValue:name) else { reply(Data()); return }
        DispatchQueue.main.async {
            self.report=self.controller.update(choice)
            reply((try? JSONEncoder().encode(self.report)) ?? Data())
        }
    }
}
@main
enum Daemon {
    static func main() {
        let args=CommandLine.arguments
        #if PREVIEW
        var led=3
        let p=Preferences(url:URL(fileURLWithPath:args[3]))
        let c=Controller(mode:p.read() ?? .night,power:{Supply(connected:true,capable:true,charging:false,fault:false)},read:{led},write:{led = $0 == 0 ? 3 : $0;return true},save:p.save)
        #else
        guard geteuid()==0 else { exit(1) }
        umask(0o077)
        if args.count == 2 && args[1]=="restore" {
            guard [0,1,3,4,6].contains(Int(lightRead())), lightWrite(0)==0 else { exit(1) }
            exit(0)
        }
        let p=Preferences(url:URL(fileURLWithPath:"/Library/PrivilegedHelperTools/local.amberbar/state"))
        guard args.count==3 else { exit(2) }
        let c=Controller(mode:p.read() ?? .apple,power:{Supply(batteryProperties())},
                         read:{Int(lightRead())},write:{lightWrite(Int32($0))==0},save:p.save)
        #endif
        guard let owner=uid_t(args[1]),accepted(owner,owner:owner,hash:args[2]) else { exit(2) }
        let service=Service(controller:c,owner:owner,hash:args[2])
        let listener=NSXPCListener(machServiceName:serviceName)
        listener.delegate=service
        listener.resume()
        let context=Unmanaged.passUnretained(service).toOpaque()
        let changed:IOPowerSourceCallbackType = { ctx in
            if let ctx { Unmanaged<Service>.fromOpaque(ctx).takeUnretainedValue().tick() }
        }
        if let source=IOPSNotificationCreateRunLoopSource(changed,context)?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(),source,.defaultMode)
        }
        let timer=Timer.scheduledTimer(withTimeInterval:30,repeats:true) { _ in service.tick() }
        timer.tolerance=2
        withExtendedLifetime((service,listener,timer)) { CFRunLoopRun() }
    }
}
