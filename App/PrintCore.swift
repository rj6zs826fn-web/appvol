// Druck über CUPS (lp/lpstat). Nur Foundation, damit tests/ScanPrintTest.swift ohne Oberfläche läuft.
// Drucker stehen in macOS (Systemeinstellungen → Drucker & Scanner); AppVol fragt sie nur ab.

import Foundation

enum Lp {
    /// Argumente für `lp`: Ziel, je Wort der Optionen ein `-o` (z. B. „media=A4 sides=two-sided-long-edge“), dann die Dateien.
    /// `copies` > 1 setzt `-n`; bei 1 (Standard) bleibt es weg.
    static func arguments(printer: String, options: String, files: [String], copies: Int = 1) -> [String] {
        var args = ["-d", printer]
        for o in options.split(whereSeparator: \.isWhitespace) { args += ["-o", String(o)] }
        if copies > 1 { args += ["-n", String(copies)] }
        return args + files
    }

    /// Wert von `key` in den gespeicherten Optionen, "" = Standard des Druckers.
    static func value(_ key: String, in options: String) -> String {
        options.split(whereSeparator: \.isWhitespace).last { $0.hasPrefix(key + "=") }.map { String($0.dropFirst(key.count + 1)) } ?? ""
    }

    /// Setzt `key` (leerer Wert entfernt ihn), andere Optionen bleiben.
    static func setting(_ key: String, to value: String, in options: String) -> String {
        var o = options.split(whereSeparator: \.isWhitespace).map(String.init).filter { !$0.hasPrefix(key + "=") }
        if !value.isEmpty { o.append("\(key)=\(value)") }
        return o.joined(separator: " ")
    }

    /// Namen aller Warteschlangen aus `lpstat -e` (eine Zeile je Drucker, sprachunabhängig).
    static func printers(lpstatE output: String) -> [String] {
        output.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Standarddrucker aus `lpstat -d`: „system default destination: X“ bzw. „System-Standardzielort: X“.
    static func defaultPrinter(lpstatD output: String) -> String? {
        guard let line = output.split(whereSeparator: \.isNewline).first, let colon = line.lastIndex(of: ":") else { return nil }
        let name = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? nil : name
    }

    /// Führt lp aus und liefert dessen Meldung („request id is …“). Fehlerhafter Exit wird als Fehler gemeldet.
    static func run(_ args: [String]) throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/lp")
        p.arguments = args
        let out = Pipe()
        p.standardOutput = out
        p.standardError = out
        try p.run()
        let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw JobError(text.isEmpty ? "lp: Fehler \(p.terminationStatus)" : text.trimmingCharacters(in: .whitespacesAndNewlines)) }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Ausgabe eines lpstat-Aufrufs (für Auswahllisten und Standard), leer bei Fehler.
    static func lpstat(_ flag: String) -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/lpstat")
        p.arguments = [flag]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = Pipe()
        guard (try? p.run()) != nil else { return "" }
        let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        p.waitUntilExit()
        return text
    }
}
