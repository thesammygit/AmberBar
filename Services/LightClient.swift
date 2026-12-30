import Foundation

struct LightClient {
    func fetch(_ mode:Mode?=nil, completion:@escaping (LightReport?)->Void) {
        #if PREVIEW
        let connection=NSXPCConnection(machServiceName:serviceName)
        #else
        let connection=NSXPCConnection(machServiceName:serviceName,options:.privileged)
        #endif
        connection.remoteObjectInterface=NSXPCInterface(with:LightProtocol.self)
        connection.setCodeSigningRequirement(requirement(helperHash))
        let ticket=PendingReply()
        func resolve(_ data:Data?) {
            ticket.run {
                connection.invalidate()
                let report=data.flatMap { try? JSONDecoder().decode(LightReport.self,from:$0) }
                DispatchQueue.main.async { completion(report) }
            }
        }
        connection.interruptionHandler={resolve(nil)}
        connection.invalidationHandler={resolve(nil)}
        connection.resume()
        DispatchQueue.main.asyncAfter(deadline:.now()+3) { resolve(nil) }
        guard let remote=connection.remoteObjectProxyWithErrorHandler({ _ in resolve(nil) }) as? LightProtocol else { resolve(nil); return }
        if let mode { remote.setMode(mode.rawValue,reply:{resolve($0)}) }
        else { remote.status(reply:{resolve($0)}) }
    }
}
