# -*- coding: utf-8 -*-
"""Feed synthetic file lists through the gate's own `case` statement.

Extracts the classifier out of ios-ci.yml so the test exercises the shipped
text, not a copy of it.
"""
import io
import os
import re
import subprocess
import sys
import tempfile

ROOT = sys.argv[1]
src = io.open(os.path.join(ROOT, '.github/workflows/ios-ci.yml'), encoding='utf-8').read()

m = re.search(r'\n( +)BUILD_RELEVANT=0\n(.*?\n\s*done <<< "\$CHANGED")', src, re.S)
if not m:
    raise SystemExit('could not extract the classifier loop')
indent = len(m.group(1))
block = '\n'.join(l[indent:] if l.startswith(' ' * indent) else l
                  for l in ('BUILD_RELEVANT=0\n' + m.group(2)).split('\n'))

# The file list arrives via a file, not argv: a multi-line argument is cut at
# the first newline on Windows, which quietly turned every multi-file case into
# a single-file one and produced a false failure.
SCRIPT = 'CHANGED="$(cat "$1")"\n' + block + '\necho "$BUILD_RELEVANT"\n'

fd, path = tempfile.mkstemp(suffix='.sh')
os.close(fd)
io.open(path, 'w', encoding='utf-8', newline='\n').write(SCRIPT)


def classify(files):
    fd, listing = tempfile.mkstemp(suffix='.txt')
    os.close(fd)
    io.open(listing, 'w', encoding='utf-8', newline='\n').write('\n'.join(files) + '\n')
    r = subprocess.run(['bash', path, listing], capture_output=True, text=True)
    os.unlink(listing)
    return r.stdout.strip()


cases = [
    (['docs/APP-STORE-COPY.md'], '0', 'ordinary doc -> skip'),
    (['docs/RELEASE-BLOCKERS.md', 'docs/TESTFLIGHT-RUN-UP.md'], '0', 'two ordinary docs -> skip'),
    (['README.md'], '1', 'README is read by tests -> BUILD'),
    (['docs/PRODUCTION-CHECKLIST.md'], '1', 'checklist is read by tests -> BUILD'),
    (['docs/PRIVACY-POLICY.md'], '1', 'privacy policy is scanned -> BUILD'),
    (['docs/rahmah-privacy.html'], '1', 'privacy page is scanned -> BUILD'),
    (['docs/APP-STORE-COPY.md', 'docs/PRODUCTION-CHECKLIST.md'], '1', 'mixed -> BUILD'),
    (['Niyyah/App/AppModel.swift'], '1', 'source -> BUILD'),
    (['Niyyah/PrivacyInfo.xcprivacy'], '1', 'manifest -> BUILD'),
    (['project.yml'], '1', 'project.yml -> BUILD'),
    (['.gitignore'], '0', 'gitignore -> skip'),
    (['.github/workflows/ios-ci.yml'], '1', 'the workflow itself -> BUILD'),
]

print('%-46s %-7s %-7s %s' % ('case', 'expect', 'got', 'verdict'))
print('-' * 76)
fails = 0
for files, expect, label in cases:
    got = classify(files)
    ok = got == expect
    if not ok:
        fails += 1
    print('%-46s %-7s %-7s %s' % (label, expect, got, 'PASS' if ok else '*** FAIL ***'))

os.unlink(path)
print()
print('FAILURES: %d   (1 = build, 0 = skip)' % fails)
sys.exit(1 if fails else 0)
