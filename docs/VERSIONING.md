# Versionen und Datenmigration

Das Spiel folgt [SemVer 2.0.0](https://semver.org/lang/de/). SemVer verlangt, eine „öffentliche
API" zu benennen, an der sich die Versionsnummer misst. Für dieses Spiel sind das seine
**Dateiformate**:

- der Spielstand `christbaum.json` (`"kind": "save"`)
- exportierte Kisten (`"kind": "texts"`)

| Erhöhen | wenn | Beispiel |
| --- | --- | --- |
| **MAJOR** | alte Dateien eine Migration brauchen oder ältere Versionen neue Dateien falsch verstünden | Feld umbenannt, Bedeutung geändert, neue Pflichtangabe |
| **MINOR** | neue Funktionen, Dateien bleiben in beide Richtungen verträglich | neues Feld mit sinnvollem Standardwert |
| **PATCH** | nur Fehlerbehebungen | |

Beim Erhöhen werden die Stellen rechts davon auf 0 gesetzt. Eine veröffentlichte Version wird nie
nachträglich geändert. Die Versionsnummer steht nur an einer Stelle: `config/version` in
`project.godot`.

Achtung bei neuen Feldern: Eine ältere Version derselben MAJOR-Reihe liest die Datei zwar, verliert
unbekannte Felder aber beim Speichern. Wäre das schlimm, ist es eine MAJOR-Änderung.

## Was das Spiel beim Laden tut

Jede Datei enthält die Version, die sie geschrieben hat.

| Datei stammt aus | Verhalten |
| --- | --- |
| gleicher Version | laden |
| anderer Version, gleiches MAJOR | Original als `christbaum.v<Version>.json` sichern, laden |
| älterem MAJOR | Original sichern, alle Schritte nacheinander anwenden, laden |
| neuerem MAJOR | nichts laden, nichts überschreiben, um ein Update bitten |
| unlesbar | als `.damaged` aufheben, Sicherung `.bak` laden |

Importierte Dateien durchlaufen dieselben Migrationsschritte.

## Zusage für Exportdateien

**Jede Exportdatei einer veröffentlichten Version lässt sich in jeder neueren Version importieren**, mit
Texten, Reihenfolge, Abhängigkeiten und PIN, ob verschlüsselt oder nicht. Dafür sorgen die Tests, ohne die
kein Release gebaut wird:

- Die Beispieldateien aller Versionen in `tests/fixtures` müssen sich mit unverändertem Inhalt
  importieren lassen.
- Ändern sich Felder oder Typen der Exportdatei, verlangen die Tests Beispieldateien der neuen Version.
  Das gilt auch für ein neues Feld in einer MINOR-Version: Version erhöhen, dann `make_fixture.gd`.

Schritte, alte Schlüssel und Beispieldateien werden deshalb nie entfernt. Umgekehrt gilt die Zusage nicht:
Dateien aus einem neueren MAJOR lehnt eine ältere Version ab.

Der Skill `.claude/skills/christbaum-export` schreibt unverschlüsselte Dateien im Format 4.0.0. Nach einer
neuen MAJOR-Version funktioniert er dank Migration weiter und muss nicht angepasst werden.

## Verschlüsselte Werte

Seit 2.0.0 können Texte, Abhängigkeiten und PIN-Hash, seit 4.0.0 auch Namen, als `{"sealed": "…"}` gespeichert sein, seit
3.0.0 mit einer Signatur über alle diese Werte und seit 4.0.0 auch über ihre Stellen in der Datei
(`scripts/core/obfuscation.gd`). Verschlüsselt wird die ganze Datei, sobald darin etwas eine PIN hat. Die Werte werden nach der
Versionsprüfung und vor den Migrationsschritten geöffnet; ein Schritt sieht also immer Klartext und
in `data.was_sealed`, ob die Datei verschlüsselt war. Ein anderer Schlüssel, ein anderes Verfahren
oder weitere verschlüsselte Felder sind eine MAJOR-Änderung.

Die Kosten von Argon2id (`scripts/core/passwords.gd`) dürfen jederzeit steigen, solange sie unter
den dortigen Obergrenzen bleiben: Jeder Hash nennt seine eigenen. Die Obergrenzen selbst dürfen nie
sinken, sonst ginge beim Import die PIN älterer Dateien verloren.

## Eine Migration hinzufügen

Beispiel: Version 5.0.0 benennt `returns` in `reusable` um.

1. In `scripts/core/migrations.gd` den Schritt eintragen. Er bekommt die ganze Datei und ihre Art:

   ```gdscript
   static var steps: Dictionary = {
   	2: _to_2,
   	3: _to_3,
   	4: _to_4,
   	5: _to_5,
   }

   static func _to_5(data: Dictionary, kind: String) -> void:
   	for box: Dictionary in (data.shelf.boxes if kind == SAVE else data.boxes):
   		for text: Dictionary in (box.entries if kind == SAVE else box.texts):
   			text.reusable = text.get("returns", false)
   			text.erase("returns")
   ```

2. `config/version` auf `5.0.0` setzen und den übrigen Code anpassen.
3. `godot --headless --path . -s res://tests/make_fixture.gd` erzeugt Beispieldateien der neuen
   Version in `tests/fixtures/5.0.0`. Die Dateien älterer Versionen bleiben unverändert.
4. `tools/build.sh` ausführen. Die Tests laden die Beispieldateien aller Versionen und schlagen
   fehl, wenn ein Migrationsschritt oder die Beispieldateien einer MAJOR-Version fehlen.
5. Die Änderung in `CHANGELOG.md` festhalten.

Veröffentlichte Schritte werden nicht mehr geändert: Wer von 1 auf 3 aktualisiert, durchläuft erst
Schritt 2, dann Schritt 3.

## Aufbau ab Version 4

- Spielstand: `pin` (PIN des Geräts), `settings` und `shelf` mit `boxes`, `active`, `next_id` und `logbook`.
- Exportdatei: `boxes`, jede mit `name`, `mode`, `texts` und `pin`.
- `pin` einer Kiste ist leer, wenn sie auf diesem Gerät entstanden ist, sonst die des Absenders. In
  Exportdateien steht bei eigenen Kisten die PIN des Geräts.
- Aus einer Datei vor 4.0.0 wird eine Kiste. Die PIN eines alten Spielstands bleibt die des Geräts, weil sich
  nicht erkennen lässt, ob sie von einem Absender stammt.
