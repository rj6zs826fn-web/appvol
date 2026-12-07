// Drucken: Datei auf die Notch ziehen → Druckauswahl → Druck über lp. Drucker kommen aus macOS (CUPS).

import Foundation
import os
import SwiftUI

private let log = Logger(subsystem: "io.github.appvol.notch", category: "print")  // Konsole/`log stream` → Druck

@MainActor
final class PrintController: ObservableObject {
    static let shared = PrintController()

    @Published var files: [URL] = []
    @Published var printers: [String] = []
    @Published var status = ""
    @Published var busy = false
    /// Standarddrucker von macOS, falls in den Einstellungen nichts gewählt ist.
    @Published var systemDefault = ""
    /// Anzahl Kopien für den nächsten Auftrag (lp -n).
    @Published var copies = 1
    /// Eingabe begrenzt auf 1…999 (direkt im Setter, nicht per didSet: das rekursiert bei @Published).
    var copiesBinding: Binding<Int> {
        Binding(get: { self.copies }, set: { v in
            self.copies = min(max(v, 1), 999)
            log.info("Kopien gesetzt: \(self.copies, privacy: .public) (Eingabe \(v, privacy: .public))")
        })
    }

    func open(_ urls: [URL]) {
        files = urls
        status = ""
        reload()
    }

    func reload() {
        printers = Lp.printers(lpstatE: Lp.lpstat("-e"))
        systemDefault = Lp.defaultPrinter(lpstatD: Lp.lpstat("-d")) ?? ""
    }

    func send() {
        let chosen = Prefs.shared.printer.isEmpty ? systemDefault : Prefs.shared.printer  // ohne Wahl: Standard von macOS
        guard !chosen.isEmpty else { status = "Kein Drucker eingerichtet – Systemeinstellungen → Drucker & Scanner"; return }
        guard !files.isEmpty else { status = "Erst eine Datei auf die Notch ziehen"; return }
        let args = Lp.arguments(printer: chosen, options: Prefs.shared.printOptions, files: files.map(\.path), copies: min(max(copies, 1), 999))
        log.info("Druck: \(args.joined(separator: " "), privacy: .public)")
        busy = true
        status = "Druckt auf \(chosen) …"
        Task {
            defer { busy = false }
            do {
                status = try await Task.detached { try Lp.run(args) }.value
                log.info("lp ok: \(self.status, privacy: .public)")
                files = []
            } catch {
                log.error("lp Fehler: \(error.localizedDescription, privacy: .public)")
                status = error.localizedDescription
            }
        }
    }
}

/// Drucker- und Optionsfelder; in der Notch (Tab „Drucken“) und in den Einstellungen gleich.
struct PrintFields: View {
    @ObservedObject var prefs = Prefs.shared
    @ObservedObject var ctl = PrintController.shared

    var body: some View {
        Picker("Drucker", selection: $prefs.printer) {
            Text(ctl.systemDefault.isEmpty ? "Standard" : "Standard (\(ctl.systemDefault))").tag("")
            ForEach(ctl.printers, id: \.self) { Text($0).tag($0) }
        }
        HStack {
            option("media", "Papier", [("A4", "A4"), ("A5", "A5"), ("A6", "A6"), ("Letter", "Letter")])
            option("sides", "Seiten", [("one-sided", "Einseitig"), ("two-sided-long-edge", "Beidseitig (lange Kante)"),
                                       ("two-sided-short-edge", "Beidseitig (kurze Kante)")])
            option("print-color-mode", "Farbe", [("color", "Farbig"), ("monochrome", "Schwarzweiß")])
        }
    }

    /// Auswahlmenü für eine CUPS-Option; „Standard“ übergibt nichts an lp.
    private func option(_ key: String, _ title: String, _ choices: [(String, String)]) -> some View {
        Picker(title, selection: Binding(get: { Lp.value(key, in: prefs.printOptions) },
                                         set: { prefs.printOptions = Lp.setting(key, to: $0, in: prefs.printOptions) })) {
            Text("\(title): Standard").tag("")
            ForEach(choices, id: \.0) { Text($0.1).tag($0.0) }
        }
        .labelsHidden()
    }
}

struct PrintView: View {
    @ObservedObject var ctl = PrintController.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if ctl.files.isEmpty {
                Text("Datei auf die Notch ziehen, dann wählst du hier den Drucker.").foregroundStyle(.secondary)
            } else {
                Text(ctl.files.map(\.lastPathComponent).joined(separator: ", "))
                    .font(.callout.weight(.semibold)).lineLimit(2)
            }
            PrintFields()
            HStack {
                Button("Drucken") { ctl.send() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(ctl.busy || ctl.files.isEmpty)
                if !ctl.files.isEmpty { Button("Verwerfen") { ctl.files = []; ctl.status = "" } }
                Spacer()
                HStack(spacing: 4) {
                    Text("Kopien").foregroundStyle(.secondary)
                    TextField("Kopien", value: ctl.copiesBinding, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .frame(width: 48)
                    Stepper("Kopien", value: ctl.copiesBinding, in: 1...999).labelsHidden()
                }
                .frame(width: 170, alignment: .trailing)  // feste Breite: die Zahl verschiebt die Auswahl nicht
            }
            if !ctl.status.isEmpty {
                Text(ctl.status).font(.caption).foregroundStyle(.secondary).lineLimit(3)
            }
        }
        .onAppear { ctl.reload() }
    }
}

struct PrintSettingsView: View {
    @ObservedObject var ctl = PrintController.shared

    var body: some View {
        PrintFields()
            .onAppear { ctl.reload() }
    }
}
