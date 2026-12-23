# Christbaumkugeln

Ein kleines Spiel, ein bisschen wie ein Adventskalender: Am Christbaum hängt für jeden
hinterlegten Text eine Kugel. Wer eine abnimmt, bekommt den Text zu lesen.

Läuft unter Linux und Windows, gebaut mit [Godot](https://godotengine.org) 4.7.2.

## Spielen

- **Kugel antippen** nimmt sie ab. War heute schon eine dran, fragt das Spiel freundlich nach.
- **Logbuch** (oben links): alle bisherigen Kugeln mit Datum und Text.
- **Verwaltung** (Stift): Texte schreiben, ordnen, exportieren und importieren.
- **Einstellungen** (Regler): Sprache, Musik, Klänge.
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

Texte schreiben, PIN festlegen, exportieren, Datei weitergeben. Beim Import wird die PIN
übernommen und die Verwaltung sofort gesperrt. Ein Beispiel liegt in
`examples/christbaum-texte.json`.

Texte, Abhängigkeiten und PIN werden in Spielstand und Exportdateien verschlüsselt gespeichert. Das
lässt sich unter „Regeln und Dateien" abschalten. Verschlüsselung und PIN schützen vor Neugier,
nicht vor Technikkundigen: Der Schlüssel steckt im Spiel, und die PIN lässt sich entfernen.
PIN vergessen? Spiel beenden und im Spielstand den Wert von `"pin"` durch `{}` ersetzen.

### Wo liegt der Spielstand?

- Linux: `~/.local/share/Christbaumkugeln/christbaum.json`
- Windows: `%APPDATA%\Christbaumkugeln\christbaum.json`

Daneben liegen `.bak` (der vorige Stand) und nach einem Update `christbaum.v<Version>.json`
(der Stand vor dem Update, unverändert; aus Version 1 also mit lesbaren Texten).

## Entwickeln

```sh
godot --path . --import       # einmal nach dem Klonen
godot --path .                # starten
tools/build.sh                # testen, dann beide Builds nach dist/ (unter Linux)
tools/ui_tour.sh              # spielt mit Mausklicks durch, Screenshots nach dist/shots
tools/smoke_windows.sh        # startet den Windows-Build unter Wine (als root)
```

| Ordner | Inhalt |
| --- | --- |
| `scripts/core` | Spielregeln und Datenmigration, ohne Oberfläche |
| `scripts/ui` | Fenster und Aussehen |
| `scripts/store.gd` | Speichern, Laden, PIN, Import und Export |
| `scripts/room.gd` | Zimmer, Lichter und Plätze der Kugeln |
| `tools` | Builds sowie die Skripte, die Klänge und Hilfsgrafiken erzeugen |

Vor Änderungen am Datenformat bitte [docs/VERSIONING.md](docs/VERSIONING.md) lesen.

### Android

Vorbereitet, aber noch nicht gebaut oder getestet: Touch-Bedienung, Hochformat, Zurück-Taste,
Bildschirmtastatur, Kameraaussparung und Texturformate sind berücksichtigt. Es fehlen das
Android-SDK, eine Exportvorlage „Android" in Godot und ein Schlüssel zum Signieren
([Anleitung](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)).

## Rechte

Die Schriften Berkshire Swash und Lora stehen unter der SIL Open Font License (`assets/fonts`).
Alle Klänge erzeugt `tools/make_audio.py`; die Melodie ist „O Tannenbaum" (gemeinfrei).
