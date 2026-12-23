# Christbaumkugeln

Ein kleines Spiel, ein bisschen wie ein Adventskalender: Am Christbaum hängt für jeden
hinterlegten Text eine Kugel. Wer eine abnimmt, bekommt den Text zu lesen.

Läuft unter Linux und Windows, gebaut mit [Godot](https://godotengine.org) 4.7.2.

## Installieren

- **Windows**: `christbaumkugeln-<Version>.msi` öffnen. Adminrechte sind nicht nötig, das Spiel steht
  danach im Startmenü. Die Datei ist nicht signiert, Windows warnt deshalb eventuell: *Weitere
  Informationen → Trotzdem ausführen*. Beim Deinstallieren bleibt der Spielstand erhalten.
- **Linux** (oder Windows ohne Installation): ZIP entpacken und das Programm starten.

**Updates** (nur Windows): In den Einstellungen einen GitHub-Token einfügen. Das Spiel sucht dann
einmal am Tag nach einer neuen Version und installiert sie auf Wunsch. Ohne Token stellt es keine
Verbindung her. Tokens erstellen: [docs/RELEASE.md](docs/RELEASE.md).

## Spielen

- **Kugel antippen** nimmt sie ab. War heute schon eine dran, fragt das Spiel freundlich nach.
- **Logbuch** (oben links): alle bisherigen Kugeln mit Datum und Text.
- **Verwaltung** (Stift): Texte schreiben, ordnen, exportieren und importieren.
- **Einstellungen** (Regler): Sprache, Musik, Klänge, unter Windows auch Updates.
- `F11` schaltet das Vollbild um, `Esc` schließt das oberste Fenster.

Auf dem Baum haben 26 Kugeln Platz. Gibt es mehr Texte, rückt nach jedem Abnehmen an derselben
Stelle eine andere Kugel nach.

### Reihenfolge der Texte

| Einstellung | Wirkung |
| --- | --- |
| Zufällig | irgendein noch nicht gezogener Text |
| Feste Reihenfolge | wie in der Liste, egal welche Kugel gewählt wird |
| Abhängigkeiten | zufällig, aber ein Text erst, wenn alle seine Voraussetzungen gezogen sind |

Für jeden Text lässt sich festlegen, dass seine Kugel an den Baum zurückkommt und erneut gezogen
werden kann. Bei fester Reihenfolge kommen solche Texte erst wieder dran, wenn alle anderen
gelesen sind.

### Texte für jemand anderen vorbereiten

PIN oder Passwort festlegen, Texte schreiben, exportieren, Datei weitergeben. Beim Import wird der
Schutz übernommen und die Verwaltung sofort gesperrt. Ein Beispiel liegt in
`examples/christbaum-texte.json`.

### Schutz vor Neugier

- **Verschlüsselt** (Voreinstellung): Texte und Abhängigkeiten stehen unlesbar in Spielstand und
  Exportdateien, eine PIN oder ein Passwort ist Pflicht. Wer den Schutz abschalten will, muss sie
  eingeben. Eine Signatur bemerkt, wenn jemand die PIN in der Datei löscht oder austauscht; solche
  Dateien lehnt das Spiel ab.
- **Ohne Schutz**: Dateien sind normales JSON, eine PIN ist freiwillig.

Das hält neugierige Spieler ab, nicht Technikkundige: Der Schlüssel steckt im Spiel.

Die PIN selbst wird nie gespeichert, nur ein gesalzener Argon2id-Hash. Ein gutes Passwort lässt
sich daraus nicht zurückgewinnen. Eine kurze PIN bleibt mit genug Rechenzeit erratbar, deshalb
besser keine verwenden, die auch anderswo gilt.

**PIN vergessen?** Bei verschlüsselten Dateien gibt es keinen Ersatzweg zum Bearbeiten der Texte.
Weiterspielen geht. Für einen Neuanfang das Spiel beenden und alle Dateien im
Spielstand-Ordner löschen.

### Wo liegt der Spielstand?

Die Argon2-Bibliothek muss neben dem Programm liegen, also immer den ganzen Ordner kopieren.

- Linux: `~/.local/share/Christbaumkugeln/christbaum.json`
- Windows: `%APPDATA%\Christbaumkugeln\christbaum.json`

Daneben liegen `.bak` (der vorige Stand) und nach einem Update `christbaum.v<Version>.json`
(der Stand vor dem Update, bei Version 1 und 2 ohne PIN-Hash; aus Version 1 mit lesbaren Texten).

## Entwickeln

```sh
godot --path . --import       # einmal nach dem Klonen
godot --path .                # starten
tools/build.sh                # testen, dann ZIPs und MSI nach dist/ (unter Linux, braucht wixl)
tools/test_updater.sh         # testet die Updates gegen ein nachgestelltes GitHub
tools/ui_tour.sh              # spielt mit Mausklicks durch, Screenshots nach dist/shots
tools/smoke_windows.sh        # startet den Windows-Build unter Wine (als root)
```

| Ordner | Inhalt |
| --- | --- |
| `addons/argon2` | Bibliothek für das sichere Ablegen von PIN und Passwort |
| `scripts/core` | Spielregeln und Datenmigration, ohne Oberfläche |
| `scripts/ui` | Fenster und Aussehen |
| `scripts/store.gd` | Speichern, Laden, PIN, Import und Export |
| `scripts/updater.gd` | Updates suchen, laden und installieren |
| `installer` | Beschreibung der MSI |
| `scripts/room.gd` | Zimmer, Lichter und Plätze der Kugeln |
| `tools` | Builds sowie die Skripte, die Klänge und Hilfsgrafiken erzeugen |

Vor Änderungen am Datenformat bitte [docs/VERSIONING.md](docs/VERSIONING.md) lesen, zum Veröffentlichen
[docs/RELEASE.md](docs/RELEASE.md).

### Android

Vorbereitet, aber noch nicht gebaut oder getestet: Touch-Bedienung, Hochformat, Zurück-Taste,
Bildschirmtastatur, Kameraaussparung und Texturformate sind berücksichtigt. Es fehlen das
Android-SDK, die Argon2-Bibliothek für ARM (`addons/argon2`), eine Exportvorlage „Android" in Godot und ein Schlüssel zum Signieren
([Anleitung](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)).

## Rechte

Argon2 steht unter CC0 oder Apache 2.0 (`addons/argon2`). Die Schriften Berkshire Swash und Lora stehen unter der SIL Open Font License (`assets/fonts`).
Alle Klänge erzeugt `tools/make_audio.py`; die Melodie ist „O Tannenbaum" (gemeinfrei).
