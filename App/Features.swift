// Funktionen von AppVol: jede einzeln abschaltbar (Einstellungen → Funktionen).
// Neue Funktion: einen Fall in `Feature` ergänzen, Titel/Standard/Tab festlegen
// und in `FeatureViews` die Ansicht im Panel und den Abschnitt in den Einstellungen eintragen.

import SwiftUI

enum Feature: String, CaseIterable, Identifiable {
    case volume, outputDevice, media, claude, shelf, scan, print, transcribe, safari, mail, calendar, contacts, homeassistant, charging, voice

    var id: String { rawValue }

    var title: String {
        switch self {
        case .volume: "Lautstärke"
        case .outputDevice: "Ausgabegerät"
        case .media: "Musik"
        case .claude: "Claude"
        case .shelf: "Ablage"
        case .scan: "Scan"
        case .print: "Drucken"
        case .transcribe: "Transkript"
        case .safari: "Safari-MCP"
        case .mail: "Mail-MCP"
        case .calendar: "Kalender-MCP"
        case .contacts: "Kontakte-MCP"
        case .homeassistant: "Home Assistant"
        case .charging: "Ladeleistung"
        case .voice: "Voice-Agent"
        }
    }

    var summary: String {
        switch self {
        case .volume: "Gesamtlautstärke und Lautstärke pro App (0–300 %)"
        case .outputDevice: "Ausgabegerät oben im Lautstärke-Tab wechseln"
        case .media: "Was gerade läuft (Musik, Spotify, Browser …) mit Cover, Play/Pause, Vor/Zurück"
        case .claude: "Status deiner Claude-Code-Sitzungen, Aufploppen bei fertig/Rückfrage"
        case .shelf: "Dateien per Drag & Drop kurz in der Notch ablegen"
        case .scan: "Scan-Knopf: Netzwerkscanner (eSCL/AirScan) scannt ein PDF in die Ablage"
        case .print: "Datei auf die Notch ziehen → Drucker wählen → Druck über CUPS (lp)"
        case .transcribe: "Video oder Audio auf die Notch ziehen → lokales Transkript (whisper.cpp)"
        case .safari: "Zeitschalter für einen lokalen Safari-MCP-Server"
        case .mail: "Zeitschalter für einen lokalen Mail-MCP-Server"
        case .calendar: "Zeitschalter für einen lokalen Kalender-MCP-Server"
        case .contacts: "Zeitschalter für einen lokalen Kontakte-MCP-Server"
        case .homeassistant: "Geräte und Sensoren aus deinem Home Assistant schalten und anzeigen"
        case .charging: "Beim Laden die Leistung in Watt neben der Notch anzeigen"
        case .voice: "Zustand des Sprach-Agenten (voice-agent) anzeigen, Anruf und Notbremse schalten"
        }
    }

    /// Symbol im Tab (SF Symbols); nur der aktive Tab zeigt zusätzlich den Titel, damit alle in die Notch passen.
    var icon: String {
        switch self {
        case .volume: "speaker.wave.2.fill"
        case .outputDevice: "hifispeaker.2"
        case .media: "music.note"
        case .claude: "sparkle"
        case .shelf: "tray.full"
        case .scan: "scanner"
        case .print: "printer"
        case .transcribe: "waveform"
        case .safari: "safari"
        case .mail: "envelope"
        case .calendar: "calendar"
        case .contacts: "person.crop.circle"
        case .homeassistant: "house"
        case .charging: "bolt.fill"
        case .voice: "mic.circle"
        }
    }

    /// Ohne Einrichtung nutzlose Funktionen sind standardmäßig aus.
    var defaultOn: Bool {
        switch self {
        case .volume, .outputDevice, .media, .shelf, .charging: true
        case .claude, .scan, .print, .safari, .mail, .calendar, .contacts, .homeassistant, .transcribe: false
        case .voice: FileManager.default.fileExists(atPath: VoiceStatus.dir.appendingPathComponent("status.json").path)  // an, sobald der Agent einmal lief
        }
    }

    /// Zeitschalter für einen MCP-Server; alle eingeschalteten teilen sich einen Tab.
    var isMCP: Bool { [.safari, .mail, .calendar, .contacts].contains(self) }

    /// Hat einen eigenen Tab im Panel (sonst nur Einstellungen / Anzeige neben der Notch).
    var hasTab: Bool { self != .outputDevice && self != .charging }
}

/// Lokale Einstellungen (UserDefaults). Persönliche Werte landen nur hier, nie im Code.
@MainActor
final class Prefs: ObservableObject {
    static let shared = Prefs()
    private let d = UserDefaults.standard

    @Published var enabled: Set<Feature>
    @Published var shelfClear: ShelfClear { didSet { d.set(shelfClear.rawValue, forKey: "shelf.clear") } }
    @Published var shelfHours: Int { didSet { d.set(shelfHours, forKey: "shelf.hours") } }
    @Published var mcpDirs: [Feature: String] { didSet { for (f, dir) in mcpDirs { d.set(dir, forKey: "\(f.rawValue).dir") } } }  // z.B. „safari.dir“
    @Published var transcribeModel: String { didSet { d.set(transcribeModel, forKey: "transcribe.model") } }
    @Published var transcribeLang: String { didSet { d.set(transcribeLang, forKey: "transcribe.lang") } }
    @Published var transcribeCopy: Bool { didSet { d.set(transcribeCopy, forKey: "transcribe.copy") } }
    @Published var scanName: String { didSet { d.set(scanName, forKey: "scan.name") } }    // Bonjour-Name des Scanners, leer = automatisch
    @Published var scanHost: String { didSet { d.set(scanHost, forKey: "scan.host") } }    // optionale Adresse, wenn Bonjour fehlt
    @Published var scanFeeder: Bool { didSet { d.set(scanFeeder, forKey: "scan.feeder") } }  // true = Vorlageneinzug, false = Vorlagenglas
    @Published var scanDuplex: Bool { didSet { d.set(scanDuplex, forKey: "scan.duplex") } }  // beidseitig (nur mit Einzug)
    @Published var printer: String { didSet { d.set(printer, forKey: "print.printer") } }  // CUPS-Warteschlange, leer = Standard von macOS
    @Published var printOptions: String { didSet { d.set(printOptions, forKey: "print.options") } }
    // Claude-Teilfunktionen, standardmäßig aus
    @Published var claudePermissions: Bool { didSet { d.set(claudePermissions, forKey: "claude.permissions") } }
    @Published var claudeUsage: Bool { didSet { d.set(claudeUsage, forKey: "claude.usage") } }
    @Published var mcpNoLock: Bool { didSet { d.set(mcpNoLock, forKey: "mcp.nolock") } }  // Standard an

    enum ShelfClear: String, CaseIterable { case restart, interval }

    private init() {
        // bool(forKey:) versteht auch "YES" aus Startargumenten (-feature.claude YES)
        enabled = Set(Feature.allCases.filter { UserDefaults.standard.object(forKey: "feature.\($0.rawValue)") == nil ? $0.defaultOn : UserDefaults.standard.bool(forKey: "feature.\($0.rawValue)") })
        shelfClear = ShelfClear(rawValue: d.string(forKey: "shelf.clear") ?? "") ?? .restart
        shelfHours = max(1, d.integer(forKey: "shelf.hours") == 0 ? 1 : d.integer(forKey: "shelf.hours"))
        mcpDirs = Dictionary(uniqueKeysWithValues: Feature.allCases.filter(\.isMCP).map { ($0, UserDefaults.standard.string(forKey: "\($0.rawValue).dir") ?? "") })
        transcribeModel = d.string(forKey: "transcribe.model") ?? ""
        transcribeLang = d.string(forKey: "transcribe.lang") ?? "auto"
        transcribeCopy = d.bool(forKey: "transcribe.copy")
        scanName = d.string(forKey: "scan.name") ?? ""
        scanHost = d.string(forKey: "scan.host") ?? ""
        scanFeeder = d.bool(forKey: "scan.feeder")
        scanDuplex = d.bool(forKey: "scan.duplex")
        printer = d.string(forKey: "print.printer") ?? ""
        printOptions = d.string(forKey: "print.options") ?? ""
        claudePermissions = d.bool(forKey: "claude.permissions")
        claudeUsage = d.bool(forKey: "claude.usage")
        mcpNoLock = d.object(forKey: "mcp.nolock") == nil ? true : d.bool(forKey: "mcp.nolock")
    }

    func isOn(_ f: Feature) -> Bool { enabled.contains(f) }

    func set(_ f: Feature, _ on: Bool) {
        if on { enabled.insert(f) } else { enabled.remove(f) }
        d.set(on, forKey: "feature.\(f.rawValue)")
    }

    func binding(_ f: Feature) -> Binding<Bool> {
        Binding(get: { self.isOn(f) }, set: { self.set(f, $0) })
    }
}
