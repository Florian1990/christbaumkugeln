# Christbaumkugeln

Ein kleines Spiel, ein bisschen wie ein Adventskalender: Am Christbaum hängt für jeden
hinterlegten Text eine Kugel. Wer eine abnimmt, bekommt den Text zu lesen.

Läuft auf Handy und Tablet, im Browser, unter Linux und Windows, gebaut mit [Godot](https://godotengine.org) 4.7.2.

## Installieren

- **Handy und Tablet**: [im Browser öffnen](https://florian1990.github.io/christbaumkugeln/spielen/) und
  als App installieren, am besten vor dem ersten Spielen. iPhone und iPad: in Safari *Teilen → Zum
  Home-Bildschirm*. Android: in Chrome *App installieren* oder *Zum Startbildschirm hinzufügen*. Danach
  läuft das Spiel auch ohne Internet. Neue Versionen lädt es im Hintergrund und benutzt sie ab dem
  nächsten Start.
- **Linux** (Fedora und andere mit Flatpak): auf der
  [Webseite](https://florian1990.github.io/christbaumkugeln/) „Installieren" wählen und die Datei mit
  GNOME Software öffnen. Updates kommen danach wie bei anderen Programmen.
- **Windows**: `christbaumkugeln-<Version>.msi` aus der
  [neuesten Veröffentlichung](https://github.com/Florian1990/christbaumkugeln/releases/latest) öffnen.
  Adminrechte sind nicht nötig. Die Datei ist nicht signiert, Windows warnt deshalb eventuell:
  *Weitere Informationen → Trotzdem ausführen*. Das Spiel sucht einmal am Tag bei GitHub nach einer
  neuen Version und installiert sie auf Wunsch; abschalten lässt sich das in den Einstellungen.
- **Ohne Installation**: ZIP entpacken und das Programm starten.

Beim Deinstallieren bleibt der Spielstand erhalten, solange man bei Flatpak nicht ausdrücklich auch
die Daten löscht.

## Spielen

- **Kugel antippen** nimmt sie ab. War heute schon eine dran, fragt das Spiel freundlich nach.
- **Logbuch** (oben links): alle bisherigen Kugeln mit Datum und Text.
- **Verwaltung** (Stift): Kisten anlegen, an den Baum hängen, exportieren und importieren.
- **Einstellungen** (Regler): Sprache, Musik, Klänge, unter Windows auch Updates.
- `F11` schaltet das Vollbild um, `Esc` schließt das oberste Fenster.

### Kisten

Eine Kiste enthält die Texte für einen Baum. Es kann beliebig viele geben, eine davon hängt am Baum. Beim
Wechseln behält jede ihren Fortschritt. Der Name einer Kiste steht nur in der Verwaltung, am Baum und im
gemeinsamen Logbuch taucht er nicht auf.

„Von vorn beginnen“ in den Regeln einer Kiste hängt ihre Kugeln zurück und löscht auf Wunsch auch ihre
Einträge im Logbuch.

Auf dem Baum haben 26 Kugeln Platz. Gibt es mehr Texte, rückt nach jedem Abnehmen an derselben
Stelle eine andere Kugel nach.

### Reihenfolge der Texte

| Einstellung | Wirkung |
| --- | --- |
| Zufällig | irgendein noch nicht gezogener Text |
| Feste Reihenfolge | wie in der Liste, egal welche Kugel gewählt wird |
| Abhängigkeiten | zufällig, aber ein Text erst, wenn alle seine Voraussetzungen gezogen sind |

Die Reihenfolge gilt für die einzelne Kiste. Für jeden Text lässt sich festlegen, dass seine Kugel an den Baum zurückkommt und erneut gezogen
werden kann. Bei fester Reihenfolge kommen solche Texte erst wieder dran, wenn alle anderen
gelesen sind.

### Kisten für andere vorbereiten

- **Am selben Gerät**: PIN oder Passwort festlegen. Dann kommt nur der Spielleiter in die Verwaltung. Der
  Spieler zieht Kugeln und liest das Logbuch, erfährt aber nicht, welche Kiste gerade am Baum hängt. Sehen
  kann er nur, wie viele Kugeln hängen.
- **Als Geschenk**: PIN festlegen, Kisten füllen, exportieren, Datei weitergeben. Die Kisten bleiben beim
  Beschenkten mit dieser PIN verschlossen: Er kann sie auswählen, spielen und löschen, aber die Texte nicht
  ansehen und nicht von vorn beginnen.

Eine Datei kann mehrere Kisten enthalten, Fortschritt und Logbuch gehen nicht mit. Ein Beispiel liegt in
`examples/christbaum-texte.json`. Exportdateien lassen sich auch in allen neueren Versionen des Spiels
importieren.

### Texte von einem Agenten schreiben lassen

Der Skill [`christbaum-export`](.claude/skills/christbaum-export/SKILL.md) bringt Claude Code und Grok
Build bei, importierbare Dateien zu erstellen. Beide finden ihn von selbst, wenn sie in diesem Ordner
gestartet werden (Grok nur, wenn er dem Ordner vertraut). Dann genügt zum Beispiel:

> /christbaum-export 24 Texte für meine Schwester, mit einem Rätsel in drei Teilen

Um ihn überall zu benutzen, den Ordner `christbaum-export` nach `~/.claude/skills/` oder
`~/.grok/skills/` kopieren. Er braucht Python 3, aber nicht das Spiel. Die erzeugte Datei ist
unverschlüsselt; zum Schützen importieren, PIN festlegen und wieder exportieren. Eine Datei
kann mehrere Kisten enthalten und braucht Version 4.0.0 oder neuer.

### Schutz vor Neugier

- **Mit PIN**: Die Verwaltung öffnet sich nur mit PIN oder Passwort. Namen, Texte und Abhängigkeiten stehen
  unlesbar in Spielstand und Exportdateien. Eine Signatur bemerkt, wenn jemand eine PIN in der Datei löscht
  oder austauscht; solche Dateien lehnt das Spiel ab.
- **Ohne PIN**: Dateien sind normales JSON, solange keine verschlossene Kiste darin liegt.

Pro Gerät gibt es eine PIN für alle eigenen Kisten. Die PIN des Absenders braucht nur, wer eine geschenkte
Kiste bearbeiten will. Hat das Gerät eine eigene PIN, gilt danach diese.

Das hält neugierige Spieler ab, nicht Technikkundige: Der Schlüssel steckt im Spiel.

Die PIN selbst wird nie gespeichert, nur ein gesalzener Argon2id-Hash. Ein gutes Passwort lässt
sich daraus nicht zurückgewinnen. Eine kurze PIN bleibt mit genug Rechenzeit erratbar, deshalb
besser keine verwenden, die auch anderswo gilt.

**PIN vergessen?** Es gibt keinen Ersatzweg in die Verwaltung. Weiterspielen geht. Für einen Neuanfang das
Spiel beenden und alle Dateien im Spielstand-Ordner löschen.

### Wo liegt der Spielstand?

Ohne Installation muss die Argon2-Bibliothek neben dem Programm liegen, also immer den ganzen Ordner
kopieren.

- Flatpak: `~/.var/app/io.github.florian1990.Christbaumkugeln/data/Christbaumkugeln/christbaum.json`
- Linux ohne Installation: `~/.local/share/Christbaumkugeln/christbaum.json`
- Windows: `%APPDATA%\Christbaumkugeln\christbaum.json`
- Browser und Handy: im Speicher des Browsers (IndexedDB), nicht als Datei. Wer die Websitedaten löscht,
  löscht auch den Spielstand. Auf iPhone und iPad hat die installierte App einen eigenen; den in Safari
  kann das System nach sieben Tagen ohne Nutzung löschen. Kisten lassen sich per Export sichern,
  Fortschritt und Logbuch nicht.

Wer vom ZIP zum Flatpak wechselt, kopiert den Ordner einmal:

```sh
mkdir -p ~/.var/app/io.github.florian1990.Christbaumkugeln/data
cp -r ~/.local/share/Christbaumkugeln ~/.var/app/io.github.florian1990.Christbaumkugeln/data/
```

Daneben liegen `.bak` (der vorige Stand) und nach einem Update `christbaum.v<Version>.json`
(der Stand vor dem Update, bei Version 1 und 2 ohne PIN-Hash; aus Version 1 mit lesbaren Texten).

## Entwickeln

```sh
addons/argon2/build.sh linux  # einmal nach dem Klonen: lädt und baut Argon2, braucht gcc
godot --path . --import       # danach einmal
godot --path .                # starten
tools/build.sh                # testen, dann ZIPs, MSI und Web-Version nach dist/ (unter Linux)
tools/build_flatpak.sh        # danach: Flatpak mit Paketquelle nach dist/pages
tools/build_web.sh            # nur die Version für Browser und Handys nach dist/web
tools/test_updater.sh         # testet die Updates gegen ein nachgestelltes GitHub
tools/ui_tour.sh              # spielt mit Mausklicks durch, Screenshots nach dist/shots
tools/smoke_windows.sh        # startet den Windows-Build unter Wine (als root nur bei Wine vor Version 10)
```

| Ordner | Inhalt |
| --- | --- |
| `addons/argon2` | Bibliothek für das sichere Ablegen von PIN und Passwort |
| `scripts/core` | Spielregeln und Datenmigration, ohne Oberfläche |
| `scripts/ui` | Fenster und Aussehen |
| `web`, `scripts/web.gd` | Seite, Offline-Betrieb und Brücke zum Browser |
| `scripts/store.gd` | Speichern, Laden, PIN, Import und Export |
| `scripts/updater.gd` | Updates suchen, laden und installieren |
| `installer`, `flatpak` | Beschreibung von MSI und Flatpak, Webseite |
| `scripts/room.gd` | Zimmer, Lichter und Plätze der Kugeln |
| `.claude/skills` | Skill für Agenten, der Exportdateien erstellt |
| `tools` | Builds sowie die Skripte, die Klänge und Hilfsgrafiken erzeugen |

Vor Änderungen am Datenformat bitte [docs/VERSIONING.md](docs/VERSIONING.md) lesen, zum Veröffentlichen
[docs/RELEASE.md](docs/RELEASE.md).

Die Web-Version ausprobieren: `python3 -m http.server -d dist/web` und <http://localhost:8000> öffnen. Auf
einem Handy im selben Netz geht das nicht, Offline-Betrieb und Installation verlangen HTTPS.

## Rechte

Das Spiel steht unter der [MIT-Lizenz](LICENSE). Die Vorlagen der Bilder hat Gemini erzeugt.

Godot steht ebenfalls unter MIT, die Lizenztexte liegen den fertigen Paketen bei. Argon2 steht unter CC0 oder Apache 2.0 und wird beim Bauen geladen (`addons/argon2`). Die Web-Version enthält stattdessen [noble-hashes](https://github.com/paulmillr/noble-hashes) (MIT) und als Emoji-Schrift [Twemoji](https://github.com/mozilla/twemoji-colr) (OFL, Bilder CC-BY 4.0). Die Schriften Berkshire Swash und Lora stehen unter der SIL Open Font License (`assets/fonts`).
Alle Klänge erzeugt `tools/make_audio.py`; die Melodie ist „O Tannenbaum" (gemeinfrei).
