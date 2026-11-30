// Drucken: Datei auf die Notch ziehen → Druckauswahl → Druck über lp. Drucker kommen aus macOS (CUPS).

import Foundation
import SwiftUI

@MainActor
final class PrintController: ObservableObject {
    static let shared = PrintController()

    @Published var files: [URL] = []
    @Published var printers: [String] = []
    @Published var status = ""
    @Published var busy = false
    /// Standarddrucker von macOS, falls in den Einstellungen nichts gewählt ist.
    @Published var systemDefault = ""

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
        let args = Lp.arguments(printer: chosen, options: Prefs.shared.printOptions, files: files.map(\.path))
        busy = true
        status = "Druckt auf \(chosen) …"
        Task {
            defer { busy = false }
            do {
                status = try await Task.detached { try Lp.run(args) }.value
                files = []
            } catch {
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
        TextField("Optionen (optional)", text: $prefs.printOptions, prompt: Text("z. B. media=A4 sides=two-sided-long-edge"))
        Text("Optionen sind CUPS-Optionen, durch Leerzeichen getrennt. Leer lassen für die Standardeinstellungen des Druckers.")
            .font(.caption).foregroundStyle(.secondary)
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
