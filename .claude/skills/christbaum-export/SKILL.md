---
name: christbaum-export
description: Erstellt importierbare Exportdateien (JSON) mit Texten für das Spiel Christbaumkugeln. Verwenden, wenn jemand Texte, Rätsel, Gutscheine oder einen Adventskalender für den Christbaum schreiben, vorhandene Texte in eine Importdatei umwandeln oder eine solche Datei ändern möchte. Creates importable text files for the game Christbaumkugeln.
license: MIT
compatibility: Benötigt Python 3.8 oder neuer, sonst nichts.
---

# Exportdatei für Christbaumkugeln erstellen

Ergebnis ist eine JSON-Datei, die das Spiel ab Version 4.0.0 unter *Verwaltung* über
*Importieren* einliest, auch in allen späteren Versionen. Ältere Versionen bitten um ein Update. Das Spiel
selbst wird zum Erstellen nicht gebraucht.

Eine Datei enthält eine oder mehrere **Kisten** mit Christbaumkugeln. Jede hat einen Namen, eine eigene
Reihenfolge und eigene Texte. Am Baum hängt immer nur eine, gewählt wird sie in der Verwaltung.

## Ablauf

1. **Klären**, was aus der Anfrage nicht hervorgeht: für wen, Anlass, Sprache, Anzahl der Texte. Pro Text
   hängt eine Kugel am Baum, für einen Adventskalender also 24. Fehlt nur Nebensächliches, sinnvoll
   annehmen und die Annahme nennen. Mehrere Kisten nur, wenn die Texte getrennt gespielt werden sollen,
   etwa für verschiedene Personen oder Anlässe; sonst eine.
2. **Texte schreiben** oder die gelieferten unverändert übernehmen. Sie erscheinen auf einer Karte, ein bis
   vier Sätze passen gut. Nur reiner Text und `\n`, Markdown und BBCode zeigt das Spiel nicht an.
3. **Reihenfolge wählen** (`mode`), für jede Kiste einzeln:

   | Wert | Wirkung |
   | --- | --- |
   | `random` | zufällig (Voreinstellung) |
   | `fixed` | in der Reihenfolge der Liste |
   | `dependencies` | zufällig, aber ein Text erst nach allen Texten in `requires` |

4. **Entwurf speichern**, außerhalb des Repositorys oder in einem temporären Ordner:

   ```json
   {
     "boxes": [
       {
         "name": "Advent für Anna",
         "mode": "dependencies",
         "texts": [
           {"text": "Rätsel: Ich habe Nadeln, kann aber nicht nähen. Wer bin ich?"},
           {"text": "Lösung: der Christbaum!", "requires": [1]},
           {"text": "Gutschein: einmal Plätzchen naschen.", "returns": true}
         ]
       },
       {
         "name": "Silvester",
         "texts": [{"text": "Worauf freust du dich im neuen Jahr?"}]
       }
     ]
   }
   ```

   - `name`: höchstens 60 Zeichen, bei mehreren Kisten verschieden. Er steht nur in der Verwaltung, aber
     auch die beschenkte Person sieht ihn dort, also nichts verraten. Fehlt er, nimmt das Spiel den
     Dateinamen.
   - `returns` (Voreinstellung `false`): Die Kugel kommt zurück und kann erneut gezogen werden.
   - `requires` (Voreinstellung `[]`): Positionen in der Liste derselben Kiste, **ab 1 gezählt**. Nur bei
     `dependencies` wirksam. Kreise sind nicht erlaubt.
5. **Exportdatei erzeugen**. Das Skript liegt im Ordner dieser `SKILL.md`:

   ```sh
   python3 <Ordner dieser SKILL.md>/scripts/make_export.py entwurf.json christbaum-texte.json
   ```

   Es prüft den Entwurf, ergänzt die Kopfdaten und meldet Fehler mit der Nummer von Kiste und Text. Fehler
   im Entwurf beheben und erneut ausführen. Eine vorhandene Datei überschreibt es nur mit `--force`; das nur
   verwenden, wenn sie aus dieser Aufgabe stammt oder der Nutzer zustimmt.
6. **Übergeben**: Pfad und je Kiste Name, Anzahl der Texte und Reihenfolge nennen, dazu den Hinweis
   zum Schutz unten.

Bei nur einer Kiste darf der Entwurf `boxes` weglassen und `name`, `mode` und `texts` direkt enthalten.

## Vorhandene Datei ändern

Eine unverschlüsselte Exportdatei kann direkt als Entwurf dienen, auch eine aus einer älteren Version. Beim
Einfügen, Löschen oder Verschieben von Texten alle Positionen in `requires` dieser Kiste anpassen. Der Import
legt immer neue Kisten an; die alte Fassung löscht der Nutzer selbst.

Enthält die Datei `{"sealed": …}` oder eine PIN, lehnt das Skript sie ab. Den Schutz nicht umgehen, sondern
den Nutzer bitten, im Spiel die PIN zu entfernen und die Kisten neu zu exportieren.

## Schutz vor Neugier

Die erzeugte Datei ist lesbar und enthält keine PIN. Soll die beschenkte Person nichts vorab lesen:
Datei im eigenen Spiel importieren, dort eine PIN festlegen und wieder exportieren. Diese zweite Datei
ist verschlüsselt und wird weitergegeben. Beim Exportieren nur die Kisten auswählen, die in die Datei sollen.

Signatur, `sealed` und PIN nie selbst erzeugen und keine PIN im Chat erfragen.

## Ohne Python

Lassen sich keine Skripte ausführen, die Datei direkt als UTF-8 schreiben: den Entwurf mit diesen
Kopfdaten vor `boxes`. Bei jeder Kiste `name`, `mode` und `texts` angeben, bei jedem Text `text`, `returns`
und `requires`. Positionen und Kreise dann selbst prüfen und sagen, dass die Datei nicht maschinell geprüft ist.

```json
"game": "christbaumkugeln",
"kind": "texts",
"version": "4.0.0",
```

`version` bezeichnet das Dateiformat und bleibt `4.0.0`, auch wenn das Spiel neuer ist.
