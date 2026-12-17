// Voice-Agent-Tab: zeigt den Zustand des Sprach-Agenten (Repo voice-agent) und schaltet Anruf/Notbremse.
// Schnittstelle: ~/Library/Application Support/voice-agent/status.json lesen, leere Dateien TOGGLE / STOP dort anlegen.

import Foundation
import Combine
import SwiftUI

struct VoiceStatus: Equatable {
    var state = "aus", heard = "", step = "", said = ""
    var running = false

    static let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/voice-agent")

    /// `alive` prüft die PID; Standard: Prozess existiert (EPERM zählt als lebendig).
    static func parse(_ data: Data?, now: Date = Date(), alive: (Int32) -> Bool = { kill($0, 0) == 0 || errno == EPERM }) -> VoiceStatus {
        guard let data, let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return VoiceStatus() }
        var s = VoiceStatus()
        s.state = j["state"] as? String ?? "aus"
        s.heard = j["heard"] as? String ?? ""; s.step = j["step"] as? String ?? ""; s.said = j["said"] as? String ?? ""
        let ts = (j["ts"] as? Double) ?? 0, pid = (j["pid"] as? Int).map(Int32.init) ?? 0
        s.running = pid > 0 && alive(pid) && now.timeIntervalSince1970 - ts < 86400  // Datei älter als 1 Tag: Überbleibsel
        return s
    }

    static func read() -> VoiceStatus { parse(try? Data(contentsOf: dir.appendingPathComponent("status.json"))) }

    /// Steuerdatei anlegen (der Agent prüft sie alle 0,5 s und löscht TOGGLE selbst).
    static func send(_ name: String) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        FileManager.default.createFile(atPath: dir.appendingPathComponent(name).path, contents: Data(), attributes: [.posixPermissions: 0o600])
    }

    var color: Color {
        switch state {
        case "hört": .green
        case "denkt": .blue
        case "handelt": Color(red: 0.85, green: 0.46, blue: 0.34)  // Claude-Orange #D97757
        case "bestätigung": .yellow
        case "gestoppt": .red
        default: .gray
        }
    }

    var label: String { state == "bestätigung" ? "wartet auf Bestätigung" : state }
}

struct VoiceAgentView: View {
    @State private var s = VoiceStatus.read()
    private let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()  // läuft nur, solange der Tab sichtbar ist

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !s.running {
                Text("Voice-Agent läuft nicht.").foregroundStyle(.secondary)
            } else {
                HStack(spacing: 8) {
                    Circle().fill(s.color).frame(width: 10, height: 10)
                    Text(s.label).fontWeight(.semibold)
                    Spacer()
                    Button("Anruf") { VoiceStatus.send("TOGGLE") }.accessibilityLabel("Anruf an oder aus")
                    Button("Stopp") { VoiceStatus.send("STOP") }.accessibilityLabel("Notbremse")
                }
                if !s.heard.isEmpty { line("mic", s.heard) }
                if !s.step.isEmpty { line("bolt", s.step) }
                if !s.said.isEmpty { line("speaker.wave.2", s.said) }
            }
        }
        .lineLimit(2)
        .onReceive(tick) { _ in let n = VoiceStatus.read(); if n != s { s = n } }
    }

    private func line(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: icon).frame(width: 16).foregroundStyle(.secondary)
            Text(text).font(.caption)
            Spacer(minLength: 0)
        }
    }
}
