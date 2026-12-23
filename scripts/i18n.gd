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

	"WELCOME": ["Am Baum hängen noch keine Kugeln. Für jeden Text, den du anlegst, erscheint eine.",
		"There are no ornaments on the tree yet. One appears for every text you add."],
	"WELCOME_BUTTON": ["Texte anlegen", "Add texts"],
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
	"UPDATE_HINT": ["Mit einem GitHub-Zugriffstoken sucht das Spiel einmal am Tag nach einer neuen Version. Ohne Token stellt es keine Verbindung her.",
		"With a GitHub access token the game looks for a new version once a day. Without one it never connects to the network."],
	"UPDATE_TOKEN": ["Token hier einfügen", "Paste the token here"],
	"UPDATE_TOKEN_REMOVE": ["Token entfernen", "Remove token"],
	"UPDATE_CHECK": ["Jetzt suchen", "Check now"],
	"UPDATE_UNKNOWN": ["Token ist gespeichert.", "The token is stored."],
	"UPDATE_CHECKING": ["Suche nach Updates …", "Looking for updates …"],
	"UPDATE_CURRENT": ["Das Spiel ist aktuell.", "The game is up to date."],
	"UPDATE_AVAILABLE": ["Version {new} ist verfügbar.", "Version {new} is available."],
	"UPDATE_BAD_TOKEN": ["Der Token ist ungültig oder abgelaufen. Bitte lass dir einen neuen geben.",
		"The token is invalid or has expired. Please ask for a new one."],
	"UPDATE_NO_ACCESS": ["Mit diesem Token ist keine Veröffentlichung zu finden. Vielleicht fehlt ihm der Zugriff.",
		"No release can be found with this token. It may lack access."],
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

	"MANAGE": ["Verwaltung", "Manage"],
	"TAB_TEXTS": ["Texte", "Texts"],
	"TAB_RULES": ["Regeln und Dateien", "Rules and files"],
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
	"REQUIRES_OFF": ["Abhängigkeiten lassen sich festlegen, wenn unter „Regeln und Dateien“ die Reihenfolge „Abhängigkeiten“ gewählt ist.",
		"Dependencies can be set when the order “Dependencies” is selected under “Rules and files”."],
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

	"PIN": ["PIN-Schutz der Verwaltung", "PIN protection"],
	"PIN_HINT": ["Damit niemand vorab die Texte liest. Sind die Dateien verschlüsselt, ist eine PIN Pflicht.", "So that nobody reads the texts in advance. Encrypted files require a PIN."],
	"PIN_TITLE": ["PIN oder Passwort", "PIN or password"],
	"PIN_SET": ["PIN festlegen", "Set PIN"],
	"PIN_CHANGE": ["PIN ändern", "Change PIN"],
	"PIN_REMOVE": ["PIN entfernen", "Remove PIN"],
	"PIN_ENTER": ["Bitte gib die PIN oder das Passwort ein.", "Please enter the PIN or password."],
	"PIN_NEW": ["Neue PIN oder neues Passwort", "New PIN or password"],
	"PIN_REPEAT": ["Wiederholen", "Repeat"],
	"PIN_WRONG": ["Das stimmt leider nicht.", "That is not right."],
	"PIN_FORMAT": ["Bitte mindestens 4 Zeichen eingeben.", "Please enter at least 4 characters."],
	"PIN_ADVICE": ["Mindestens 4 Zeichen, länger ist sicherer. Ohne PIN lassen sich die Texte nicht mehr bearbeiten, also gut merken!",
		"At least 4 characters, longer is safer. Without the PIN the texts can no longer be edited, so remember it well!"],
	"PIN_FILE": ["Bitte gib die PIN oder das Passwort der Datei ein.", "Please enter the PIN or password of the file."],
	"PROTECT_TITLE": ["Texte schützen", "Protect the texts"],
	"PROTECT": ["Damit der Spieler die Texte nicht vorab liest, werden sie verschlüsselt gespeichert und mit einer PIN oder einem Passwort geschützt.",
		"So that the player does not read them in advance, the texts are stored encrypted and protected by a PIN or password."],
	"PROTECT_NOT": ["Ohne Schutz fortfahren", "Continue without protection"],
	"PIN_MISMATCH": ["Die beiden Eingaben sind verschieden.", "The two entries differ."],

	"OBFUSCATE": ["Dateien vor Neugier schützen", "Protect files from curiosity"],
	"OBFUSCATE_OPTION": ["Texte und Abhängigkeiten verschlüsselt speichern", "Store texts and dependencies encrypted"],
	"OBFUSCATE_HINT": ["Gilt für den Spielstand und für exportierte Dateien. Schützt vor zufälligem Mitlesen, nicht vor Technikkundigen.",
		"Applies to the saved game and to exported files. Protects from accidental reading, not from experts."],

	"FILES": ["Texte weitergeben", "Pass on texts"],
	"FILES_HINT": ["Exportiere die Texte in eine Datei und importiere sie auf einem anderen Gerät. Der PIN-Schutz gilt auch dort.",
		"Export the texts to a file and import it on another device. The PIN protection applies there, too."],
	"EXPORT": ["Exportieren", "Export"],
	"IMPORT": ["Importieren", "Import"],
	"FILE_NAME": ["christbaum-texte.json", "ornament-texts.json"],
	"FILE_FILTER": ["Textsammlung", "Text collection"],
	"EXPORT_DONE": ["Die Texte wurden exportiert.", "The texts have been exported."],
	"EXPORT_FAILED": ["Die Datei konnte nicht geschrieben werden.", "The file could not be written."],
	"IMPORT_FAILED": ["Diese Datei enthält keine Christbaumkugel-Texte.", "This file does not contain ornament texts."],
	"IMPORT_NEWER": ["Diese Datei stammt aus einer neueren Version des Spiels. Bitte aktualisiere zuerst das Spiel.",
		"This file comes from a newer version of the game. Please update the game first."],
	"IMPORT_ASK": ["Die Datei enthält {n} Texte. Sollen sie die vorhandenen ersetzen oder dazukommen? Beim Ersetzen beginnt der Baum von vorn, das Logbuch bleibt erhalten.",
		"The file contains {n} texts. Should they replace the existing ones or be added? Replacing starts the tree afresh and keeps the logbook."],
	"IMPORT_REPLACE": ["Ersetzen", "Replace"],
	"IMPORT_APPEND": ["Hinzufügen", "Add"],
	"IMPORT_DONE": ["{n} Texte wurden importiert.", "{n} texts have been imported."],
	"IMPORT_LOCKED": ["{n} Texte wurden importiert. Sie sind mit der PIN oder dem Passwort aus der Datei geschützt.",
		"{n} texts have been imported. They are protected by the PIN or password from the file."],

	"RESET": ["Von vorn beginnen", "Start over"],
	"RESET_HINT": ["Hängt alle Kugeln wieder an den Baum und leert das Logbuch. Die Texte bleiben erhalten.",
		"Puts all ornaments back on the tree and empties the logbook. The texts are kept."],
	"RESET_ASK": ["Wirklich alle Kugeln zurückhängen und das Logbuch leeren?",
		"Really put all ornaments back and empty the logbook?"],

	"BLOCKED_TITLE": ["Bitte aktualisieren", "Please update"],
	"BLOCKED": ["Der Spielstand stammt aus einer neueren Version des Spiels oder ließ sich nicht sichern. Damit nichts verloren geht, bleibt er unverändert. Bitte aktualisiere das Spiel.",
		"The saved game comes from a newer version of the game or could not be backed up. It is left untouched so that nothing gets lost. Please update the game."],
	"INCOMPLETE_TITLE": ["Programm unvollständig", "Program incomplete"],
	"INCOMPLETE": ["Neben dem Programm fehlt die Argon2-Bibliothek. Bitte entpacke alle Dateien des Spiels in denselben Ordner.",
		"The Argon2 library is missing next to the program. Please unpack all files of the game into the same folder."],
	"QUIT": ["Beenden", "Quit"],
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
