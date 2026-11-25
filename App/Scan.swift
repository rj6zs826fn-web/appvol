// Scan-Knopf: scannt über den Netzwerkscanner (eSCL/AirScan) und legt das PDF in der Ablage ab.
// Scanner findet AppVol per Bonjour (_uscan._tcp); alternativ trägst du die Adresse in den Einstellungen ein.

import Foundation
import SwiftUI

@MainActor
final class ScanController: NSObject, ObservableObject, NetServiceBrowserDelegate {
    static let shared = ScanController()

    @Published var found: [String] = []   // Namen der gefundenen Scanner
    @Published var status = ""
    @Published var busy = false

    private var browser: NetServiceBrowser?
    private var services: [String: NetService] = [:]

    /// Sucht Scanner im Netz. Läuft nur, solange die Scan-Ansicht oder ihre Einstellungen offen sind (Bonjour-Zugriff).
    func startDiscovery() {
        browser?.stop()
        services = [:]
        found = []
        let b = NetServiceBrowser()
        b.delegate = self
        b.searchForServices(ofType: "_uscan._tcp.", inDomain: "local.")
        browser = b
    }

    nonisolated func netServiceBrowser(_ b: NetServiceBrowser, didFind s: NetService, moreComing: Bool) {
        Task { @MainActor in self.services[s.name] = s; self.found = self.services.keys.sorted() }
    }

    nonisolated func netServiceBrowser(_ b: NetServiceBrowser, didRemove s: NetService, moreComing: Bool) {
        Task { @MainActor in self.services[s.name] = nil; self.found = self.services.keys.sorted() }
    }

    func scan(into shelf: ShelfStore) {
        guard !busy else { return }
        busy = true
        status = "Scanne …"
        Task {
            defer { busy = false }
            do {
                let base = try await scannerBase()
                let pages = try await ESCL.scan(base: base, feeder: Prefs.shared.scanFeeder, duplex: Prefs.shared.scanFeeder && Prefs.shared.scanDuplex)
                let url = try Self.newScanURL()
                try writeScanPDF(pages, to: url)
                shelf.add([url])
                status = "PDF in der Ablage: \(url.lastPathComponent) (\(pages.count) Seite\(pages.count == 1 ? "" : "n"))"
            } catch {
                status = error.localizedDescription
            }
        }
    }

    /// Adresse aus den Einstellungen, sonst der gewählte (oder der erste gefundene) Bonjour-Scanner.
    private func scannerBase() async throws -> URL {
        let manual = Prefs.shared.scanHost.trimmingCharacters(in: .whitespaces)
        if !manual.isEmpty {
            let s = manual.contains("://") ? manual : "http://\(manual)/eSCL"
            guard let u = URL(string: s) else { throw JobError("Scanner-Adresse ist ungültig: \(manual)") }
            return u
        }
        if services.isEmpty { startDiscovery(); try await Task.sleep(nanoseconds: 3_000_000_000) }
        let name = Prefs.shared.scanName.isEmpty ? services.keys.sorted().first : Prefs.shared.scanName
        guard let name, let service = services[name] else {
            throw JobError("Kein Scanner gefunden. Einstellungen → Scan: Scanner wählen oder Adresse eintragen.")
        }
        let r = Resolver()
        guard let base = await withCheckedContinuation({ (c: CheckedContinuation<URL?, Never>) in r.resolve(service) { c.resume(returning: $0) } }) else {
            throw JobError("Scanner „\(name)“ antwortet nicht")
        }
        return base
    }

    private static func newScanURL() throws -> URL {
        let dir = ShelfStore.ownDir
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        return dir.appendingPathComponent("Scan \(f.string(from: Date())).pdf")
    }
}

/// Löst einen Bonjour-Dienst in eine eSCL-Adresse auf (Host, Port, Pfad aus dem TXT-Eintrag „rs“).
private final class Resolver: NSObject, NetServiceDelegate {
    private var done: ((URL?) -> Void)?
    private var keep: Resolver?

    func resolve(_ s: NetService, _ done: @escaping (URL?) -> Void) {
        self.done = done
        keep = self
        s.delegate = self
        s.resolve(withTimeout: 5)
    }

    func netServiceDidResolveAddress(_ s: NetService) {
        let txt = s.txtRecordData().map { NetService.dictionary(fromTXTRecord: $0) } ?? [:]
        let path = txt["rs"].flatMap { String(data: $0, encoding: .utf8) } ?? "eSCL"
        var host = s.hostName ?? ""
        if host.hasSuffix(".") { host.removeLast() }
        finish(URL(string: "http://\(host):\(s.port)/\(path)"))
    }

    func netService(_ s: NetService, didNotResolve errorDict: [String: NSNumber]) { finish(nil) }

    private func finish(_ url: URL?) {
        done?(url)
        done = nil
        keep = nil
    }
}

struct ScanView: View {
    let shelf: ShelfStore
    @ObservedObject var prefs = Prefs.shared
    @ObservedObject var ctl = ScanController.shared

    var body: some View {
        VStack(spacing: 10) {
            Picker("Quelle", selection: $prefs.scanFeeder) {
                Text("Glas").tag(false)
                Text("Einzug").tag(true)
            }
            .pickerStyle(.segmented).labelsHidden().frame(maxWidth: 200)
            Picker("Seiten", selection: $prefs.scanDuplex) {
                Text("1-seitig").tag(false)
                Text("2-seitig").tag(true)
            }
            .pickerStyle(.segmented).labelsHidden().frame(maxWidth: 200)
            .disabled(!prefs.scanFeeder)
            Button { ctl.scan(into: shelf) } label: {
                Label(ctl.busy ? "Scanne …" : "Scan", systemImage: "scanner").frame(minWidth: 120)
            }
            .controlSize(.large)
            .disabled(ctl.busy)
            if !ctl.status.isEmpty {
                Text(ctl.status).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center).lineLimit(3)
            }
            Text("Das PDF landet in der Ablage. Von dort ziehst du es per Drag & Drop weg.")
                .font(.caption2).foregroundStyle(.tertiary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { ctl.startDiscovery() }
    }
}

struct ScanSettingsView: View {
    @ObservedObject var prefs = Prefs.shared
    @ObservedObject var ctl = ScanController.shared

    var body: some View {
        Picker("Scanner", selection: $prefs.scanName) {
            Text("Automatisch (erster gefundener)").tag("")
            ForEach(ctl.found, id: \.self) { Text($0).tag($0) }
        }
        .onAppear { ctl.startDiscovery() }
        TextField("Adresse (optional)", text: $prefs.scanHost, prompt: Text("scanner.local oder IP-Adresse"))
        Text("Nur nötig, wenn Bonjour den Scanner nicht findet. Die Namen siehst du im Terminal mit dns-sd -B _uscan._tcp local.")
            .font(.caption).foregroundStyle(.secondary)
    }
}
