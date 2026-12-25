# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Christbaumkugeln ist ein Spiel in Godot 4.7.2 (GDScript) für Linux, Windows und als PWA für
Browser und Handys. Bedienung und Spielregeln stehen in [README.md](README.md). Vorher lesen:

- [docs/VERSIONING.md](docs/VERSIONING.md) vor jeder Änderung an Spielstand oder Exportdateien
- [docs/RELEASE.md](docs/RELEASE.md) vor Änderungen an Veröffentlichung, MSI, Flatpak, PWA oder Updates

## Dokumentation aktuell halten

Fällt dir auf, dass diese Datei oder andere Dokumentation (`README.md`, `CHANGELOG.md`, `docs/`,
`addons/argon2/README.md`) veraltet ist oder es durch deine Änderung wird, weise den Nutzer von dir
aus darauf hin und schlage konkret vor, wie sie aktualisiert werden kann.

## Befehle

```sh
addons/argon2/build.sh                                       # nach dem Klonen zuerst; [linux|windows], sonst beide
godot --headless --path . --import                           # nach dem Klonen und nach neuem class_name
godot --headless --path . -s res://tests/run_tests.gd        # Tests von Spielregeln, Speichern, Migration
tools/test_updater.sh                                        # Updater gegen ein nachgestelltes GitHub
tools/build.sh                                               # beide Tests, dann ZIPs, MSI und PWA nach dist/
tools/build_flatpak.sh                                       # nach build.sh: Flatpak-Paketquelle nach dist/pages
tools/build_web.sh                                           # nur die PWA nach dist/web
tools/build_web.sh tests && node tools/test_web.cjs          # PWA in Chromium: Regeln, offline, Update; nach build_web.sh
tools/ui_tour.sh                                             # Mausklicks durchs Spiel, Bilder in dist/shots
tools/smoke_windows.sh                                       # Windows-Build unter Wine, nach build.sh; als root nur bei Wine vor Version 10
```

- `ui_tour.sh` spielt zwei Abläufe gleichzeitig, Spielleiter und Beschenkter. Die Bilder danach ansehen.
- `run_tests.gd` führt alle Methoden `test_*` aus; einen Filter für einzelne Tests gibt es nicht.
- Die nötigen Pakete stehen im Kopf der Skripte; `build.sh` braucht außerdem die Exportvorlagen von
  Godot. Einen Linter gibt es nicht.
- Installation, Update und Deinstallation von MSI und Flatpak deckt kein Skript ab.
- Normal trotz Erfolg: „No migration to version …" in den Tests und Meldungen über nicht freigegebene
  Ressourcen („leaked at exit", „still in use at exit") beim Beenden.

## Aufbau

- `scripts/core` enthält Regeln, Migration, Verschlüsselung und Hashes ohne Oberfläche. Die Tests
  benutzen es direkt.
- Eine Kiste ist ein `CalendarModel`: Texte, Regeln, Fortschritt. `Shelf` hält alle Kisten, welche davon am
  Baum hängt, und das gemeinsame Logbuch. Der Name einer Kiste darf nur in der Verwaltung erscheinen, sonst
  erfährt der Spieler, welche am Baum hängt.
- Autoloads: `Store` hält den Zustand (`Store.shelf`, PIN, Einstellungen) und ist die einzige Stelle, die
  Spielstand und Exporte schreibt oder liest. Dazu `I18n`, `Sound` und `Updater`.
- Laden: Version prüfen → versiegelte Werte öffnen (`Obfuscation`) → Schritte aus `Migrations` → Modell.
  Migrationsschritte sehen deshalb immer Klartext. `Store.blocked` heißt: nie schreiben, damit z. B. ein
  Spielstand aus einer neueren Version erhalten bleibt.
- `main.gd` zeigt das Zimmer und öffnet Fenster. Alle Fenster erben von `Overlay`, Aussehen und
  Bausteine kommen aus `UI` (`scripts/ui/ui.gd`).
- `addons/argon2` ist eine GDExtension in C mit der Klasse `Argon2`, aufgerufen über `ClassDB`. Im
  Repository liegt nur die Anbindung.
- PWA: `Web` (`scripts/web.gd`) ruft `web/bridge.js` auf und gilt nur, wenn `Web.active()`. Argon2 kommt dort aus
  `web/argon2.js`. `web/audio.js` hält den Ton wach, `web/keyboard.js` die Bildschirmtastatur offen, `web/start.js` startet das Spiel, `web/sw.js` hält genau eine vollständige Version offline;
  `tools/build_web.sh` trägt Dateien und Prüfsummen ein. Zwei Fenster gleichzeitig verhindert ein Web Lock.
- `.claude/skills/christbaum-export` ist ein Skill für Nutzer, der Exportdateien erstellt, für Claude Code
  und Grok Build (liest `.claude/skills` ebenfalls). Er bleibt ohne Godot benutzbar, nur mit Python 3.
- `Updater` arbeitet nur unter Windows. Das Flatpak hat keinen Netzzugriff und wird von außen aktualisiert.

## Regeln

- **Version**: steht nur in `config/version` in `project.godot`, dazu ein Abschnitt `## <Version>` in
  `CHANGELOG.md`. SemVer misst sich an den Dateiformaten: Braucht eine Änderung eine Migration, steigt
  MAJOR.
- **`tests/fixtures`**: Dateien älterer Versionen und veröffentlichte Migrationsschritte nie ändern.
- **Exportdateien** jeder veröffentlichten Version müssen in allen neueren importierbar bleiben. Ändert sich
  ihr Format, braucht es neue Beispieldateien (`tests/make_fixture.gd`), sonst schlagen die Tests fehl.
- **PIN und Passwort**: nur als Argon2id-Hash speichern, auch in verschlüsselten Dateien.
  `Store.pin` gehört zum Gerät, `CalendarModel.pin` zum Absender einer geschenkten Kiste. Verschlüsselt wird
  genau dann, wenn eine Datei eine PIN enthält; Entfernen der PIN verlangt ihre Eingabe.
- **Fremder Code und Binärdateien** gehören nicht ins Repository, sondern werden beim Bauen geladen und
  gegen eine Prüfsumme geprüft. Ihre Lizenztexte müssen den Paketen beiliegen.
- **`UpgradeCode`** in `installer/christbaumkugeln.wxs`, die Flatpak-Kennung, den Ordner `spielen` auf GitHub
  Pages und die `id` im Web-Manifest nie ändern.
- **Veröffentlicht** wird nur über den Release-Workflow, Tags nicht von Hand setzen.
- **Sprache**: Texte der Oberfläche immer deutsch und englisch in `scripts/i18n.gd`, Dokumentation
  deutsch, Code und Kommentare englisch.

## Stolperfallen

- Browser öffnen Dateiauswahl und Teilen-Dialog nur direkt beim Tippen: vor `Web.choose_file` und
  `Web.save_file` kein `await`.
- `Argon2` nie direkt nennen, sondern `Passwords` benutzen: Im Web gibt es die Klasse nicht, das ganze Skript
  lädt dann nicht.
- Exportvorlagen kennen `-s` nicht. Die Regeltests laufen im Browser deshalb über das Preset „Web tests“ und
  `tests/web_tests.tscn`.
- Wine 9 aus Ubuntu 24.04 stürzt mit Godot 4.7 ab. Ist das installierte Wine älter als 10,
  lädt `smoke_windows.sh` deshalb Wine 10 nach `dist/wine10`. Es startet Wine immer mit leerer Umgebung.
- `OS.create_process` setzt Argumente wie `NAME=wert` in Anführungszeichen, `msiexec` versteht sie dann
  nicht. Die MSI erkennt ein Update aus dem Spiel deshalb an `/passive` (`UILevel = 3`).
