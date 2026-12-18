// Selftest der MCP-Zeitschalter. Läuft in build.sh mit `-mail.dir <Temp-Ordner>` als Startargument.

import Foundation

@main
@MainActor
enum McpSwitchTest {
    static func check(_ ok: Bool, _ what: String) {
        if !ok { print("FEHLER: \(what)"); exit(1) }
    }

    static func main() throws {
        let dir = Prefs.shared.mcpDirs[.mail] ?? ""
        check(!dir.isEmpty, "Ordner aus Startargument")
        let file = dir + "/.enabled_until"
        let sw = McpSwitch()

        sw.set(.mail, minutes: 30)
        let v = Double(try String(contentsOfFile: file, encoding: .utf8)) ?? 0
        check(abs(v - Date().timeIntervalSince1970 - 1800) < 5, "Ablauf in 30 Minuten")
        check(try FileManager.default.attributesOfItem(atPath: file)[.posixPermissions] as? Int == 0o600, "nur der Nutzer")
        check(sw.until[.mail] != nil && sw.until.count == 1, "nur Mail ist an")
        check(sw.keepsUnlocked, "auch der Zeitschalter verhindert die automatische Sperre")

        sw.set(.mail, minutes: .infinity)
        check(try String(contentsOfFile: file, encoding: .utf8) == "inf", "Dauerhaft schreibt inf")
        check(sw.until[.mail] == .distantFuture, "Dauerhaft wird erkannt")
        check(sw.keepsUnlocked, "Dauerhaft verhindert die automatische Sperre")

        sw.set(.mail, minutes: nil)
        check(try String(contentsOfFile: file, encoding: .utf8) == "0.0", "Aus schreibt 0")
        check(sw.until.isEmpty, "alles aus")
        check(!sw.keepsUnlocked, "Aus gibt die Sperre wieder frei")
        print("mcp selftest ok")
    }
}
