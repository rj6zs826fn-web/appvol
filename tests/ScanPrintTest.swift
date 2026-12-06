// Selftest für Scan (eSCL-Antwort, PDF) und Druck (lp-Argumente, lpstat-Ausgabe).
// Läuft in build.sh: swiftc -parse-as-library App/ScanCore.swift App/PrintCore.swift tests/ScanPrintTest.swift

import CoreGraphics
import Foundation
import ImageIO

@main
enum ScanPrintTest {
    static func check(_ ok: Bool, _ what: String) {
        if !ok { print("FEHLER: \(what)"); exit(1) }
    }

    static func main() throws {
        // lp: Ziel, Optionen je als -o, Datei; Leerzeichen in Optionen trennen, nie in Dateinamen
        check(Lp.arguments(printer: "Queue-A", options: " media=A4  sides=two-sided-long-edge ", files: ["/a b.pdf"])
              == ["-d", "Queue-A", "-o", "media=A4", "-o", "sides=two-sided-long-edge", "/a b.pdf"], "lp-Argumente mit Optionen")
        check(Lp.arguments(printer: "X", options: "", files: ["/f.pdf"]) == ["-d", "X", "/f.pdf"], "lp-Argumente ohne Optionen")
        // Kopien: -n nur bei mehr als einer Kopie
        check(Lp.arguments(printer: "X", options: "", files: ["/f.pdf"], copies: 3) == ["-d", "X", "-n", "3", "/f.pdf"], "lp-Argumente mit Kopien")
        check(Lp.arguments(printer: "X", options: "", files: ["/f.pdf"], copies: 1) == ["-d", "X", "/f.pdf"], "eine Kopie ohne -n")

        // Auswahlmenüs: Option setzen, ersetzen, auf Standard zurück; Fremdes bleibt
        let two = Lp.setting("sides", to: "two-sided-long-edge", in: "media=A4 sides=one-sided")
        check(two == "media=A4 sides=two-sided-long-edge" && Lp.value("sides", in: two) == "two-sided-long-edge", "Option ersetzen")
        check(Lp.setting("sides", to: "", in: two) == "media=A4" && Lp.value("sides", in: "media=A4") == "", "Option auf Standard")

        // lpstat: Warteschlangen (-e) und Standard (-d), deutsch und englisch
        check(Lp.printers(lpstatE: "Queue-A\nQueue-B\n\n") == ["Queue-A", "Queue-B"], "lpstat -e")
        check(Lp.defaultPrinter(lpstatD: "System-Standardzielort: Queue-A\n") == "Queue-A", "Standard deutsch")
        check(Lp.defaultPrinter(lpstatD: "system default destination: Queue-A\n") == "Queue-A", "Standard englisch")
        check(Lp.defaultPrinter(lpstatD: "no system default destination\n") == nil, "kein Standard")

        // eSCL: Plattengröße aus ScannerCapabilities, sonst Letter bei 300 dpi
        let caps = "<scan:ScannerCapabilities><scan:Platen><scan:PlatenInputCaps><pwg:MaxWidth>2550</pwg:MaxWidth><pwg:MaxHeight>3508</pwg:MaxHeight></scan:PlatenInputCaps></scan:Platen></scan:ScannerCapabilities>"
        check(ESCL.platenSize(capabilities: caps) == (2550, 3508), "Plattengröße aus Capabilities")
        check(ESCL.platenSize(capabilities: "kaputt").width == 2550, "Fallback Plattengröße")
        let settings = ESCL.scanSettings(width: 2550, height: 3508)
        check(settings.contains("<pwg:Width>2550</pwg:Width>") && settings.contains("<pwg:DocumentFormat>image/jpeg</pwg:DocumentFormat>"), "ScanSettings-XML")
        // Quelle und Seiten: Glas ohne Duplex, Einzug und beidseitig
        check(settings.contains("<pwg:InputSource>Platen</pwg:InputSource>") && !settings.contains("Duplex"), "Glas, einseitig")
        let feeder = ESCL.scanSettings(width: 2550, height: 3508, feeder: true, duplex: true)
        check(feeder.contains("<pwg:InputSource>Feeder</pwg:InputSource>") && feeder.contains("<scan:Duplex>true</scan:Duplex>"), "Einzug, beidseitig")
        // Scanner ohne Einzug / ohne Duplex wird vor dem Auftrag abgelehnt
        let glasOnly = "<scan:ScannerCapabilities><scan:Platen></scan:Platen></scan:ScannerCapabilities>"
        check(ESCL.unsupported(capabilities: glasOnly, feeder: true, duplex: false) != nil, "Einzug fehlt")
        check(ESCL.unsupported(capabilities: glasOnly, feeder: false, duplex: false) == nil, "Glas immer ok")
        let simplexFeeder = glasOnly.replacingOccurrences(of: "</scan:ScannerCapabilities>", with: "<scan:AdfSimplexInputCaps/></scan:ScannerCapabilities>")
        check(ESCL.unsupported(capabilities: simplexFeeder, feeder: true, duplex: false) == nil, "Einzug einseitig ok")
        check(ESCL.unsupported(capabilities: simplexFeeder, feeder: true, duplex: true) != nil, "Duplex fehlt")

        // PDF aus zwei JPEG-Seiten
        let cs = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(data: nil, width: 30, height: 40, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 30, height: 40))
        let img = ctx.makeImage()!
        let jpeg = NSMutableData()
        let dest = CGImageDestinationCreateWithData(jpeg, "public.jpeg" as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, img, nil)
        check(CGImageDestinationFinalize(dest), "JPEG erzeugen")
        let out = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("appvol-test-\(UUID().uuidString).pdf")
        try writeScanPDF([jpeg as Data, jpeg as Data], to: out)
        check(try Data(contentsOf: out).prefix(4) == Data("%PDF".utf8), "PDF-Kopf")
        check(CGPDFDocument(out as CFURL)?.numberOfPages == 2, "PDF hat zwei Seiten")
        try? FileManager.default.removeItem(at: out)
        print("scan/print selftest ok")
    }
}
