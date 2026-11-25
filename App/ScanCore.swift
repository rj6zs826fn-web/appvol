// Scan über eSCL (AirScan) im Heimnetz: Seiten kommen als JPEG, daraus wird ein PDF.
// Nur Foundation/ImageIO/CoreGraphics, damit tests/ScanPrintTest.swift ohne Oberfläche läuft.
// Adresse und Dienst kommen von außen (Bonjour oder Einstellung), hier steht keine feste IP.

import CoreGraphics
import Foundation
import ImageIO

struct JobError: Error, LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

enum ESCL {
    /// Größe der Vorlagenglasplatte in 1/300 Zoll aus ScannerCapabilities (`MaxWidth`/`MaxHeight`); Letter, wenn nichts gefunden wird.
    static func platenSize(capabilities xml: String) -> (width: Int, height: Int) {
        func first(_ tag: String) -> Int? {
            guard let re = try? NSRegularExpression(pattern: "<(?:[A-Za-z]+:)?\(tag)>(\\d+)</"),
                  let m = re.firstMatch(in: xml, range: NSRange(xml.startIndex..., in: xml)),
                  let r = Range(m.range(at: 1), in: xml) else { return nil }
            return Int(xml[r])
        }
        return (first("MaxWidth") ?? 2550, first("MaxHeight") ?? 3300)
    }

    /// Prüft, ob der Scanner die gewünschte Quelle (Vorlageneinzug) und Duplex kann. Gibt eine Meldung zurück oder nil.
    /// shortcut: Erkennung über Textsuche in ScannerCapabilities („Adf“, „AdfDuplex“), nicht über das volle Schema; bei Fehlalarm am Gerät prüfen.
    static func unsupported(capabilities xml: String, feeder: Bool, duplex: Bool) -> String? {
        if feeder && !xml.contains("Adf") { return "Dieser Scanner hat keinen Vorlageneinzug – wähle „Glas“" }
        if duplex && !xml.contains("AdfDuplex") { return "Dieser Scanner zieht nicht beidseitig ein – wähle „einseitig“" }
        return nil
    }

    static func scanSettings(width: Int, height: Int, dpi: Int = 300, feeder: Bool = false, duplex: Bool = false) -> String {
        // Duplex-Element nach eSCL-Schema noch nicht am Gerät geprüft: bitte bei erstem Einzug-Test gegen den Scanner verifizieren.
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <scan:ScanSettings xmlns:scan="http://schemas.hp.com/imaging/escl/2011/05/03" xmlns:pwg="http://www.pwg.org/schemas/2010/12/sm">
          <pwg:Version>2.0</pwg:Version>
          <scan:Intent>Document</scan:Intent>
          <pwg:ScanRegions><pwg:ScanRegion>
            <pwg:ContentRegionUnits>escl:ThreeHundredthsOfInches</pwg:ContentRegionUnits>
            <pwg:XOffset>0</pwg:XOffset><pwg:YOffset>0</pwg:YOffset>
            <pwg:Width>\(width)</pwg:Width><pwg:Height>\(height)</pwg:Height>
          </pwg:ScanRegion></pwg:ScanRegions>
          <pwg:InputSource>\(feeder ? "Feeder" : "Platen")</pwg:InputSource>
          \(duplex ? "<scan:Duplex>true</scan:Duplex>" : "")
          <scan:ColorMode>RGB24</scan:ColorMode>
          <scan:XResolution>\(dpi)</scan:XResolution><scan:YResolution>\(dpi)</scan:YResolution>
          <pwg:DocumentFormat>image/jpeg</pwg:DocumentFormat>
        </scan:ScanSettings>
        """
    }

    /// Scannt eine Vorlage. `base` ist der eSCL-Pfad des Scanners, z. B. http://<host>/eSCL.
    static func scan(base: URL, feeder: Bool = false, duplex: Bool = false) async throws -> [Data] {
        let caps = try await send(URLRequest(url: base.appendingPathComponent("ScannerCapabilities")), ok: [200])
        let capXML = String(decoding: caps.body, as: UTF8.self)
        if let msg = unsupported(capabilities: capXML, feeder: feeder, duplex: duplex) { throw JobError(msg) }
        let (w, h) = platenSize(capabilities: capXML)

        var post = URLRequest(url: base.appendingPathComponent("ScanJobs"))
        post.httpMethod = "POST"
        post.setValue("text/xml", forHTTPHeaderField: "Content-Type")
        post.httpBody = scanSettings(width: w, height: h, feeder: feeder, duplex: duplex).data(using: .utf8)
        let created = try await send(post, ok: [201])
        guard let loc = created.response.value(forHTTPHeaderField: "Location"),
              let job = URL(string: loc, relativeTo: base) else { throw JobError("Scanner hat keinen Auftrag angelegt") }

        var pages: [Data] = []
        do {
            for _ in 0..<50 {
                let r = try await send(URLRequest(url: job.appendingPathComponent("NextDocument")), ok: [200, 404, 503])
                if r.response.statusCode == 200 { pages.append(r.body); continue }
                if r.response.statusCode == 503 { try await Task.sleep(nanoseconds: 1_000_000_000); continue }
                break  // 404: keine Seiten mehr
            }
        } catch {
            await cancel(job)
            throw error
        }
        await cancel(job)
        if pages.isEmpty { throw JobError("Keine Seite gescannt – Scanner bereit? Vorlage aufgelegt?") }
        return pages
    }

    private static func cancel(_ job: URL) async {
        var del = URLRequest(url: job)
        del.httpMethod = "DELETE"
        _ = try? await URLSession.shared.data(for: del)
    }

    private static func send(_ req: URLRequest, ok: Set<Int>) async throws -> (body: Data, response: HTTPURLResponse) {
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw JobError("Keine HTTP-Antwort vom Scanner") }
        guard ok.contains(http.statusCode) else { throw JobError("Scanner antwortet mit HTTP \(http.statusCode)") }
        return (data, http)
    }
}

/// Schreibt die JPEG-Seiten als PDF (300 dpi → Seitengröße in Punkt). Gibt eine Fehlermeldung zurück, nie still.
func writeScanPDF(_ jpegs: [Data], to url: URL) throws {
    guard let ctx = CGContext(url as CFURL, mediaBox: nil, nil) else { throw JobError("PDF kann nicht geschrieben werden") }
    for data in jpegs {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { throw JobError("Gescannte Seite ist kein lesbares Bild") }
        var box = CGRect(x: 0, y: 0, width: CGFloat(img.width) * 72 / 300, height: CGFloat(img.height) * 72 / 300)
        ctx.beginPage(mediaBox: &box)
        ctx.draw(img, in: box)
        ctx.endPage()
    }
    ctx.closePDF()
}
