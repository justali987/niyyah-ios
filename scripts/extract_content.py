"""Regenerate docs/islamic-content-review-pack.md from source.

    python scripts/extract_content.py . /tmp/content.json
    python scripts/build_review_pack.py /tmp/content.json docs/islamic-content-review-pack.md

Extract Rahmah's religious content verbatim from Swift source into a review document.

Deliberately a parser rather than transcription: religious text must be reproduced exactly, and a
script cannot mistype Arabic or quietly "tidy" a translation.
"""
import io, re, sys, os

def read(p):
    return io.open(p, encoding='utf-8').read()

def parse_string(s, i):
    """Parse a Swift string literal starting at s[i] == '"'. Returns (value, next_index)."""
    assert s[i] == '"', s[i:i+40]
    i += 1
    out = []
    while i < len(s):
        c = s[i]
        if c == '\\':
            nxt = s[i+1]
            out.append({'n': '\n', 't': '\t', '"': '"', '\\': '\\', "'": "'", '0': '\0'}.get(nxt, nxt))
            i += 2
            continue
        if c == '"':
            return ''.join(out), i + 1
        out.append(c)
        i += 1
    raise ValueError("unterminated string")

def find_calls(src, name):
    """Yield the inner text of every `name(...)` call, paren-balanced and string-aware."""
    for m in re.finditer(r'\b' + re.escape(name) + r'\(', src):
        i = m.end()
        depth, start = 1, i
        while i < len(src) and depth:
            c = src[i]
            if c == '"':
                _, i = parse_string(src, i)
                continue
            if c in '([{':
                depth += 1
            elif c in ')]}':
                depth -= 1
                if depth == 0:
                    break
            i += 1
        yield src[start:i]

def fields(inner):
    """Top-level `key: value` pairs inside one call's argument list."""
    out, i, n = {}, 0, len(inner)
    while i < n:
        m = re.compile(r'([A-Za-z_][A-Za-z0-9_]*)\s*:\s*').match(inner, i)
        if not m:
            i += 1
            continue
        key, i = m.group(1), m.end()
        if inner[i] == '"':
            val, i = parse_string(inner, i)
            out[key] = val
            continue
        depth, start = 0, i
        while i < n:
            c = inner[i]
            if c == '"':
                _, i = parse_string(inner, i)
                continue
            if c in '([{':
                depth += 1
            elif c in ')]}':
                if depth == 0:
                    break
                depth -= 1
            elif c == ',' and depth == 0:
                break
            i += 1
        out[key] = inner[start:i].strip()
    return out

def positional_and_fields(inner):
    """For ClipStep(0, symbol: ..., caption: ...) — grab the leading positional too."""
    f = fields(inner)
    m = re.match(r'\s*(-?\d+)\s*,', inner)
    if m:
        f['_index'] = m.group(1)
    return f

ROOT = sys.argv[1]
P = lambda *a: os.path.join(ROOT, *a)

# ---- adhkar -------------------------------------------------------------
adhkar_src = read(P('NiyyahKit', 'Content', 'AdhkarLibrary+Generated.swift'))
morning_block = adhkar_src.split('public static let morning')[1].split('public static let evening')[0]
evening_block = adhkar_src.split('public static let evening')[1]
adhkar = {
    'morning': [fields(c) for c in find_calls(morning_block, 'Dhikr')],
    'evening': [fields(c) for c in find_calls(evening_block, 'Dhikr')],
}

# ---- hadith -------------------------------------------------------------
hadith_src = read(P('NiyyahKit', 'Content', 'HadithReference.swift'))
hadith = [fields(c) for c in find_calls(hadith_src, 'HadithReference')
          if 'arabic' in fields(c)]

# ---- divine names -------------------------------------------------------
names_src = read(P('NiyyahKit', 'Content', 'DivineNames.swift'))
names = [fields(c) for c in find_calls(names_src, 'DivineName') if 'arabic' in fields(c)]

# ---- family clips -------------------------------------------------------
fam_src = read(P('Niyyah', 'Core', 'Family', 'FamilyLibrary.swift'))
clips = []
for inner in find_calls(fam_src, 'FamilyClip'):
    f = fields(inner)
    if 'id' not in f:
        continue
    f['_steps'] = [positional_and_fields(s) for s in find_calls(inner, 'ClipStep')]
    clips.append(f)

print("morning adhkar:", len(adhkar['morning']))
print("evening adhkar:", len(adhkar['evening']))
print("hadith:        ", len(hadith))
print("divine names:  ", len(names))
print("family clips:  ", len(clips))
print("clip steps:    ", sum(len(c['_steps']) for c in clips))

import json
io.open(sys.argv[2], 'w', encoding='utf-8').write(
    json.dumps({'adhkar': adhkar, 'hadith': hadith, 'names': names, 'clips': clips},
               ensure_ascii=False, indent=1))
print("written ->", sys.argv[2])
