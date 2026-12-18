# appvol

🇩🇪 [Deutsch](#deutsch) · 🇬🇧 [English](#english)

---

## Deutsch

Lautstärke einzelner Apps auf macOS regeln, z. B. einen Anruf leiser stellen, ohne den Rest leiser zu machen.
Ein kleines Kommandozeilen-Tool (eine Swift-Datei), ohne Treiber und ohne Kernel-Erweiterung.

### Voraussetzungen
- macOS 14.4 oder neuer
- Xcode oder die Command Line Tools (`swiftc`)

### Bauen
```sh
./build.sh
```
Das baut das Kommandozeilen-Tool `appvol` und die Notch-App `AppVol.app` (mit Icon aus `App/AppIcon.png`).
Damit AppVol im Launchpad erscheint, kopiere die App nach `/Applications`: `cp -R AppVol.app /Applications/`.

### Notch-App
```sh
open AppVol.app
```
Fährst du mit der Maus an die Notch, klappt ein Panel auf. Ohne Notch erscheint oben in der Mitte eine schwarze Pseudo-Notch. Dasselbe Panel gibt es auch über das Symbol in der Menüleiste.
- **Lautstärke:** oben die Gesamtlautstärke, darunter ein Regler für jede App, die gerade Ton abspielt (0–300 %). Über 100 % wird die App lauter als normal, die Zahl wird dann orange. Bei 100 % rastet der Regler ein und der Tap wird wieder entfernt.
- **Ausgabegerät:** oben im Lautstärke-Tab eine Auswahl aller Ausgabegeräte (Lautsprecher, Kopfhörer, AirPods, Monitor …). Wechselt das Gerät, ob per Auswahl oder weil du AirPods verbindest, legt AppVol die geänderten App-Lautstärken auf dem neuen Gerät neu an.
- **Musik:** Titel, Interpret und Cover dessen, was gerade läuft (Musik, Spotify, Browser, Podcasts …), mit Play/Pause, Vor und Zurück. Keine Einrichtung nötig, Details unten.
- **Claude:** Status aller Claude-Code-Sitzungen (arbeitet / Rückfrage / fertig). Neben der Notch zeigen ein Symbol und eine Zahl, wie viele Sitzungen aktiv sind. Wird eine Sitzung fertig oder braucht sie dich, klappt die Notch für 6 Sekunden von selbst auf. Ein Klick springt direkt in den passenden Chat der Claude-App (`claude://code/continue?session=…`). Voraussetzung sind die Hooks unten. Optional: Freigaben direkt in der Notch und Anzeige der Claude-Limits.
- **Ablage:** Dateien auf die Notch ziehen, später wieder herausziehen. Rechtsklick zeigt die Datei im Finder oder entfernt sie aus der Ablage. Die Ablage wird standardmäßig beim Systemneustart geleert, alternativ nach einem einstellbaren Intervall (Einstellungen). Gelöscht werden nur Einträge und von AppVol selbst erzeugte Dateien, nie deine Originale.
- **Home Assistant:** gewählte Geräte und Sensoren deines Home Assistant als Kacheln, optional bis zu 2 Sensorwerte neben der Notch. Standardmäßig aus, Einrichtung unten.
- **Ladeleistung:** Beim Laden stehen neben der Notch ein Blitz und die Leistung in Watt (z. B. „61 W“), gelesen aus den Akkudaten des Macs. Keine Einrichtung nötig, standardmäßig an, abschaltbar unter Einstellungen → Funktionen. Sie steht auch neben der Claude-Anzeige und verdrängt beim Laden die Home-Assistant-Werte neben der Notch. Macs ohne diese Leistungsdaten (Intel, Desktop-Macs) zeigen nichts.
- **Transkript** (standardmäßig aus): Video oder Audio auf die Notch ziehen, während der Tab Transkript offen ist. Das Transkript entsteht lokal, landet als `.txt` in der Ablage und auf Wunsch in der Zwischenablage. Einrichtung siehe unten.
- **Voice-Agent** (standardmäßig an, sobald der Agent einmal lief): zeigt, was der Sprach-Agent (Repo `voice-agent`) gerade tut: farbiger Punkt (hört grün, denkt blau, handelt orange, Bestätigung gelb, gestoppt rot), zuletzt Verstandenes, letzter Schritt, letzte Antwort. Knöpfe **Anruf** und **Stopp** legen die Dateien `TOGGLE` und `STOP` in `~/Library/Application Support/voice-agent/` an. Gelesen wird `status.json` dort, nur solange der Tab offen ist. Läuft der Agent nicht, steht „Voice-Agent läuft nicht.“
- **MCP-Zeitschalter** (Safari, Mail, Kalender, Kontakte; standardmäßig aus): lokalen MCP-Servern für 30 oder 60 Minuten oder dauerhaft (solange der Mac entsperrt ist) Zugriff geben, Einrichtung unten.
- **Einstellungen:** Zahnrad im Panel oder Menüleisten-Symbol. Jede Funktion lässt sich einzeln ein- und ausschalten.

Vorschau ohne Maus, zum Beispiel für Screenshots:
```sh
APPVOL_PREVIEW=volume ./AppVol.app/Contents/MacOS/AppVol   # volume | media | claude | shelf | transcribe | safari | mail | calendar | contacts | homeassistant
```

### MCP-Zeitschalter einrichten
Für lokale MCP-Server, die nur arbeiten sollen, solange du sie einschaltest. Passend dazu gibt es vier fertige Server: [Safari-MCP](https://github.com/rj6zs826fn-web/safari-mcp), [Mail-MCP](https://github.com/rj6zs826fn-web/mail-mcp), [Kalender-MCP](https://github.com/rj6zs826fn-web/calendar-mcp) und [Kontakte-MCP](https://github.com/rj6zs826fn-web/contacts-mcp). Sie laufen auch ohne AppVol (per `python3 server.py on 30`). Jede Funktion ist einzeln schaltbar; alle eingeschalteten stehen zusammen im Tab **MCP**.
1. Den Server in einen Ordner legen, sodass dort seine `server.py` liegt, z. B. `git clone https://github.com/rj6zs826fn-web/mail-mcp.git ~/mcp/mail`. Die Einstellungen verlinken das passende Repo.
2. Einstellungen → Funktionen → z. B. **Mail-MCP** einschalten.
3. Darunter den Ordner wählen. Leer = Schalter ohne Wirkung.

„30 Min“/„60 Min“ schreiben `<Ordner>/.enabled_until` (Unix-Zeit, nur für dich lesbar). „Dauerhaft“ schreibt `inf`: Der Server ist dann an, solange der Mac entsperrt ist, und pausiert bei gesperrtem Bildschirm. Solange mindestens ein MCP an ist (30/60 Min oder „Dauerhaft“), verhindert AppVol das automatische Sperren (kein Bildschirmschoner, Bildschirm bleibt an, wie bei Videowiedergabe). Manuelles Sperren und Deckel zu wirken weiter. Abschaltbar in den Einstellungen jedes MCP: „Mac nicht automatisch sperren …“. „Aus“ setzt sie auf 0 und ruft `python3 -I server.py off` auf (der Safari-MCP schließt dabei auch Claudes eigenes Safari-Fenster). Ohne `server.py` im Ordner ist der Zugriff trotzdem aus. Eigene Server passen dazu, wenn sie vor jedem Zugriff `.enabled_until` prüfen und `server.py on <Minuten> | off | status` verstehen.

### Claude-Status einrichten
Einstellungen → Funktionen → **Claude** einschalten → **„Claude-Status einrichten“**. Der Knopf
1. kopiert `claude-status-hook.py` aus der App nach `~/Library/Application Support/AppVol/`,
2. legt eine Sicherungskopie von `~/.claude/settings.json` an (`settings.json.appvol-<Datum>.bak`),
3. trägt den Hook für `UserPromptSubmit`, `PostToolUse` (matcher `*`), `Notification`, `Stop` und `SessionEnd` ein (`async: true`, `timeout: 5`), dazu `PermissionRequest` für die Freigaben (siehe unten),
4. schreibt die Datei atomar. Deine anderen Einstellungen und fremden Hooks bleiben erhalten, nichts wird doppelt eingetragen.

**„Entfernen“** löscht nur die Einträge, die `claude-status-hook.py` aufrufen. Ältere, von Hand eingetragene Einträge mit diesem Skript (anderer Pfad) werden beim Einrichten ersetzt. Die Änderungen gelten für neu gestartete Claude-Sitzungen.

Von Hand geht es auch, ein Eintrag sieht so aus:
```json
{ "type": "command", "command": "python3 -I \"$HOME/Library/Application Support/AppVol/claude-status-hook.py\"", "timeout": 5, "async": true }
```
Titel und Direktlink liest AppVol aus den Sitzungsdateien der Claude-Desktop-App. Das ist ein internes Format: Ändert es sich, fehlen nur Titel und Direktlink, der Status funktioniert weiter.

### Home Assistant einrichten
1. **Token erstellen:** In Home Assistant unten links auf deinen Namen (Profil) klicken, Reiter **Sicherheit**, ganz unten **Langlebige Zugangstoken** → **Token erstellen**. Einen Namen vergeben (z. B. „AppVol“) und den Token kopieren. Er wird nur einmal angezeigt.
2. **Einschalten:** AppVol → Einstellungen → Funktionen → **Home Assistant** einschalten.
3. **Adresse eintragen,** so wie du Home Assistant im Browser öffnest, z. B. `http://homeassistant.local:8123` oder `https://ha.example.org`.
4. **Token einfügen** und **Verbindung testen** drücken. Der Token landet im macOS-Schlüsselbund (Eintrag „AppVol Home Assistant“), nicht in Einstellungsdateien. Fragt macOS nach dem Schlüsselbund-Zugriff, „Immer erlauben“ wählen. Nach jedem Neubauen (`./build.sh`) kann diese Frage einmal wiederkommen, weil die App nur ad hoc signiert ist.
5. **Entitäten wählen:** Nach erfolgreicher Verbindung erscheint die Liste aller Entitäten mit Suchfeld. Haken bei **Panel** zeigt die Entität als Kachel. Haken bei **Notch** zeigt einen Sensorwert neben der Notch (höchstens 2, z. B. PV-Leistung). Ohne Notch-Haken bleibt die Notch unverändert. Laufen Claude-Sitzungen, hat deren Anzeige Vorrang.

Unterstützte Typen:
| Typ | Anzeige im Panel |
|---|---|
| `sensor`, `binary_sensor` und alles andere | Wert mit Einheit |
| `switch`, `light`, `input_boolean`, `fan` | Schalter (umschalten) |
| `cover` | Öffnen / Stopp / Schließen |
| `scene`, `script` | Knopf „Ausführen“ |

AppVol fragt die Werte alle 7 Sekunden per REST-API ab (`GET /api/states`), nur solange die Funktion eingeschaltet ist, und spricht ausschließlich die eingetragene Adresse an (Weiterleitungen werden nicht befolgt). Fehler wie „nicht erreichbar“ oder „Token ungültig“ stehen im Panel und in den Einstellungen. `http` ist nur im Heimnetz möglich (`.local`-Namen und IP-Adressen); von unterwegs `https` verwenden. Beim ersten Zugriff fragt macOS eventuell nach der Freigabe für das **lokale Netzwerk**.

**Abschalten:** Einstellungen → Funktionen → Home Assistant ausschalten. Dann gibt es keine Abfragen mehr. Um den Token ganz zu entfernen, vorher in den Einstellungen **Entfernen** drücken oder in Home Assistant unter Profil → Sicherheit den Token löschen.
### Transkript einrichten
1. Werkzeuge installieren: `brew install ffmpeg whisper-cpp`
2. Einstellungen → Funktionen → **Transkript** einschalten. Dort steht, ob `ffmpeg` und `whisper-cli` gefunden wurden (gesucht wird in `/opt/homebrew/bin`, `/usr/local/bin` und im PATH).
3. Modell wählen und **Laden** drücken: base (≈ 150 MB, schnell), small (≈ 490 MB) oder large-v3-turbo (≈ 570 MB, beste Qualität). Der Download kommt direkt von Hugging Face (`ggerganov/whisper.cpp`) nach `~/Library/Application Support/AppVol/models/` und wird per SHA-256 geprüft. Hast du schon eine `ggml-*.bin`, wähle sie mit **Datei wählen …**.
4. Sprache wählen (Automatisch erkennt sie selbst).

Ablauf: `ffmpeg` macht aus der Datei ein 16-kHz-Mono-WAV, `whisper-cli` schreibt den Text. Fortschritt und **Abbrechen** stehen im Tab, wenn es fertig ist, klappt die Notch kurz auf. Das Transkript liegt in `~/Library/Application Support/AppVol/Shelf/` und wird mit der Ablage gelöscht. Andere Dateien landen wie gewohnt in der Ablage.

Test ohne Oberfläche (nutzt das Modell aus den Einstellungen):
```sh
APPVOL_TRANSCRIBE=datei.mp4 ./AppVol.app/Contents/MacOS/AppVol                               # druckt Text und Dauer
APPVOL_TRANSCRIBE=datei.mp4 APPVOL_TRANSCRIBE_CANCEL=2 ./AppVol.app/Contents/MacOS/AppVol    # Abbruch nach 2 s
```
### Musiksteuerung
Seit macOS 15.4 lässt Apple fremde Apps nicht mehr an das private MediaRemote-Framework, das weiß, was gerade läuft. AppVol nutzt dafür den quelloffenen [MediaRemoteAdapter](https://github.com/ungive/mediaremote-adapter) von Jonas van den Berg (BSD-3-Clause, mit MIT verträglich):
- Ein kleines Framework wird in das von Apple berechtigte `/usr/bin/perl` geladen und meldet Änderungen als JSON-Zeilen; Befehle (Play/Pause, Vor, Zurück) gehen denselben Weg.
- Der Quellcode liegt unverändert in `vendor/mediaremote-adapter/` (Commit `6571499`, 20.11.2026, getestet mit macOS 27.2). `build.sh` baut daraus mit `clang` das Framework und legt es mit dem Perl-Skript und der Lizenz ins App-Bundle. Es wird keine fertige Binärdatei aus dem Netz geladen.
- Keine Freigabe nötig, deshalb ist die Funktion standardmäßig an.

Grenze: Das ist ein Umweg um eine Sperre von Apple. Schließt ein macOS-Update ihn, zeigt der Musik-Tab einen Hinweis statt der Wiedergabe. Dann hilft meist eine neuere Version des Adapters (Ordner in `vendor/` ersetzen, neu bauen) oder die Funktion in den Einstellungen abschalten.
#### Freigaben in der Notch (Schalter, standardmäßig aus)
Fragt Claude, ob es ein Werkzeug benutzen darf (z. B. einen Befehl ausführen), klappt die Notch mit **Erlauben** / **Ablehnen** auf.
- Grundlage ist der offizielle `PermissionRequest`-Hook von Claude Code. Laut Doku läuft er überall, wo Claude Code läuft, auch in der Desktop-App. Dort gilt die Antwort, die zuerst kommt: Notch oder Claudes eigener Dialog.
- Ablauf: Der Hook legt die Anfrage (Werkzeug, Kurzbeschreibung, Ordner) mit einer zufälligen ID in `~/Library/Application Support/AppVol/claude/permissions/` ab und wartet höchstens 60 s auf die Antwortdatei der App. Kommt keine, gibt er nichts zurück, und Claude fragt wie gewohnt. Im Terminal erscheint der Dialog dann erst nach dieser Wartezeit.
- Der Hook wartet nur, solange AppVol läuft und der Schalter an ist (AppVol erneuert dafür alle paar Sekunden `permissions/.alive`). Sonst kehrt er sofort zurück.
- Sicherheit: Es wird nie automatisch erlaubt, nur auf deinen Klick, und nur einmal. Dauerhafte Regeln (`updatedPermissions`) werden nie gesetzt. Der Ordner hat die Rechte 700, Antwortdateien 600. Der Hook nimmt eine Antwort nur an, wenn sie dir gehört, für niemanden sonst lesbar ist, keine Verknüpfung ist und die passende Anfrage-ID enthält.

#### Nutzung anzeigen (Schalter, standardmäßig aus)
Zeigt im Claude-Tab z. B. „5-h-Limit 42 %  7-Tage-Limit 12 %“ (ab 70 % orange, ab 90 % rot).
- Quelle sind die offiziell dokumentierten Felder `rate_limits.five_hour` und `rate_limits.seven_day`, die Claude Code einem **statusLine**-Befehl übergibt. Es werden keine inoffiziellen Schnittstellen und keine Zugangsdaten aus dem Schlüsselbund benutzt.
- Einrichten per Knopf **„statusLine einrichten“** (unter dem Schalter). Hast du schon eine eigene `statusLine`, bricht AppVol mit einem Hinweis ab und überschreibt sie nicht. Du kannst dann in deinem eigenen Skript die Eingabe zusätzlich an `python3 -I "$HOME/Library/Application Support/AppVol/claude-status-hook.py" statusline` weiterreichen.
- Grenzen: Die Werte gibt es nur für Pro-, Max- und Ultra-Abos und erst nach der ersten Antwort einer Sitzung. Die statusLine läuft in Claude Code im Terminal. Ob die Desktop-App sie ausführt, ist nicht dokumentiert. Die Anzeige verschwindet, wenn das Zeitfenster abgelaufen ist.

#### Testen ohne echte Einstellungen
```sh
APPVOL_CLAUDE_SETTINGS=/tmp/test/settings.json   # andere settings.json für die Knöpfe
APPVOL_CLAUDE_DIR=/tmp/test/claude               # andere Status-, Freigabe- und Nutzungsdateien (App und Hook)
```
`./build.sh` führt die Selbsttests aus: `tests/ClaudeSetupTest.swift` (Zusammenführen mit fremden Hooks und anderen Schlüsseln, Entfernen, statusLine, Antwortdatei), `tests/test_hook.py` (Freigabe erlauben, ablehnen und ignorieren, statusLine) und `tests/ScanPrintTest.swift` (eSCL-Antwort, Scan-Einstellungen, PDF aus JPEG-Seiten, lp-Argumente, lpstat-Ausgabe).

### Scan und Drucken
Zwei Funktionen, jede einzeln unter Einstellungen → Funktionen (standardmäßig aus). Dazu gehört die Ablage: Dateien ziehst du von dort per Drag & Drop aus der Notch heraus (siehe „Ablage“).

#### Scan (Schalter „Scan“)
- Der Tab „Scan“ hat einen Knopf **Scan**. Er scannt über den Netzwerkscanner (eSCL/AirScan) und legt das Ergebnis als PDF in der Ablage ab (300 dpi, Farbe).
- **Quelle**: „Glas“ scannt eine Seite vom Vorlagenglas. „Einzug“ nimmt alle Seiten aus dem Vorlageneinzug (nur bei Scannern mit Einzug; sonst meldet AppVol das).
- **Seiten**: „2-seitig“ geht nur mit Einzug und nur, wenn der Scanner beidseitig einzieht. Glas ist immer einseitig.
- Der Scanner wird per Bonjour (`_uscan._tcp`) gefunden. Einstellungen → Scan: Scanner wählen oder „Automatisch“ lassen. Findet Bonjour ihn nicht (VPN, Gast-WLAN), trägst du unter „Adresse“ den Namen oder die IP ein (z. B. `scanner.local`). Den Bonjour-Namen siehst du im Terminal mit `dns-sd -B _uscan._tcp local.`
- Ein HP-Scanner mit eSCL/AirScan funktioniert ohne Herstellertreiber. Andere Geräte mit AirScan sollten auch gehen; getestet wurde mit einem HP-Multifunktionsgerät.
- Grenzen: Nur Vorlagenglas, eine Seite pro Scan (Einzugsautomat wird nicht genutzt). Während ein Scan läuft, ist der Knopf gesperrt.
- Scans liegen in `~/Library/Application Support/AppVol/Shelf`. Die Ablage leert sich standardmäßig beim Neustart und löscht dann auch diese Scans. Ziehe sie vorher heraus, wenn du sie behalten willst.

#### Drucken (Schalter „Drucken“)
- Ziehst du eine Datei auf die Notch, öffnet sich der Tab „Drucken“ mit der Druckauswahl. Mehrere Dateien gehen zusammen in einen Auftrag. **Drucken** schickt sie über `lp` an die gewählte Warteschlange.
- Drucker stehen in macOS (Systemeinstellungen → Drucker & Scanner) und werden von AppVol nur aufgelistet (`lpstat -e`). „Standard“ nimmt den Standarddrucker von macOS. In den Einstellungen wählst du einen festen.
- Unter dem Drucker wählst du **Papier** (A4, A5, A6, Letter), **Seiten** (einseitig oder beidseitig) und **Farbe** aus Menüs. „Standard“ lässt die Einstellung des Druckers. Was dein Drucker kann, zeigt `lpoptions -p <Warteschlange> -l`.
- Solange „Drucken“ an ist, öffnen Dateien auf der Notch die Druckauswahl und nicht die Ablage. Schaltest du „Drucken“ aus, bleibt die Ablage wie gewohnt.

#### Auf einem anderen Mac einrichten
1. Drucker in macOS hinzufügen (AirPrint/Bonjour). Scanner in macOS ist meist schon da, sobald der Drucker im Netz ist.
2. AppVol starten, Einstellungen → Funktionen → **Scan** und **Drucken** einschalten.
3. Beim ersten Suchen fragt macOS nach dem Zugriff auf das lokale Netz (Systemeinstellungen → Datenschutz & Sicherheit → Lokales Netzwerk). Erlauben, sonst findet AppVol keinen Scanner.
4. Scanner und Drucker aus den Listen wählen. Keine IP-Adresse ist im Programm fest eingetragen.

### Nutzung
```sh
./appvol list            # Audio-Prozesse, ▶ = spielt gerade Ton ab
./appvol zoom 40         # Zoom auf 40 %
./appvol zoom 150        # Zoom lauter: 150 % (bis 300 %)
./appvol system 30       # Gesamtlautstärke auf 30 %
./appvol avconferenced 30   # FaceTime- und iPhone-Anrufe auf 30 %
./appvol 12345 50        # per PID
```
- Während es läuft: Zahl eintippen und Enter drücken ändert die Lautstärke live.
- `Ctrl+C` beendet, danach ist der Originalton wieder normal.
- Der Name ist ein Teilstring der Bundle-ID. Passen mehrere Prozesse, werden alle geregelt.
- Ton aus Safari kommt von `com.apple.WebKit.GPU`, aus Chrome von `com.google.Chrome.helper`.

Beim ersten Start fragt macOS nach der Freigabe für **Audioaufnahme**.

### Funktionsweise
1. Ein privater **Process Tap** (`CATapDescription`, `mutedWhenTapped`) greift den Ton der Ziel-App ab und schaltet das Original stumm.
2. Ein privates **Aggregate-Device** aus Standard-Ausgang und Tap spielt den Ton mit der gewählten Lautstärke wieder ab.

### Grenzen
- Lauter als 100 %: Ein Limiter verhindert Übersteuern. Ist die Quelle schon voll ausgesteuert, wird sie dichter statt viel lauter.
- Kommandozeile: Wechselst du das Ausgabegerät, zum Beispiel weil du AirPods verbindest, musst du appvol neu starten. Die Notch-App zieht von selbst nach.
- Wird appvol hart beendet (`kill -9`), bleibt die App stumm, bis der Prozess endet. Ein normales `Ctrl+C` räumt sauber auf.

### Lizenz
MIT. Ausnahme: `vendor/mediaremote-adapter/` steht unter der BSD-3-Clause-Lizenz (siehe `vendor/mediaremote-adapter/LICENSE`, liegt auch im App-Bundle).

---

## English

*Note: AppVol's user interface is in German only. This section keeps the UI labels exactly as the app shows them, with a short English gloss in parentheses the first time each one appears. macOS labels are given in English as macOS shows them.*

Control the volume of individual apps on macOS, e.g. turn a call down without making everything else quieter.
A small command-line tool (a single Swift file), with no driver and no kernel extension.
Built on Core Audio process taps.

### Requirements
- macOS 14.4 or newer
- Xcode or the Command Line Tools (`swiftc`)

### Build
```sh
./build.sh
```
This builds the command-line tool `appvol` and the notch app `AppVol.app` (with its icon from `App/AppIcon.png`).
To make AppVol show up in Launchpad, copy the app to `/Applications`: `cp -R AppVol.app /Applications/`.

### Notch app
```sh
open AppVol.app
```
Move the mouse to the notch and a panel unfolds. Without a notch, a black pseudo-notch appears at the top center. The same panel is also available from the menu bar icon.
- **Volume (Lautstärke):** the overall volume at the top, below it a slider for every app that is currently playing sound (0–300 %). Above 100 % the app gets louder than normal and the number turns orange. At 100 % the slider snaps into place and the tap is removed again.
- **Output device (Ausgabegerät):** at the top of the volume tab, a selection of all output devices (speakers, headphones, AirPods, monitor …). When the device changes, whether through the selection or because you connect AirPods, AppVol re-creates the changed app volumes on the new device.
- **Music (Musik):** title, artist and cover of whatever is playing (Music, Spotify, browser, Podcasts …), with play/pause, next and previous. No setup needed, details below.
- **Claude:** status of all Claude Code sessions (working / question / done). Next to the notch, an icon and a number show how many sessions are active. When a session finishes or needs you, the notch unfolds by itself for 6 seconds. A click jumps straight to the matching chat in the Claude app (`claude://code/continue?session=…`). The hooks below are required. Optional: approvals right in the notch and a display of your Claude limits.
- **Shelf (Ablage):** drag files onto the notch and drag them out again later. Right-click shows the file in Finder or removes it from the shelf. By default the shelf is emptied on system restart, or alternatively after a configurable interval (Einstellungen, i.e. Settings). Only entries and files created by AppVol itself are deleted, never your originals.
- **Home Assistant:** chosen devices and sensors of your Home Assistant as tiles, optionally up to 2 sensor values next to the notch. Off by default, setup below.
- **Charging power (Ladeleistung):** while charging, a lightning bolt and the power in watts (e.g. "61 W") appear next to the notch, read from the Mac's battery data. No setup needed, on by default, can be switched off under **Einstellungen → Funktionen** (Settings → Features). It also appears next to the Claude display and, while charging, takes the place of the Home Assistant values next to the notch. Macs without this power data (Intel, desktop Macs) show nothing.
- **Transcript (Transkript)** (off by default): drag a video or audio file onto the notch while the Transkript tab is open. The transcript is created locally, ends up as a `.txt` in the shelf and, if you like, on the clipboard. Setup below.
- **Voice-Agent** (on by default once the agent has run): shows what the voice agent (repo `voice-agent`) is doing: a colored dot (listening green, thinking blue, acting orange, confirmation yellow, stopped red), the last thing heard, the last step and the last answer. The buttons **Anruf** (Call) and **Stopp** (Stop) create the files `TOGGLE` and `STOP` in `~/Library/Application Support/voice-agent/`. It reads `status.json` there, only while the tab is open. If the agent is not running, it says "Voice-Agent läuft nicht." (not running).
- **MCP timer switches** (Safari, Mail, Calendar, Contacts; off by default): give local MCP servers access for 30 or 60 minutes or permanently (while the Mac is unlocked), setup below.
- **Settings (Einstellungen):** gear icon in the panel or the menu bar icon. Every feature can be switched on and off individually.

Preview without a mouse, for example for screenshots:
```sh
APPVOL_PREVIEW=volume ./AppVol.app/Contents/MacOS/AppVol   # volume | media | claude | shelf | transcribe | safari | mail | calendar | contacts | homeassistant
```

### Setting up the MCP timer switches
For local MCP servers that should only work while you have switched them on. Four ready-made servers fit this: [Safari MCP](https://github.com/rj6zs826fn-web/safari-mcp), [Mail MCP](https://github.com/rj6zs826fn-web/mail-mcp), [Calendar MCP](https://github.com/rj6zs826fn-web/calendar-mcp) and [Contacts MCP](https://github.com/rj6zs826fn-web/contacts-mcp). They also run without AppVol (via `python3 server.py on 30`). Every feature can be switched individually; all switched-on ones appear together in the **MCP** tab.
1. Put the server in a folder so that its `server.py` is in there, e.g. `git clone https://github.com/rj6zs826fn-web/mail-mcp.git ~/mcp/mail`. The settings link to the matching repo.
2. Einstellungen → Funktionen (Settings → Features) → switch on e.g. **Mail-MCP**.
3. Below it, choose the folder. Empty = the switch has no effect.

"30 Min" / "60 Min" (30 / 60 min) write `<folder>/.enabled_until` (Unix time, readable only by you). "Dauerhaft" (Permanent) writes `inf`: the server is then on while the Mac is unlocked and pauses while the screen is locked. While at least one MCP is on (30/60 min or "Dauerhaft"), AppVol prevents the automatic lock (no screen saver, display stays on, like during video playback). Locking manually and closing the lid still work. Can be switched off in each MCP's settings: "Mac nicht automatisch sperren …" (don't lock the Mac automatically). "Aus" (Off) sets it to 0 and calls `python3 -I server.py off` (the Safari MCP also closes Claude's own Safari window). Without a `server.py` in the folder, access is off anyway. Your own servers fit if they check `.enabled_until` before every access and understand `server.py on <minutes> | off | status`.

### Setting up the Claude status
Einstellungen → Funktionen → switch on **Claude** → **"Claude-Status einrichten"** (Set up Claude status). The button
1. copies `claude-status-hook.py` from the app to `~/Library/Application Support/AppVol/`,
2. creates a backup of `~/.claude/settings.json` (`settings.json.appvol-<date>.bak`),
3. adds the hook for `UserPromptSubmit`, `PostToolUse` (matcher `*`), `Notification`, `Stop` and `SessionEnd` (`async: true`, `timeout: 5`), plus `PermissionRequest` for the approvals (see below),
4. writes the file atomically. Your other settings and third-party hooks are kept, nothing is added twice.

**"Entfernen"** (Remove) deletes only the entries that call `claude-status-hook.py`. Older, hand-written entries with this script (different path) are replaced during setup. The changes apply to newly started Claude sessions.

You can also do it by hand; an entry looks like this:
```json
{ "type": "command", "command": "python3 -I \"$HOME/Library/Application Support/AppVol/claude-status-hook.py\"", "timeout": 5, "async": true }
```
AppVol reads the title and direct link from the session files of the Claude desktop app. That is an internal format: if it changes, only the title and direct link are missing, the status keeps working.

### Setting up Home Assistant
1. **Create a token:** In Home Assistant, click your name (profile) at the bottom left, tab **Security** (Sicherheit), at the very bottom **Long-lived access tokens** → **Create token**. Give it a name (e.g. "AppVol") and copy the token. It is shown only once.
2. **Switch it on:** AppVol → Einstellungen → Funktionen → switch on **Home Assistant**.
3. **Enter the address** the way you open Home Assistant in the browser, e.g. `http://homeassistant.local:8123` or `https://ha.example.org`.
4. **Paste the token** and press **Verbindung testen** (Test connection). The token goes into the macOS keychain (entry "AppVol Home Assistant"), not into settings files. If macOS asks for keychain access, choose "Immer erlauben" (Always allow). After every rebuild (`./build.sh`) this question may come back once, because the app is only ad-hoc signed.
5. **Choose entities:** After a successful connection, the list of all entities appears with a search field. The checkbox **Panel** shows the entity as a tile. The checkbox **Notch** shows a sensor value next to the notch (at most 2, e.g. PV power). Without the Notch checkbox the notch stays unchanged. While Claude sessions are running, their display takes priority.

Supported types:
| Type | Display in the panel |
|---|---|
| `sensor`, `binary_sensor` and everything else | Value with unit |
| `switch`, `light`, `input_boolean`, `fan` | Switch (toggle) |
| `cover` | Open / Stop / Close |
| `scene`, `script` | "Ausführen" (Run) button |

AppVol polls the values every 7 seconds through the REST API (`GET /api/states`), only while the feature is switched on, and talks exclusively to the address you entered (redirects are not followed). Errors such as "not reachable" or "invalid token" are shown in the panel and in the settings. `http` only works on the home network (`.local` names and IP addresses); use `https` when you are away. On first access, macOS may ask for permission for the **local network**.

**Switching it off:** Einstellungen → Funktionen → switch off Home Assistant. Then there are no more requests. To remove the token completely, first press **Entfernen** (Remove) in the settings, or delete the token in Home Assistant under Profile → Security.

### Setting up transcription
1. Install the tools: `brew install ffmpeg whisper-cpp`
2. Einstellungen → Funktionen → switch on **Transkript** (Transcript). It shows whether `ffmpeg` and `whisper-cli` were found (searched in `/opt/homebrew/bin`, `/usr/local/bin` and the PATH).
3. Choose a model and press **Laden** (Load): base (≈ 150 MB, fast), small (≈ 490 MB) or large-v3-turbo (≈ 570 MB, best quality). The download comes directly from Hugging Face (`ggerganov/whisper.cpp`) to `~/Library/Application Support/AppVol/models/` and is verified by SHA-256. If you already have a `ggml-*.bin`, choose it with **Datei wählen …** (Choose file …).
4. Choose a language (Automatisch, i.e. Automatic, detects it by itself).

How it works: `ffmpeg` turns the file into a 16 kHz mono WAV, `whisper-cli` writes the text. Progress and **Abbrechen** (Cancel) are shown in the tab; when it is done, the notch briefly unfolds. The transcript is stored in `~/Library/Application Support/AppVol/Shelf/` and is deleted along with the shelf. Other files end up in the shelf as usual.

Test without the interface (uses the model from the settings):
```sh
APPVOL_TRANSCRIBE=datei.mp4 ./AppVol.app/Contents/MacOS/AppVol                               # druckt Text und Dauer
APPVOL_TRANSCRIBE=datei.mp4 APPVOL_TRANSCRIBE_CANCEL=2 ./AppVol.app/Contents/MacOS/AppVol    # Abbruch nach 2 s
```
(The comments in the code block are in German: the first prints the text and duration, the second cancels after 2 s.)

### Music control
Since macOS 15.4, Apple no longer lets third-party apps use the private MediaRemote framework, which knows what is currently playing. For this, AppVol uses the open-source [MediaRemoteAdapter](https://github.com/ungive/mediaremote-adapter) by Jonas van den Berg (BSD-3-Clause, compatible with MIT):
- A small framework is loaded into the Apple-entitled `/usr/bin/perl` and reports changes as JSON lines; commands (play/pause, next, previous) take the same route.
- The source code lies unchanged in `vendor/mediaremote-adapter/` (commit `6571499`, 20 Nov 2026, tested with macOS 27.2). `build.sh` builds the framework from it with `clang` and puts it into the app bundle together with the Perl script and the license. No prebuilt binary is downloaded from the internet.
- No permission needed, which is why the feature is on by default.

Limit: This is a workaround around a restriction by Apple. If a macOS update closes it, the music tab shows a notice instead of the playback. Then a newer version of the adapter usually helps (replace the folder in `vendor/`, rebuild), or switch the feature off in the settings.

#### Approvals in the notch (switch, off by default)
When Claude asks whether it may use a tool (e.g. run a command), the notch unfolds with **Erlauben** (Allow) / **Ablehnen** (Deny).
- It is based on the official `PermissionRequest` hook of Claude Code. According to the docs it runs everywhere Claude Code runs, including the desktop app. There, whichever answer comes first applies: the notch or Claude's own dialog.
- Flow: The hook stores the request (tool, short description, folder) with a random ID in `~/Library/Application Support/AppVol/claude/permissions/` and waits at most 60 s for the app's answer file. If none comes, it returns nothing and Claude asks as usual. In the terminal, the dialog then appears only after this wait.
- The hook only waits while AppVol is running and the switch is on (AppVol renews `permissions/.alive` every few seconds for this). Otherwise it returns immediately.
- Security: Nothing is ever allowed automatically, only on your click, and only once. Permanent rules (`updatedPermissions`) are never set. The folder has permissions 700, answer files 600. The hook accepts an answer only if it belongs to you, is readable by nobody else, is not a link and contains the matching request ID.

#### Show usage (switch, off by default)
In the Claude tab it shows e.g. "5-h-Limit 42 %  7-Tage-Limit 12 %" (5-hour limit / 7-day limit; orange from 70 %, red from 90 %).
- The source is the officially documented fields `rate_limits.five_hour` and `rate_limits.seven_day`, which Claude Code passes to a **statusLine** command. No unofficial interfaces and no credentials from the keychain are used.
- Set up with the button **"statusLine einrichten"** (Set up statusLine) (below the switch). If you already have your own `statusLine`, AppVol aborts with a notice and does not overwrite it. You can then additionally pass the input on to `python3 -I "$HOME/Library/Application Support/AppVol/claude-status-hook.py" statusline` in your own script.
- Limits: The values exist only for Pro, Max and Ultra plans and only after the first reply of a session. The statusLine runs in Claude Code in the terminal. Whether the desktop app runs it is not documented. The display disappears when the time window has expired.

#### Testing without real settings
```sh
APPVOL_CLAUDE_SETTINGS=/tmp/test/settings.json   # andere settings.json für die Knöpfe
APPVOL_CLAUDE_DIR=/tmp/test/claude               # andere Status-, Freigabe- und Nutzungsdateien (App und Hook)
```
(Comments in German: a different `settings.json` for the buttons; different status, approval and usage files, for app and hook.)

`./build.sh` runs the self-tests: `tests/ClaudeSetupTest.swift` (merging with third-party hooks and other keys, removal, statusLine, answer file), `tests/test_hook.py` (allowing, denying and ignoring an approval, statusLine) and `tests/ScanPrintTest.swift` (eSCL response, scan settings, PDF from JPEG pages, lp arguments, lpstat output).

### Scan and print
Two features, each switchable individually under Einstellungen → Funktionen (off by default). The shelf belongs to them: you drag files out of the notch from there by drag and drop (see "Ablage", i.e. Shelf).

#### Scan (switch "Scan")
- The "Scan" tab has a **Scan** button. It scans through the network scanner (eSCL/AirScan) and puts the result in the shelf as a PDF (300 dpi, color).
- **Quelle** (Source): "Glas" (Glass) scans one page from the flatbed glass. "Einzug" (Feeder) takes all pages from the document feeder (only on scanners with a feeder; otherwise AppVol reports that).
- **Seiten** (Pages): "2-seitig" (Double-sided) only works with the feeder and only if the scanner feeds both sides. Glass is always single-sided.
- The scanner is found via Bonjour (`_uscan._tcp`). Einstellungen → Scan: choose a scanner or leave it on "Automatisch" (Automatic). If Bonjour does not find it (VPN, guest Wi-Fi), enter its name or IP under "Adresse" (Address) (e.g. `scanner.local`). You can see the Bonjour name in the terminal with `dns-sd -B _uscan._tcp local.`
- An HP scanner with eSCL/AirScan works without a manufacturer driver. Other devices with AirScan should work too; testing was done with an HP multifunction device.
- Limits: Flatbed glass only, one page per scan (the automatic document feeder is not used). While a scan is running, the button is locked.
- Scans are stored in `~/Library/Application Support/AppVol/Shelf`. By default the shelf empties on restart and then also deletes these scans. Drag them out beforehand if you want to keep them.

#### Print (switch "Drucken")
- If you drag a file onto the notch, the "Drucken" tab opens with the printer selection. Several files go into one job together. **Drucken** (Print) sends them through `lp` to the chosen queue.
- Printers are set up in macOS (System Settings → Printers & Scanners) and are only listed by AppVol (`lpstat -e`). "Standard" (Default) uses the macOS default printer. In the settings you choose a fixed one.
- Below the printer you choose **Papier** (Paper) (A4, A5, A6, Letter), **Seiten** (Pages) (single-sided or double-sided) and **Farbe** (Color) from menus. "Standard" leaves the printer's own setting. What your printer can do is shown by `lpoptions -p <queue> -l`.
- While "Drucken" is on, files on the notch open the print selection and not the shelf. If you switch "Drucken" off, the shelf stays as usual.

#### Setting up on another Mac
1. Add the printer in macOS (AirPrint/Bonjour). The scanner in macOS is usually already there once the printer is on the network.
2. Start AppVol, Einstellungen → Funktionen → switch on **Scan** and **Drucken**.
3. On the first search, macOS asks for access to the local network (System Settings → Privacy & Security → Local Network). Allow it, otherwise AppVol finds no scanner.
4. Choose scanner and printer from the lists. No IP address is hard-coded in the program.

### Usage
```sh
./appvol list            # Audio-Prozesse, ▶ = spielt gerade Ton ab
./appvol zoom 40         # Zoom auf 40 %
./appvol zoom 150        # Zoom lauter: 150 % (bis 300 %)
./appvol system 30       # Gesamtlautstärke auf 30 %
./appvol avconferenced 30   # FaceTime- und iPhone-Anrufe auf 30 %
./appvol 12345 50        # per PID
```
(Comments in German: audio processes, ▶ = currently playing sound; Zoom at 40 %; Zoom louder: 150 % (up to 300 %); overall volume at 30 %; FaceTime and iPhone calls at 30 %; by PID.)
- While it runs: type a number and press Enter to change the volume live.
- `Ctrl+C` quits, after which the original sound is back to normal.
- The name is a substring of the bundle ID. If several processes match, all of them are adjusted.
- Sound from Safari comes from `com.apple.WebKit.GPU`, from Chrome from `com.google.Chrome.helper`.

On first start, macOS asks for permission for **audio recording**.

### How it works
1. A private **process tap** (`CATapDescription`, `mutedWhenTapped`) grabs the sound of the target app and mutes the original.
2. A private **aggregate device** made of the default output and the tap plays the sound back at the chosen volume.

### Limits
- Louder than 100 %: A limiter prevents clipping. If the source is already at full level, it gets denser rather than much louder.
- Command line: If you change the output device, for example because you connect AirPods, you have to restart appvol. The notch app follows by itself.
- If appvol is killed hard (`kill -9`), the app stays muted until the process ends. A normal `Ctrl+C` cleans up properly.

### License
MIT. Exception: `vendor/mediaremote-adapter/` is under the BSD-3-Clause license (see `vendor/mediaremote-adapter/LICENSE`, also included in the app bundle).
