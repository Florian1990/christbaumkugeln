#!/usr/bin/env python3
"""Checks a draft with texts and writes a file the game Christbaumkugeln can import.

Usage: make_export.py [--force] DRAFT OUTPUT      (DRAFT "-" reads standard input)
"""
import argparse
import json
import sys

# The format this script writes, not the version of the game. Newer games migrate it, so it
# only changes together with the output below. See docs/VERSIONING.md.
FORMAT = "4.0.0"
MODES = ("random", "fixed", "dependencies")
HEADER = ("game", "kind", "version")
MAX_NAME = 60


def convert(draft):
    """Returns (export, problems). A draft without "boxes" is a single box."""
    if not isinstance(draft, dict) or not isinstance(draft.get("boxes", draft.get("texts")), list):
        return None, ['the draft must be an object with a list "texts" or "boxes"']
    if _is_protected(draft):
        return None, ["this file is protected, remove the PIN in the game and export again"]
    if draft.get("kind", "texts") != "texts":
        return None, ["this is not a collection of texts"]
    several = "boxes" in draft
    items = draft["boxes"] if several else [{key: draft[key] for key in draft if key not in HEADER}]
    if not items:
        return None, ["there are no boxes"]
    problems = ["unknown field: %s" % key for key in draft if several and key not in HEADER + ("boxes",)]
    boxes = []
    for number, item in enumerate(items, 1):
        found, box = _convert_box(item)
        problems += ["box %d: %s" % (number, problem) if several else problem for problem in found]
        boxes.append(box)
    return {"game": "christbaumkugeln", "kind": "texts", "version": FORMAT, "boxes": boxes}, problems


def _is_protected(draft):
    boxes = draft["boxes"] if "boxes" in draft else []
    return "signature" in draft or '"sealed"' in json.dumps(draft) \
        or any(isinstance(item, dict) and item.get("pin") for item in [draft] + boxes)


def _convert_box(item):
    if not isinstance(item, dict) or not isinstance(item.get("texts"), list):
        return ['must be an object with a list "texts"'], None
    if not item["texts"]:
        return ["there are no texts"], None
    problems = ["unknown field: %s" % key for key in item if key not in ("name", "mode", "texts", "pin")]
    name = item.get("name", "")
    if not isinstance(name, str) or any(ord(c) < 32 or 0xD800 <= ord(c) < 0xE000 for c in name):
        problems.append('"name" must be a single line of text')
    else:
        name = name.strip()
    mode = item.get("mode", "random")
    if mode not in MODES:
        problems.append("mode must be one of: " + ", ".join(MODES))
    texts = []
    for number, entry in enumerate(item["texts"], 1):
        found, text = _convert_text(entry, len(item["texts"]), number)
        problems += ["text %d: %s" % (number, problem) for problem in found]
        texts.append(text)
    if not problems:
        circle = _find_circle([text["requires"] for text in texts])
        if circle:
            problems.append("these texts wait for each other: " + " -> ".join(map(str, circle)))
    return problems, {"name": name, "mode": mode, "texts": texts}


def _convert_text(item, count, number):
    if not isinstance(item, dict):
        return ['must be an object like {"text": "..."}'], None
    problems = ["unknown field: %s" % key for key in item if key not in ("text", "returns", "requires")]
    text, returns, requires = item.get("text"), item.get("returns", False), item.get("requires", [])
    if not isinstance(text, str) or not text.strip():
        problems.append('"text" is missing or empty')
    else:
        text = text.replace("\r\n", "\n").strip()
        if any((ord(c) < 32 and c not in "\n\t") or 0xD800 <= ord(c) < 0xE000 for c in text):
            problems.append('"text" contains control characters')
    if not isinstance(returns, bool):
        problems.append('"returns" must be true or false')
    if not isinstance(requires, list) or any(type(position) is not int for position in requires):
        problems.append('"requires" must be a list of positions')
    else:
        for position in requires:
            if not 1 <= position <= count:
                problems.append("requires text %d, but there are only texts 1 to %d" % (position, count))
            elif position == number:
                problems.append("requires itself")
        requires = sorted(set(requires))
    return problems, {"text": text, "returns": returns, "requires": requires}


def _find_circle(requires):
    """Returns the positions of a circle, or []. Takes away what can be drawn until nothing is left."""
    waiting = {i: set(needs) for i, needs in enumerate(requires, 1)}
    while True:
        free = [i for i, needs in waiting.items() if not needs & waiting.keys()]
        if not free:
            break
        for i in free:
            del waiting[i]
    path = []
    current = min(waiting, default=None)
    while current is not None and current not in path:
        path.append(current)
        current = min(waiting[current] & waiting.keys())
    return path[path.index(current):] + [current] if path else []


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("draft")
    parser.add_argument("output")
    parser.add_argument("--force", action="store_true", help="overwrite OUTPUT")
    args = parser.parse_args()
    try:
        if args.draft == "-":
            content = sys.stdin.buffer.read()
        else:
            with open(args.draft, "rb") as file:
                content = file.read()
        draft = json.loads(content.decode("utf-8-sig"))
    except (OSError, ValueError) as error:
        sys.exit("Cannot read the draft: %s" % error)
    export, problems = convert(draft)
    if problems:
        sys.exit("Nothing written:\n- " + "\n- ".join(problems))
    try:
        with open(args.output, "w" if args.force else "x", encoding="utf-8", newline="\n") as file:
            json.dump(export, file, ensure_ascii=False, indent=2)
            file.write("\n")
    except FileExistsError:
        sys.exit("%s exists already, use --force to overwrite it" % args.output)
    except OSError as error:
        sys.exit("Cannot write: %s" % error)
    print("%s: %d box(es)" % (args.output, len(export["boxes"])))
    names = [box["name"] for box in export["boxes"]]
    for number, box in enumerate(export["boxes"], 1):
        print("- box %d, %s: %d texts, mode %s" % (
            number, '"%s"' % box["name"] if box["name"] else "named after the file", len(box["texts"]), box["mode"]))
        if box["mode"] != "dependencies" and any(text["requires"] for text in box["texts"]):
            print('  Note: "requires" has no effect unless mode is "dependencies"')
        if len(box["name"]) > MAX_NAME:
            print("  Note: the name is longer than the %d characters the game allows when editing" % MAX_NAME)
    if len(set(names)) < len(names):
        print("Note: boxes without a name of their own are numbered by the game")


if __name__ == "__main__":
    main()
