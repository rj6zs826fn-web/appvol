// Zeitschalter für lokale MCP-Server (Safari, Mail, Kalender, Kontakte).
// Jeder Server liest `<Ordner>/.enabled_until` (Unix-Zeit). AppVol schreibt nur diese Datei.

import AppKit
import IOKit.pwr_mgt
import SwiftUI

extension Feature {
    /// Öffentliches Repo des passenden Servers, zum Vorschlagen in Einstellungen und MCP-Tab.
    var mcpRepo: URL { URL(string: "https://github.com/rj6zs826fn-web/\(rawValue)-mcp")! }
}

@MainActor
final class McpSwitch: ObservableObject {
    @Published private(set) var until: [Feature: Date] = [:]

    private func flag(_ f: Feature) -> URL? {
        let dir = Prefs.shared.mcpDirs[f] ?? ""
        return dir.isEmpty ? nil : URL(fileURLWithPath: (dir as NSString).expandingTildeInPath).appendingPathComponent(".enabled_until")
    }

    func refresh() {
        var new: [Feature: Date] = [:]
        for f in Feature.allCases where f.isMCP {
            guard let file = flag(f), let t = try? String(contentsOf: file, encoding: .utf8),
                  let v = Double(t.trimmingCharacters(in: .whitespacesAndNewlines)), v > Date().timeIntervalSince1970 else { continue }
            new[f] = v.isInfinite ? .distantFuture : Date(timeIntervalSince1970: v)  // „inf“ = dauerhaft, solange entsperrt
        }
        if new != until { until = new }
        keepUnlocked(Prefs.shared.mcpNoLock && new.values.contains(.distantFuture))
    }

    /// Solange ein MCP dauerhaft an ist: Bildschirm nicht abschalten, also kein Bildschirmschoner und keine automatische Sperre
    /// (wie bei Videowiedergabe). Manuelles Sperren und Deckel zu wirken weiter.
    private var assertion: IOPMAssertionID = 0
    private func keepUnlocked(_ on: Bool) {
        if on, assertion == 0 {
            IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                                        IOPMAssertionLevel(kIOPMAssertionLevelOn), "AppVol: MCP dauerhaft an" as CFString, &assertion)
        } else if !on, assertion != 0 {
            IOPMAssertionRelease(assertion); assertion = 0
        }
    }
    var keepsUnlocked: Bool { assertion != 0 }

    /// minutes: nil = aus, .infinity = dauerhaft (schreibt „inf“; der Server prüft dann vor jedem Zugriff, ob der Mac entsperrt ist).
    func set(_ f: Feature, minutes: Double?) {
        guard let file = flag(f) else { return }
        let v = minutes.map { Date().timeIntervalSince1970 + $0 * 60 } ?? 0
        try? String(v).write(to: file, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)  // nur der Nutzer
        if minutes == nil { serverOff(dir: file.deletingLastPathComponent()) }
        refresh()
    }

    /// `server.py off` räumt zusätzlich auf (Safari: schließt Claudes Fenster). Aus ist oben schon geschrieben:
    /// fehlt python3 oder server.py, ist der Zugriff trotzdem aus.
    private func serverOff(dir: URL) {
        let script = dir.appendingPathComponent("server.py")
        guard FileManager.default.fileExists(atPath: script.path) else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
        p.arguments = ["-I", script.path, "off"]
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        try? p.run()
    }
}

/// Der gemeinsame MCP-Tab: eine Zeile je eingeschalteter Funktion.
struct McpView: View {
    @ObservedObject var sw: McpSwitch
    @ObservedObject var prefs = Prefs.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Feature.allCases.filter { $0.isMCP && prefs.isOn($0) }) { row($0) }
        }
    }

    private func row(_ f: Feature) -> some View {
        HStack {
            Image(systemName: f.icon).frame(width: 20)
            Text(f.title).frame(width: 100, alignment: .leading)
            if (prefs.mcpDirs[f] ?? "").isEmpty {
                Text("Kein Ordner (Einstellungen)").foregroundStyle(.secondary)
                Spacer()
                Link("Server holen", destination: f.mcpRepo).accessibilityLabel("\(f.title)-Server auf GitHub öffnen")
            } else {
                if let u = sw.until[f] {
                    Text(u == .distantFuture ? "AN dauerhaft" : "AN bis \(u.formatted(date: .omitted, time: .shortened))").foregroundStyle(.green)
                        .help(u == .distantFuture ? "An, solange der Mac entsperrt ist" : "")
                }
                else { Text("AUS").foregroundStyle(.secondary) }
                Spacer()
                Button("30 Min") { sw.set(f, minutes: 30) }.accessibilityLabel("\(f.title) 30 Minuten einschalten")
                Button("60 Min") { sw.set(f, minutes: 60) }.accessibilityLabel("\(f.title) 60 Minuten einschalten")
                Button("Dauerhaft") { sw.set(f, minutes: .infinity) }.accessibilityLabel("\(f.title) dauerhaft einschalten, solange der Mac entsperrt ist")
                Button("Aus") { sw.set(f, minutes: nil) }.accessibilityLabel("\(f.title) ausschalten")
            }
        }
        .lineLimit(1)
    }
}

struct McpSettings: View {
    let feature: Feature
    @ObservedObject var prefs = Prefs.shared

    var body: some View {
        let dir = Binding(get: { prefs.mcpDirs[feature] ?? "" }, set: { prefs.mcpDirs[feature] = $0 })
        HStack {
            TextField("Ordner des \(feature.title)-Servers", text: dir)
            Button("Wählen …") {
                let p = NSOpenPanel()
                p.canChooseDirectories = true; p.canChooseFiles = false
                if p.runModal() == .OK, let u = p.url { dir.wrappedValue = u.path }
            }
        }
        Toggle("Mac nicht automatisch sperren, solange ein MCP auf „Dauerhaft“ steht", isOn: $prefs.mcpNoLock)
            .help("Verhindert Bildschirmschoner, Abschalten des Bildschirms und damit die automatische Sperre. Gilt für alle MCPs.")
        Text("Der Ordner, in dem `server.py` des \(feature.title) liegt. Anleitung: siehe README, Abschnitt MCP-Zeitschalter.")
            .font(.caption).foregroundStyle(.secondary)
        Link("Noch keinen Server? \(feature.mcpRepo.absoluteString.replacingOccurrences(of: "https://", with: ""))", destination: feature.mcpRepo)
            .font(.caption)
    }
}
