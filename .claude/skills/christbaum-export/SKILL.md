---
name: christbaum-export
description: Erstellt importierbare Exportdateien (JSON) mit Texten für das Spiel Christbaumkugeln. Verwenden, wenn jemand Texte, Rätsel, Gutscheine oder einen Adventskalender für den Christbaum schreiben, vorhandene Texte in eine Importdatei umwandeln oder eine solche Datei ändern möchte. Creates importable text files for the game Christbaumkugeln.
license: MIT
compatibility: Benötigt Python 3.8 oder neuer, sonst nichts.
---

# Exportdatei für Christbaumkugeln erstellen

Ergebnis ist eine JSON-Datei, die das Spiel ab Version 3.0.0 unter *Verwaltung* über
*Importieren* einliest,
auch in allen späteren Versionen. Das Spiel selbst wird dafür nicht gebraucht.

## Ablauf

1. **Klären**, was aus der Anfrage nicht hervorgeht: für wen, Anlass, Sprache, Anzahl der Texte. Pro Text
   hängt eine Kugel am Baum, für einen Adventskalender also 24. Fehlt nur Nebensächliches, sinnvoll
   annehmen und die Annahme nennen.
2. **Texte schreiben** oder die gelieferten unverändert übernehmen. Sie erscheinen auf einer Karte, ein bis
   vier Sätze passen gut. Nur reiner Text und `\n`, Markdown und BBCode zeigt das Spiel nicht an.
3. **Reihenfolge wählen** (`mode`):

   | Wert | Wirkung |
   | --- | --- |
   | `random` | zufällig (Voreinstellung) |
   | `fixed` | in der Reihenfolge der Liste |
   | `dependencies` | zufällig, aber ein Text erst nach allen Texten in `requires` |

4. **Entwurf speichern**, außerhalb des Repositorys oder in einem temporären Ordner:

   ```json
   {
     "mode": "dependencies",
     "texts": [
       {"text": "Rätsel: Ich habe Nadeln, kann aber nicht nähen. Wer bin ich?"},
       {"text": "Lösung: der Christbaum!", "requires": [1]},
       {"text": "Gutschein: einmal Plätzchen naschen.", "returns": true}
     ]
   }
   ```

   - `returns` (Voreinstellung `false`): Die Kugel kommt zurück und kann erneut gezogen werden.
   - `requires` (Voreinstellung `[]`): Positionen in dieser Liste, **ab 1 gezählt**. Nur bei
     `dependencies` wirksam. Kreise sind nicht erlaubt.
5. **Exportdatei erzeugen**. Das Skript liegt im Ordner dieser `SKILL.md`:

   ```sh
   python3 <Ordner dieser SKILL.md>/scripts/make_export.py entwurf.json christbaum-texte.json
   ```

   Es prüft den Entwurf, ergänzt die Kopfdaten und meldet Fehler mit der Nummer des Textes. Fehler im
   Entwurf beheben und erneut ausführen. Eine vorhandene Datei überschreibt es nur mit `--force`; das nur
   verwenden, wenn sie aus dieser Aufgabe stammt oder der Nutzer zustimmt.
6. **Übergeben**: Pfad, Anzahl der Texte und Reihenfolge nennen, dazu den Hinweis zum Schutz unten.

Eine Datei ergibt im Spiel eine Kiste mit Christbaumkugeln. Der Dateiname wird ab Version 4 zu ihrem Namen,
also einen passenden wählen, der nichts verrät. Für mehrere Kisten mehrere Dateien erzeugen.

## Vorhandene Datei ändern

Eine unverschlüsselte Exportdatei mit einer einzelnen Kiste kann direkt als Entwurf dienen; ihr Name entfällt. Beim Einfügen, Löschen oder
Verschieben alle Positionen in `requires` anpassen. Enthält sie `{"sealed": …}` oder eine PIN, lehnt das
Skript sie ab. Den Schutz nicht umgehen, sondern den Nutzer bitten, im Spiel die PIN zu
entfernen und die Kiste neu zu exportieren.

## Schutz vor Neugier

Die erzeugte Datei ist lesbar und enthält keine PIN. Soll die beschenkte Person nichts vorab lesen:
Datei im eigenen Spiel importieren, dort eine PIN festlegen und wieder exportieren. Diese zweite Datei
ist verschlüsselt und wird weitergegeben. Vor Version 4 kann der Import vorhandene Texte ersetzen, dort also
*Hinzufügen* wählen oder die eigenen Texte vorher exportieren.

Signatur, `sealed` und PIN nie selbst erzeugen und keine PIN im Chat erfragen.

## Ohne Python

Lassen sich keine Skripte ausführen, die Datei direkt als UTF-8 schreiben: den Entwurf mit diesen
Kopfdaten vor `mode`, und bei jedem Text `text`, `returns` und `requires` angeben. Positionen und Kreise
dann selbst prüfen und sagen, dass die Datei nicht maschinell geprüft ist.

```json
"game": "christbaumkugeln",
"kind": "texts",
"version": "3.0.0",
```

`version` bezeichnet das Dateiformat und bleibt `3.0.0`, auch wenn das Spiel neuer ist.
