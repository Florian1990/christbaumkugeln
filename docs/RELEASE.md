# Neue Version veröffentlichen

1. `config/version` in `project.godot` erhöhen (Regeln: [VERSIONING.md](VERSIONING.md)) und in
   `CHANGELOG.md` einen Abschnitt `## <Version>` schreiben. Er wird zum Text der Veröffentlichung.
2. Nach `main` übernehmen.
3. Auf GitHub *Actions → Release → Run workflow* wählen.

`.github/workflows/release.yml` testet und baut, legt die Flatpak-Paketquelle auf GitHub Pages und
veröffentlicht MSI, ZIP-Dateien und winget-Manifeste als Release mit dem Tag `v<Version>`. Den Tag
nicht selbst setzen: Gibt es ihn schon, bricht der Ablauf ab.

Vorabversionen wie `4.0.0-beta.1` sind nicht vorgesehen: Eine MSI kennt nur drei Zahlen.

## Einmalig einrichten

1. **Repository öffentlich machen**: *Settings → General → Change visibility*. Vorher finden die Spiele
   keine Updates.
2. **GitHub Pages**: *Settings → Pages → Source: GitHub Actions*.
3. **Schlüssel für die Flatpak-Paketquelle** erzeugen:

   ```sh
   gpg --quick-generate-key "Christbaumkugeln Flatpak" default default never
   gpg --armor --export-secret-keys "Christbaumkugeln Flatpak"
   ```

   Beim ersten Befehl das Passwort leer lassen, sonst kann der Ablauf den Schlüssel nicht benutzen. Die
   Ausgabe des zweiten unter *Settings → Secrets and variables → Actions* als `FLATPAK_GPG_KEY`
   speichern.

   Den Schlüssel zusätzlich sicher aufbewahren und nie ins Repository legen. Geht er verloren, bekommen
   installierte Flatpaks keine Updates mehr und müssen neu installiert werden.

## Wie Updates ankommen

- **Flatpak**: GNOME Software oder `flatpak update` holen sie aus der Paketquelle auf GitHub Pages. Diese
  enthält immer nur die neueste Version. Das Spiel selbst hat keinen Netzzugriff.
- **Windows**: Das Spiel fragt die GitHub-API höchstens einmal am Tag (`scripts/updater.gd`) und startet
  die geladene MSI nur, wenn ihre SHA-256-Prüfsumme mit der Angabe von GitHub übereinstimmt.
- Den `UpgradeCode` in `installer/christbaumkugeln.wxs` und die Flatpak-Kennung
  `io.github.florian1990.Christbaumkugeln` nie ändern, sonst gilt die neue Version als anderes Programm.

Die Laufzeitumgebung in `flatpak/metadata` wird etwa zwei Jahre lang gepflegt und muss danach auf eine
neuere Ausgabe umgestellt werden.

## winget

winget kann keine Paketquelle nutzen, die nur aus Dateien auf GitHub Pages besteht. Das Spiel gehört
deshalb in das öffentliche Verzeichnis [winget-pkgs](https://github.com/microsoft/winget-pkgs):

1. Im Release `winget-<Version>.zip` herunterladen und entpacken.
2. Unter Windows prüfen: `winget validate <Ordner>`.
3. Den Ordner als `manifests/f/Florian1990/Christbaumkugeln/<Version>` per Pull Request einreichen, oder
   `wingetcreate submit <Ordner>` benutzen. Microsoft prüft jede Einreichung.

Nach der Aufnahme genügt `winget install Florian1990.Christbaumkugeln`. Jede neue Version muss wieder
eingereicht werden; unabhängig davon aktualisiert sich das Spiel weiterhin selbst.
