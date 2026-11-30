// Where the VM lives: shared by both menu-bar apps (compiled in with plain swiftc, no product strings).
//
// API
//   VMLocation.info(path)          free space and whether the path is on another volume than the home folder
//                                  (external or network drive) or on a drive that isn't connected
//   VMLocation.choose(message:prompt:folderName:)   folder chooser; returns <chosen>/<folderName>, or nil
//   VMLocation.confirmMove(product:os:to:)          the "this will shut it down, and needs the drive connected" alert
//   LocationNotice(path:needGB:product:)            under a location: free space, "not enough room", the external-drive warning
import SwiftUI
import AppKit

enum VMLocation {
    struct Info {
        var freeGB: Double?
        var external: Bool
        var missingVolume: Bool
        var volume: String?
    }

    static func info(_ path: String) -> Info {
        let expanded = (path as NSString).expandingTildeInPath
        var volume: String? = nil
        if expanded.hasPrefix("/Volumes/") {
            volume = "/Volumes/" + (expanded.dropFirst("/Volumes/".count).split(separator: "/").first.map(String.init) ?? "")
        }
        if let v = volume, !FileManager.default.fileExists(atPath: v) {
            return Info(freeGB: nil, external: true, missingVolume: true, volume: v)
        }
        var dir = URL(fileURLWithPath: expanded)
        while !FileManager.default.fileExists(atPath: dir.path) && dir.path != "/" { dir.deleteLastPathComponent() }
        let keys: Set<URLResourceKey> = [.volumeAvailableCapacityForImportantUsageKey, .volumeURLKey]
        let vals = try? dir.resourceValues(forKeys: keys)
        let home = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeURLKey])
        let free = vals?.volumeAvailableCapacityForImportantUsage.map { Double($0) / 1_073_741_824 }
        let other = (vals?.volume?.path).flatMap { v in (home?.volume?.path).map { $0 != v } } ?? false
        return Info(freeGB: free, external: other, missingVolume: false, volume: volume)
    }

    static func externalWarning(_ product: String, _ i: Info) -> String {
        if i.missingVolume { return "The drive \(i.volume ?? "") isn't connected." }
        return "This isn't the Mac's own disk. \(product) only works while the drive is connected, and unplugging it while the VM runs can damage the VM. External drives are usually slower than the internal SSD."
    }

    static func choose(message: String, prompt: String, folderName: String) -> String? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.canCreateDirectories = true
        panel.prompt = prompt; panel.message = message
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return url.appendingPathComponent(folderName).path
    }

    /// Yes/no before a move. The CLI still checks space and write access before it stops anything.
    static func confirmMove(product: String, os: String, to dest: String) -> Bool {
        let i = info(dest)
        let alert = NSAlert()
        alert.messageText = "Move \(os) to \((dest as NSString).abbreviatingWithTildeInPath)?"
        var text = "\(os) is shut down while its files are copied, including your apps, data and snapshots. Nothing is deleted from the old place until the copy has worked."
        if let f = i.freeGB { text += String(format: " %.0f GB is free there.", f) }
        if i.external { text += "\n\n" + externalWarning(product, i) }
        alert.informativeText = text
        alert.alertStyle = i.external ? .warning : .informational
        alert.addButton(withTitle: "Move")
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn && !i.missingVolume
    }
}

struct LocationNotice: View {
    var path: String
    var needGB: Double? = nil
    var product: String

    var body: some View {
        let i = VMLocation.info(path)
        VStack(alignment: .leading, spacing: 4) {
            if let f = i.freeGB {
                if let n = needGB, f < n {
                    note(String(format: "Only %.0f GB is free here; about %.0f GB is needed. Choose another location or free up space.", f, n), warn: true)
                } else {
                    note(String(format: "%.0f GB free.", f), warn: false)
                }
            }
            if i.external { note(VMLocation.externalWarning(product, i), warn: true) }
        }
    }
}
