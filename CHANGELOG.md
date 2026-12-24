# Änderungen

Versionen nach [SemVer](docs/VERSIONING.md).

## 3.3.0

- „Von vorn beginnen“ hängt die Kugeln zurück und behält das Logbuch. Geleert wird es nur noch, wenn man
  das eigens ankreuzt.

## 3.2.1

- Linux: Das als Flatpak installierte Spiel startet nun auch über das Startmenü.

## 3.2.0

- Linux: Installation und Updates als Flatpak, zum Beispiel über GNOME Software.
- Windows: Updates brauchen keinen GitHub-Token mehr. Die tägliche Suche ist eingeschaltet und lässt
  sich in den Einstellungen abschalten. Ein gespeicherter Token wird gelöscht.
- Das Spiel steht unter der MIT-Lizenz, den Paketen liegen nun auch die Lizenztexte von Godot bei.

## 3.1.0

- Windows: Installation als MSI, ohne Adminrechte und mit Eintrag im Startmenü.
- Windows: Das Spiel findet und installiert neue Versionen selbst, sobald in den Einstellungen ein
  GitHub-Token hinterlegt ist.

## 3.0.0

- PIN oder Passwort (auch Buchstaben und Sonderzeichen, bis 64 Zeichen) werden nur noch als
  Argon2id-Hash gespeichert. Bisherige PINs gelten weiter, ihre schwächeren Hashes werden ersetzt.
- Verschlüsselte Spielstände und Exportdateien verlangen eine PIN. Verschlüsselung abschalten sowie
  PIN ändern oder entfernen geht nur nach Eingabe der bisherigen.
- Dateien, in denen die PIN gelöscht oder ausgetauscht wurde, werden abgelehnt.
- Neben dem Programm liegt nun eine Bibliothek, die mitkopiert werden muss.
- Behoben: `Esc` schloss Fenster mit Eingabefeld nicht; Fehlermeldungen in der Konsole beim Speichern.

## 2.0.0

- Texte, Abhängigkeiten und PIN werden in Spielstand und Exportdateien verschlüsselt gespeichert
  (abschaltbar unter „Regeln und Dateien").
- Dateien aus 1.x werden automatisch übernommen. Version 1.x kann Dateien aus 2.x nicht öffnen und
  bittet um ein Update.

## 1.0.0

Erste Version für Linux und Windows.
