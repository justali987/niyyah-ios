"""Generate AdhkarLibrary+Generated.swift from the Morning-And-Evening-Adhkar-DB dataset.

Source: https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB (MIT), whose text is taken from
Hisn al-Muslim by Sa'id bin Ali bin Wahf Al-Qahtani.

type 0 = said morning AND evening, 1 = morning only, 2 = evening only.
"""
import json
import sys

sys.stdout.reconfigure(encoding="utf-8")

SRC = "adhkar-en.json"
OUT = r"C:\Claude\Niyyah\NiyyahKit\Content\AdhkarLibrary+Generated.swift"


def swift_string(value):
    """Escape a Python string into a Swift double-quoted literal."""
    if value is None:
        return "nil"
    v = (
        value.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\n", "\\n")
        .replace("\t", "\\t")
        .replace("\r", "")
    )
    return f'"{v}"'


def clean(value):
    if value is None:
        return None
    v = " ".join(value.split())
    return v or None


def entry(e, category):
    lines = [
        "        Dhikr(",
        f'            id: "{category}.{e["order"]}",',
        f"            category: .{category},",
        f"            arabic: {swift_string(clean(e['content']))},",
        f"            transliteration: {swift_string(clean(e['transliteration']))},",
        f"            translation: {swift_string(clean(e['translation']))},",
        f"            citation: {swift_string(clean(e['source']))},",
    ]
    virtue = clean(e.get("fadl"))
    if virtue:
        lines.append(f"            virtue: {swift_string(virtue)},")
    count = int(e["count"] or 1)
    if count > 1:
        lines.append(f"            repeatCount: {count}")
    else:
        # Drop the trailing comma from whatever line came last.
        lines[-1] = lines[-1].rstrip(",")
    lines.append("        )")
    return "\n".join(lines)


def build(data, category, types):
    picked = [e for e in data if e["type"] in types]
    body = ",\n".join(entry(e, category) for e in picked)
    return picked, (
        f"    /// {len(picked)} adhkar, in the order Hisn al-Muslim lists them.\n"
        f"    public static let {category}: [Dhikr] = [\n{body}\n    ]"
    )


def main():
    data = json.load(open(SRC, encoding="utf-8"))
    data.sort(key=lambda e: e["order"])

    morning_items, morning = build(data, "morning", {0, 1})
    evening_items, evening = build(data, "evening", {0, 2})

    header = f'''// swiftlint:disable all
// GENERATED FILE — do not edit by hand.
//
// Regenerate with scripts/gen_adhkar.py against the upstream dataset.
//
// Source: Morning-And-Evening-Adhkar-DB (MIT licence)
//         https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB
// Text:   Hisn al-Muslim (Fortress of the Muslim), Sa'id bin Ali bin Wahf Al-Qahtani.
//
// Arabic, transliteration and English translation are reproduced verbatim from that dataset. Nothing
// here is app-authored and nothing is machine-translated — which is also why these fields are plain
// `String` rather than `LocalizedStringResource`: they must never be routed through the app's string
// catalogue and re-translated.
//
// The dataset marks each dhikr as morning-only, evening-only, or both; the {len([e for e in data if e["type"] == 0])} said at both times
// appear in both arrays below, so each array reads straight through as a complete sitting.

import Foundation

extension AdhkarLibrary {{

{morning}

{evening}
}}
// swiftlint:enable all
'''

    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(header)

    print(f"morning: {len(morning_items)}  evening: {len(evening_items)}")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
