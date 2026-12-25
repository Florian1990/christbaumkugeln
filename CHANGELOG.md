# Änderungen

Versionen nach [SemVer](docs/VERSIONING.md).

## 4.2.1

- Browser und Handy: Bleibt der Ton nach dem Start oder nach einer Pause im Hintergrund hängen, weckt ihn das
  Spiel nach wenigen Sekunden von selbst. Bisher konnte es lange dauern, bis die Musik begann.
- Handy und Tablet: Der Cursor bleibt sichtbar, wenn die Bildschirmtastatur erscheint, und erneutes Tippen ins
  Textfeld schließt sie nicht mehr. Der Cursor ist außerdem breiter.

## 4.2.0

- Neu für **Handy, Tablet und Browser**: Das Spiel läuft unter
  <https://florian1990.github.io/christbaumkugeln/spielen/>, lässt sich von dort als App installieren und
  funktioniert danach auch ohne Internet. Updates kommen von selbst.
- Kisten lassen sich zwischen allen Geräten austauschen, auch verschlossene. Das Dateiformat bleibt gleich.

## 4.1.0

- Die Liste der Texte zeigt längere Texte vollständig, sehr lange lassen sich dort scrollen.

## 4.0.0

- Mehrere **Kisten** mit Christbaumkugeln: In der Verwaltung lassen sie sich anlegen, benennen und an den
  Baum hängen. Jede behält ihren Fortschritt, das Logbuch ist gemeinsam. Der bisherige Spielstand wird zur
  ersten Kiste.
- Eine Exportdatei kann mehrere Kisten enthalten. Ein Import legt immer neue Kisten an und ersetzt nichts mehr.
- Die PIN gilt für das Gerät und schützt auch, welche Kiste am Baum hängt. Geschenkte Kisten bleiben mit der
  PIN des Absenders verschlossen, lassen sich aber ohne PIN auswählen, spielen und löschen.
- Mit PIN wird immer verschlüsselt, ohne PIN nie. Die eigene Einstellung dafür entfällt.
- „Von vorn beginnen“ löscht auf Wunsch nur die Logbucheinträge der jeweiligen Kiste.
- Dateien aus früheren Versionen werden übernommen. Version 3.x kann Dateien aus 4.x nicht öffnen und bittet
  um ein Update.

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
