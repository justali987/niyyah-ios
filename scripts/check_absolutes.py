# -*- coding: utf-8 -*-
"""Run the repo's prohibited-absolutes scan locally.

Mirrors testPublishedDocumentsMakeNoProhibitedAbsoluteClaim, including its
`normalised()` transform, so a banned phrase is caught here rather than in a
90-minute macOS build. Reads the phrase list and the file list out of the test
itself, so the two cannot drift apart.
"""
import io
import os
import re
import sys

ROOT = sys.argv[1]
TEST = os.path.join(ROOT, 'NiyyahTests/PrayerIntelligenceFoundationTests.swift')
src = io.open(TEST, encoding='utf-8').read()

m = re.search(r'prohibitedAbsolutes = \[(.*?)\]', src, re.S)
if not m:
    raise SystemExit('could not find prohibitedAbsolutes in the test')
phrases = re.findall(r'"([^"]+)"', m.group(1))

f = re.search(r'static let scannedDocuments = \[(.*?)\]', src, re.S)
if not f:
    raise SystemExit('could not find scannedDocuments in the test')
files = re.findall(r'"([^"]+)"', f.group(1))

print('phrases: %d   files: %d' % (len(phrases), len(files)))
print()


def normalised(text):
    text = re.sub(r'<[^>]+>', ' ', text)
    text = text.lower().replace('’', "'")
    text = re.sub(r'[#*|]', ' ', text)
    return ' '.join(text.split())


bad = 0
for rel in files:
    path = os.path.join(ROOT, rel)
    if not os.path.exists(path):
        print('  (missing) %s' % rel)
        continue
    flat = normalised(io.open(path, encoding='utf-8').read())
    hits = [p for p in phrases if p in flat]
    if hits:
        bad += len(hits)
        print('FAIL %s' % rel)
        for h in hits:
            i = flat.find(h)
            print('       "%s"' % h)
            print('       ...%s...' % flat[max(0, i - 70):i + len(h) + 70])
    else:
        print('ok   %s' % rel)

print()
print('violations: %d' % bad)
sys.exit(1 if bad else 0)
