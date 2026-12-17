// Selftest der Voice-Agent-Statusdatei (Parser). Läuft in build.sh.

import Foundation

@main
enum VoiceAgentTest {
    static func check(_ ok: Bool, _ what: String) {
        if !ok { print("FEHLER: \(what)"); exit(1) }
    }

    static func main() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        func p(_ json: String, alive: Bool = true) -> VoiceStatus {
            VoiceStatus.parse(Data(json.utf8), now: now, alive: { _ in alive })
        }
        let ok = #"{"state":"handelt","heard":"öffne Mail","step":"ax_press AXButton ‚Neu‘","said":"Erledigt.","ts":999990,"pid":42}"#
        let s = p(ok)
        check(s.running && s.state == "handelt" && s.heard == "öffne Mail" && s.said == "Erledigt." && s.step.hasPrefix("ax_press"), "Felder gelesen")
        check(!p(ok, alive: false).running, "PID tot = läuft nicht")
        check(!p(ok.replacingOccurrences(of: "999990", with: "1")).running, "alte Datei = läuft nicht")
        check(!VoiceStatus.parse(nil).running && !p("kein json").running, "fehlende/kaputte Datei = läuft nicht")
        check(p(#"{"state":"bestätigung","ts":999990,"pid":1}"#).label == "wartet auf Bestätigung", "Beschriftung")
        print("voice selftest ok")
    }
}
