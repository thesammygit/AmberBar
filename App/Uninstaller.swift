import AppKit
import ServiceManagement

enum Uninstaller {
    static func confirm() {
        let alert=NSAlert()
        alert.messageText="Uninstall AmberBar?"
        alert.informativeText="This returns the light to Apple control and removes the app and its light helper."
        alert.addButton(withTitle:"Cancel")
        alert.addButton(withTitle:"Uninstall").hasDestructiveAction=true
        guard alert.runModal() == .alertSecondButtonReturn else { return }
        let command = #"do shell script "/bin/bash /Library/PrivilegedHelperTools/local.amberbar/remove.sh" with administrator privileges with prompt "Remove AmberBar and restore Apple control of the MagSafe light.""#
        var error:NSDictionary?
        let program=NSAppleScript(source:command)
        _=program?.executeAndReturnError(&error)
        if program == nil || error != nil {
            if (error?[NSAppleScript.errorNumber] as? Int) != -128 {
                let failure=NSAlert()
                failure.messageText="AmberBar couldn’t finish uninstalling."
                failure.informativeText="Check administrator access and try again."
                failure.runModal()
            }
            return
        }
        if SMAppService.mainApp.status == .enabled { try? SMAppService.mainApp.unregister() }
        NSApp.terminate(nil)
    }
}
