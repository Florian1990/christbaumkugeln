# Neue Version veröffentlichen

1. `config/version` in `project.godot` erhöhen (Regeln: [VERSIONING.md](VERSIONING.md)) und in
   `CHANGELOG.md` einen Abschnitt `## <Version>` schreiben. Er wird zum Text der Veröffentlichung.
2. Nach `main` übernehmen.
3. Auf GitHub *Actions → Release → Run workflow* wählen.

`.github/workflows/release.yml` testet und baut, legt die Flatpak-Paketquelle und die Web-Version auf GitHub Pages und
veröffentlicht MSI und ZIP-Dateien als Release mit dem Tag `v<Version>`. Den Tag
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
- **Browser und Handy**: Beim Start vergleicht der Browser `spielen/sw.js` mit seiner Kopie. Gibt es eine neue
  Version, lädt er die geänderten Dateien im Hintergrund und prüft ihre SHA-256-Prüfsummen. Beim nächsten
  Start wechselt `web/start.js` zu ihr, ein laufendes Spiel bleibt ungestört.
- **Windows**: Das Spiel fragt die GitHub-API höchstens einmal am Tag (`scripts/updater.gd`) und startet
  die geladene MSI nur, wenn ihre SHA-256-Prüfsumme mit der Angabe von GitHub übereinstimmt.
- Den `UpgradeCode` in `installer/christbaumkugeln.wxs` und die Flatpak-Kennung
  `io.github.florian1990.Christbaumkugeln` nie ändern, sonst gilt die neue Version als anderes Programm.
- Ebenso bleiben für die Web-Version: der Ordner `spielen` auf GitHub Pages, die `id` in
  `web/manifest.webmanifest`, der Name `sw.js` und `config/custom_user_dir_name` in `project.godot`. Sonst
  finden installierte Apps keine Updates oder ihren Spielstand nicht mehr. Auch ein anderer Kontoname oder
  eine eigene Domain bedeutet für den Browser: neues Spiel, leerer Spielstand.

## Nach der ersten Veröffentlichung der Web-Version prüfen

Was die Tests in Chromium nicht zeigen, einmal auf echten Geräten (iPhone und Android):

- installieren, im Flugmodus starten
- PIN mit der Bildschirmtastatur eingeben: Bleibt das Feld sichtbar, wie lange dauert die Prüfung?
- Datei importieren, zum Beispiel aus einem Messenger, und exportieren
- Ton hörbar, Musik schweigt im Hintergrund, Knöpfe nicht unter der Kameraaussparung

Die Laufzeitumgebung in `flatpak/metadata` wird etwa zwei Jahre lang gepflegt und muss danach auf eine
neuere Ausgabe umgestellt werden.
