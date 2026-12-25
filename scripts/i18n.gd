extends Node
## Autoload: the texts of the user interface. Order: German, English.

const LANGUAGES: Array[String] = ["de", "en"]
const TEXTS := {
	"APP": ["Christbaumkugeln", "Christmas Ornaments"],
	"OK": ["In Ordnung", "OK"],
	"CANCEL": ["Abbrechen", "Cancel"],
	"SAVE": ["Speichern", "Save"],
	"CLOSE": ["Schließen", "Close"],
	"DELETE": ["Löschen", "Delete"],

	"LOGBOOK": ["Logbuch", "Logbook"],
	"LOGBOOK_EMPTY": ["Noch keine Kugel abgenommen.\nTippe eine Kugel am Baum an!",
		"No ornament taken yet.\nTap an ornament on the tree!"],
	"DATE": ["{day}. {month} {year}, {time} Uhr", "{month} {day}, {year}, {time}"],
	"MONTHS": ["Januar,Februar,März,April,Mai,Juni,Juli,August,September,Oktober,November,Dezember",
		"January,February,March,April,May,June,July,August,September,October,November,December"],

	"WELCOME": ["Am Baum hängen noch keine Kugeln. Lege in der Verwaltung eine Kiste mit Texten an oder importiere eine.",
		"There are no ornaments on the tree yet. Make a box with texts in the management, or import one."],
	"WELCOME_BUTTON": ["Zur Verwaltung", "Open the management"],
	"FINISHED": ["Alle Kugeln sind abgenommen. Im Logbuch kannst du alles nachlesen.",
		"All ornaments have been taken. You can read everything again in the logbook."],

	"TODAY_TITLE": ["Heute schon eine Kugel", "Already one today"],
	"TODAY_TEXT": ["Du hast heute bereits eine Kugel abgenommen. Möchtest du trotzdem noch eine?",
		"You have already taken an ornament today. Would you like another one anyway?"],
	"TODAY_WAIT": ["Bis morgen warten", "Wait until tomorrow"],
	"TODAY_TAKE": ["Trotzdem abnehmen", "Take it anyway"],

	"SETTINGS": ["Einstellungen", "Settings"],
	"LANGUAGE": ["Sprache", "Language"],
	"LANGUAGE_SYSTEM": ["Wie im System", "Same as system"],
	"MUSIC": ["Musik", "Music"],
	"SOUND": ["Klänge", "Sounds"],

	"UPDATES": ["Updates", "Updates"],
	"UPDATE_CHECK": ["Jetzt suchen", "Check now"],
	"UPDATE_AUTOMATIC": ["Einmal am Tag nach Updates suchen", "Look for updates once a day"],
	"UPDATE_CHECKING": ["Suche nach Updates …", "Looking for updates …"],
	"UPDATE_CURRENT": ["Das Spiel ist aktuell.", "The game is up to date."],
	"UPDATE_AVAILABLE": ["Version {new} ist verfügbar.", "Version {new} is available."],
	"UPDATE_OFFLINE": ["Keine Verbindung zu GitHub.", "No connection to GitHub."],
	"UPDATE_TITLE": ["Neue Version", "New version"],
	"UPDATE_TEXT": ["Version {new} ist da, installiert ist {old}. Das Spiel wird für das Update kurz geschlossen und danach wieder geöffnet. Texte und Fortschritt bleiben erhalten.",
		"Version {new} is here, you have {old}. The game closes for the update and opens again afterwards. Texts and progress are kept."],
	"UPDATE_MAJOR": ["Danach können ältere Versionen des Spiels deinen Spielstand und neue Exportdateien nicht mehr öffnen.",
		"Afterwards, older versions of the game cannot open your saved game and new exports any more."],
	"UPDATE_START": ["Jetzt aktualisieren", "Update now"],
	"UPDATE_LATER": ["Später", "Later"],
	"UPDATE_LOADING": ["Das Update wird heruntergeladen …", "Downloading the update …"],
	"UPDATE_FAILED": ["Das Update konnte nicht heruntergeladen oder gestartet werden.", "The update could not be downloaded or started."],

	"INSTALL": ["Auf dem Gerät installieren", "Install on this device"],
	"INSTALL_WHY": ["Mit einem eigenen Symbol startet das Spiel wie eine App, auch ohne Internet. Installiere es am besten vor dem ersten Spielen: Auf manchen Geräten hat das installierte Spiel einen eigenen Spielstand, und der im Browser kann nach längerer Pause verloren gehen.",
		"With an icon of its own the game starts like an app, even without internet. Best install it before you play for the first time: on some devices the installed game has its own saved game, and the one in the browser may get lost after a longer break."],
	"INSTALL_IOS": ["Tippe in Safari auf „Teilen“ und dann auf „Zum Home-Bildschirm“. Spiele danach über das neue Symbol.",
		"Tap “Share” in Safari and then “Add to Home Screen”. Afterwards, play with the new icon."],
	"INSTALL_MENU": ["Wähle im Menü des Browsers „App installieren“ oder „Zum Startbildschirm hinzufügen“.",
		"Choose “Install app” or “Add to Home screen” in the menu of the browser."],
	"NOT_KEPT": ["Dieser Browser speichert nichts, vielleicht wegen eines privaten Fensters. Beim Schließen geht der Spielstand verloren.",
		"This browser keeps nothing, perhaps because of a private window. The saved game is lost when you close it."],

	"MANAGE": ["Verwaltung", "Manage"],
	"TAB_BOXES": ["Kisten", "Boxes"],
	"TAB_FILES": ["Schutz und Dateien", "Protection and files"],
	"BOX_NEW": ["Neue Kiste", "New box"],
	"BOX_NAME": ["Kiste {n}", "Box {n}"],
	"BOX_EDIT": ["Kiste bearbeiten", "Edit box"],
	"BOX_NAME_LABEL": ["Name der Kiste", "Name of the box"],
	"BOX_NAME_HINT": ["Steht nur in der Verwaltung. Wer die Kiste geschenkt bekommt, sieht ihn auch.",
		"Only shown in the management. Whoever is given the box sees it, too."],
	"BOX_DELETE": ["Kiste löschen", "Delete box"],
	"BOX_DELETE_ASK": ["„{name}“ mit allen Texten löschen? Das lässt sich nicht rückgängig machen. Das Logbuch bleibt erhalten.",
		"Delete “{name}” with all its texts? This cannot be undone. The logbook is kept."],
	"BOXES_EMPTY": ["Noch keine Kisten. Eine Kiste enthält die Texte, aus denen Kugeln am Baum werden.",
		"No boxes yet. A box holds the texts that become ornaments on the tree."],
	"HANG": ["An den Baum", "Put on the tree"],
	"BADGE_ACTIVE": ["hängt am Baum", "on the tree"],
	"BADGE_LOCKED": ["verschlossen", "locked"],
	"BADGE_PROGRESS": ["{n} von {all} gezogen", "{n} of {all} drawn"],

	"TAB_TEXTS": ["Texte", "Texts"],
	"TAB_RULES": ["Regeln", "Rules"],
	"TEXTS_EMPTY": ["Noch keine Texte.", "No texts yet."],
	"TEXT_ADD": ["Neuer Text", "New text"],
	"TEXT_NEW": ["Neuer Text", "New text"],
	"TEXT_EDIT": ["Text {n}", "Text {n}"],
	"TEXT_PLACEHOLDER": ["Was soll beim Abnehmen der Kugel erscheinen?",
		"What should appear when the ornament is taken?"],
	"TEXT_DELETE": ["Text {n} wirklich löschen?", "Really delete text {n}?"],
	"TEXT_DISCARD": ["Änderungen verwerfen?", "Discard your changes?"],
	"DISCARD": ["Verwerfen", "Discard"],
	"RETURNS": ["Kugel kommt zurück an den Baum und kann erneut gezogen werden",
		"Ornament returns to the tree and can be drawn again"],
	"REQUIRES": ["Erst ziehen, wenn alle diese Texte schon gezogen wurden:",
		"Only draw once all of these texts have been drawn:"],
	"REQUIRES_NONE": ["Es gibt noch keine anderen Texte.", "There are no other texts yet."],
	"REQUIRES_OFF": ["Abhängigkeiten lassen sich festlegen, wenn unter „Regeln“ die Reihenfolge „Abhängigkeiten“ gewählt ist.",
		"Dependencies can be set when the order “Dependencies” is selected under “Rules”."],
	"BADGE_DRAWN": ["schon gezogen", "already drawn"],
	"BADGE_RETURNS": ["kommt zurück", "returns"],
	"BADGE_REQUIRES": ["nach Text {n}", "after text {n}"],

	"ORDER": ["Reihenfolge der Texte", "Order of the texts"],
	"ORDER_RANDOM": ["Zufällig", "Random"],
	"ORDER_FIXED": ["Feste Reihenfolge", "Fixed order"],
	"ORDER_DEPENDENCIES": ["Abhängigkeiten", "Dependencies"],
	"ORDER_RANDOM_HINT": ["Jede Kugel bringt irgendeinen noch nicht gezogenen Text.",
		"Every ornament brings any text that has not been drawn yet."],
	"ORDER_FIXED_HINT": ["Die Texte erscheinen in der Reihenfolge der Liste, egal welche Kugel gewählt wird.",
		"The texts appear in list order, no matter which ornament is chosen."],
	"ORDER_DEPENDENCIES_HINT": ["Zufällig, aber ein Text kommt erst, wenn die dafür festgelegten Texte schon gezogen wurden.",
		"Random, but a text only comes up once the texts it depends on have been drawn."],

	"PIN": ["PIN für dieses Gerät", "PIN of this device"],
	"PIN_HINT": ["Nur wer sie kennt, kommt in die Verwaltung. So weiß der Spieler nicht, welche Kiste am Baum hängt, und liest keine Texte vorab. Mit PIN werden alle Texte verschlüsselt gespeichert. Das schützt vor zufälligem Mitlesen, nicht vor Technikkundigen.",
		"Only those who know it can open the management. So the player does not know which box is on the tree and reads no texts in advance. With a PIN all texts are stored encrypted. This protects from accidental reading, not from experts."],
	"PIN_TITLE": ["PIN oder Passwort", "PIN or password"],
	"PIN_SET": ["PIN festlegen", "Set PIN"],
	"PIN_CHANGE": ["PIN ändern", "Change PIN"],
	"PIN_REMOVE": ["PIN entfernen", "Remove PIN"],
	"PIN_ENTER": ["Bitte gib die PIN oder das Passwort ein.", "Please enter the PIN or password."],
	"PIN_NEW": ["Neue PIN oder neues Passwort", "New PIN or password"],
	"PIN_REPEAT": ["Wiederholen", "Repeat"],
	"PIN_WRONG": ["Das stimmt leider nicht.", "That is not right."],
	"PIN_CHECKING": ["Einen Moment bitte …", "One moment please …"],
	"PIN_FORMAT": ["Bitte mindestens 4 Zeichen eingeben.", "Please enter at least 4 characters."],
	"PIN_ADVICE": ["Mindestens 4 Zeichen, länger ist sicherer. Ohne PIN kommt niemand mehr in die Verwaltung, also gut merken!",
		"At least 4 characters, longer is safer. Without the PIN nobody can open the management any more, so remember it well!"],
	"PIN_BOX": ["Diese Kiste ist verschlossen. Bitte gib die PIN oder das Passwort des Absenders ein.",
		"This box is locked. Please enter the PIN or password of the sender."],
	"PIN_BOX_ADOPT": ["Diese Kiste ist verschlossen. Bitte gib die PIN oder das Passwort des Absenders ein. Danach gilt für sie die PIN dieses Geräts.",
		"This box is locked. Please enter the PIN or password of the sender. After that, the PIN of this device applies to it."],
	"PROTECT_TITLE": ["Texte schützen", "Protect the texts"],
	"PROTECT": ["Soll der Spieler die Texte nicht vorab lesen, lege eine PIN oder ein Passwort fest. Die Verwaltung öffnet sich dann nur noch damit, und alle Texte werden verschlüsselt gespeichert.",
		"If the player should not read the texts in advance, set a PIN or password. The management then only opens with it, and all texts are stored encrypted."],
	"PROTECT_NOT": ["Ohne Schutz fortfahren", "Continue without protection"],
	"PIN_MISMATCH": ["Die beiden Eingaben sind verschieden.", "The two entries differ."],

	"FILES": ["Kisten weitergeben", "Pass on boxes"],
	"FILES_HINT": ["Exportiere Kisten in eine Datei und importiere sie auf einem anderen Gerät. Fortschritt und Logbuch bleiben hier. Mit PIN ist die Datei verschlüsselt und die Kiste auch dort verschlossen.",
		"Export boxes to a file and import it on another device. Progress and logbook stay here. With a PIN the file is encrypted, and the box is locked there as well."],
	"EXPORT": ["Exportieren", "Export"],
	"IMPORT": ["Importieren", "Import"],
	"FILE_NAME": ["christbaumkugeln.json", "ornaments.json"],
	"FILE_FILTER": ["Kisten mit Christbaumkugeln", "Boxes of ornaments"],
	"EXPORT_DONE": ["Der Export ist fertig. Die Datei ist verschlüsselt, die Kisten sind mit ihrer PIN verschlossen.",
		"The export is finished. The file is encrypted, and the boxes are locked with their PIN."],
	"EXPORT_OPEN": ["Der Export ist fertig. Mindestens eine Kiste hat keine PIN, ihre Texte kann jeder ansehen.",
		"The export is finished. At least one box has no PIN, anyone can view its texts."],
	"EXPORT_CHOOSE": ["Welche Kisten sollen in die Datei?", "Which boxes should go into the file?"],
	"EXPORT_FAILED": ["Die Datei konnte nicht geschrieben werden.", "The file could not be written."],
	"IMPORT_FAILED": ["Diese Datei enthält keine Kisten mit Christbaumkugeln.",
		"This file does not contain boxes of ornaments."],
	"IMPORT_NEWER": ["Diese Datei stammt aus einer neueren Version des Spiels. Bitte aktualisiere zuerst das Spiel.",
		"This file comes from a newer version of the game. Please update the game first."],
	"IMPORT_DONE": ["Neu in der Verwaltung: {names}", "New in the management: {names}"],
	"IMPORT_LOCKED": ["Verschlossene Kisten lassen sich spielen. Zum Ansehen und Bearbeiten der Texte braucht es die PIN des Absenders.",
		"Locked boxes can be played. Viewing and editing their texts takes the PIN of the sender."],

	"RESET": ["Von vorn beginnen", "Start over"],
	"RESET_HINT": ["Hängt alle Kugeln wieder an den Baum. Die Texte bleiben erhalten, auf Wunsch auch die Einträge im Logbuch.",
		"Puts all ornaments back on the tree. The texts are kept, and so are the entries in the logbook if you like."],
	"RESET_ASK": ["Wirklich alle Kugeln zurückhängen?", "Really put all ornaments back?"],
	"RESET_LOGBOOK": ["Auch die Einträge dieser Kiste aus dem Logbuch löschen", "Also delete the entries of this box from the logbook"],

	"BLOCKED_TITLE": ["Bitte aktualisieren", "Please update"],
	"BLOCKED": ["Der Spielstand stammt aus einer neueren Version des Spiels oder ließ sich nicht sichern. Damit nichts verloren geht, bleibt er unverändert. Bitte aktualisiere das Spiel.",
		"The saved game comes from a newer version of the game or could not be backed up. It is left untouched so that nothing gets lost. Please update the game."],
	"INCOMPLETE_TITLE": ["Programm unvollständig", "Program incomplete"],
	"INCOMPLETE": ["Neben dem Programm fehlt die Argon2-Bibliothek. Bitte entpacke alle Dateien des Spiels in denselben Ordner.",
		"The Argon2 library is missing next to the program. Please unpack all files of the game into the same folder."],
	"QUIT": ["Beenden", "Quit"],
	"RELOAD": ["Neu laden", "Reload"],
	"SAVE_FAILED": ["Der Spielstand konnte nicht gespeichert werden. Ist der Datenträger voll oder schreibgeschützt?",
		"The game could not be saved. Is the disk full or read-only?"],
}


func _enter_tree() -> void:
	for i in LANGUAGES.size():
		var translation := Translation.new()
		translation.locale = LANGUAGES[i]
		for key: String in TEXTS:
			translation.add_message(key, TEXTS[key][i])
		TranslationServer.add_translation(translation)


## "" follows the system; anything that is not German gets English.
func apply(language: String) -> void:
	var wanted := language if LANGUAGES.has(language) else OS.get_locale_language()
	TranslationServer.set_locale(wanted if LANGUAGES.has(wanted) else "en")


## "2026-12-01T08:15:00" -> "1. Dezember 2026, 08:15 Uhr"
func date(iso: String) -> String:
	if iso.length() < 16:
		return iso
	var months := tr("MONTHS").split(",")
	return tr("DATE").format({
		"day": iso.substr(8, 2).to_int(),
		"month": months[clampi(iso.substr(5, 2).to_int(), 1, 12) - 1],
		"year": iso.left(4),
		"time": iso.substr(11, 5),
	})
