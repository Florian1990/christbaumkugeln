# Argon2 für Godot

Stellt die [Argon2-Referenzimplementierung](https://github.com/P-H-C/phc-winner-argon2) (Lizenz CC0
oder Apache 2.0) als Klasse `Argon2` bereit. Im Repository liegt nur die Anbindung `src/extension.c`.

`build.sh` lädt Argon2 von GitHub, prüft es gegen die im Skript hinterlegte Prüfsumme und baut die
Bibliotheken für Linux und Windows (x86_64) nach `bin/`. Die Godot-Schnittstelle dafür erzeugt das
installierte Godot. Für eine neuere Version dort `version` und `checksum` ändern.

In der Web-Version übernimmt `web/argon2.js` diese Aufgabe mit der JavaScript-Bibliothek noble-hashes und
liefert dieselben Hashes.

Für Android muss die Bibliothek zusätzlich mit dem Android-NDK für `arm64` gebaut und in
`argon2.gdextension` eingetragen werden.
