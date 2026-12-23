# Neue Version veröffentlichen

1. `config/version` in `project.godot` erhöhen (Regeln: [VERSIONING.md](VERSIONING.md)) und in
   `CHANGELOG.md` einen Abschnitt `## <Version>` schreiben. Er wird zum Text der Veröffentlichung.
2. Nach `main` übernehmen, dann den Tag setzen:

   ```sh
   git tag v3.1.0 && git push origin v3.1.0
   ```

3. `.github/workflows/release.yml` testet, baut und veröffentlicht MSI und ZIP-Dateien. Passen Tag,
   `project.godot` und `CHANGELOG.md` nicht zusammen, bricht es ab.

Installierte Spiele mit Token bieten die Version beim nächsten Start an, höchstens einmal am Tag.
Vorabversionen wie `4.0.0-beta.1` sind nicht vorgesehen: Eine MSI kennt nur drei Zahlen, und das
Spiel bietet sie nicht als Update an.

Den `UpgradeCode` in `installer/christbaumkugeln.wxs` nie ändern, sonst installiert Windows die neue
Version neben der alten.

## Token für die Spieler

Das Repository ist privat, deshalb braucht jeder Spieler einen Token. Auf GitHub unter
*Settings → Developer settings → Personal access tokens → Fine-grained tokens*:

- **Repository access**: *Only select repositories*, nur `christbumkugeln`
- **Permissions**: *Contents: Read-only*, sonst nichts
- **Expiration**: Danach meldet das Spiel, dass ein neuer Token nötig ist.

Am besten ein Token je Person, dann lässt er sich einzeln widerrufen. Wer ihn hat, kann das ganze
Repository lesen, auch den Quellcode.

Das Spiel verschlüsselt den Token mit DPAPI für das Windows-Konto und legt ihn in
`%APPDATA%\Christbaumkugeln\updates.json` ab, nicht in Spielstand oder Exportdateien. Es schickt ihn nur
an `api.github.com`. Die heruntergeladene MSI startet nur, wenn ihre SHA-256-Prüfsumme mit der
Angabe von GitHub übereinstimmt.
