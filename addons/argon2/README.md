# Argon2 für Godot

Stellt die [Argon2-Referenzimplementierung](https://github.com/P-H-C/phc-winner-argon2) (Version
20190702, unverändert in `src/argon2`, Lizenz CC0 oder Apache 2.0) als Klasse `Argon2` bereit.
Die Anbindung steht in `src/extension.c`. Unter Windows gibt es dort zusätzlich `UserSecret`: Geheimnisse, die das
Spiel wieder lesen muss, verschlüsselt mit DPAPI für das angemeldete Windows-Konto.

`bin/` enthält die fertigen Bibliotheken für Linux und Windows (x86_64). `build.sh` baut sie neu.
Für Android müssen sie zusätzlich mit dem Android-NDK für `arm64` gebaut und in
`argon2.gdextension` eingetragen werden.
