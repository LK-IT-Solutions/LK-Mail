#!/usr/bin/env python3
"""The German catalog of the QML texts (`crates/app/i18n/de.json`).

Every text a person reads in QML goes through `qsTr()`. The app loads the catalog at start
(`crates/app/cpp/translation.cpp`) and shows the German text of each source text; a text that
is not in the catalog shows in English. Run this after each merge of upstream:

    python3 tools/i18n.py            # list the source texts that have no German text yet
    python3 tools/i18n.py --unused   # list the catalog's texts that no QML file has any more
    python3 tools/i18n.py --dump F   # write every source text to the JSON file F
    python3 tools/i18n.py --check    # fail when a German text lost a placeholder, a tag or a form

A catalog entry is `"source": "German"`, or `"source": ["one", "other"]` for a text with `%n`.
A text with two meanings in German gives its second one a disambiguation,
`qsTr("Archive", "mailbox")`; the entry of that one is `"Archive\u0004mailbox"`.
"""

import json
import re
import subprocess
import sys
from pathlib import Path

ROOTS = ('crates/app/qml', 'crates/ui/qml')
CATALOG = Path('crates/app/i18n/de.json')

STRING = r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\''
# qsTr( "a" + "b" … : the literals lupdate would join. Then the disambiguation, if the call has one.
CALL = re.compile(r'\bqsTr\(\s*((?:%s)(?:\s*\+\s*(?:%s))*)\s*(?:,\s*(%s)\s*)?[,)]' % (STRING, STRING, STRING))
# Between a source text and its disambiguation in a catalog entry.
MEANING = '\x04'
PART = re.compile(STRING)
ESCAPE = re.compile(r'\\(u[0-9a-fA-F]{4}|x[0-9a-fA-F]{2}|.)', re.S)
SIMPLE = {'n': '\n', 't': '\t', 'r': '\r', '0': '\0', 'b': '\b', 'f': '\f', 'v': '\v'}


def unescape(literal):
    def one(m):
        e = m.group(1)
        if e[0] in 'ux' and len(e) > 1:
            return chr(int(e[1:], 16))
        return SIMPLE.get(e, e)
    return ESCAPE.sub(one, literal[1:-1])


def sources():
    """Every source text in QML, with whether a call gives it a count (`%n`)."""
    found = {}
    files = subprocess.run(['git', 'ls-files', *ROOTS], capture_output=True, text=True, check=True)
    for path in files.stdout.split():
        if not path.endswith(('.qml', '.js')):
            continue
        text = Path(path).read_text(encoding='utf-8')
        for m in CALL.finditer(text):
            source = ''.join(unescape(p) for p in PART.findall(m.group(1)))
            meaning = unescape(m.group(2)) if m.group(2) else ''
            entry = source + MEANING + meaning if meaning else source
            found[entry] = found.get(entry, False) or '%n' in source
    return found


PLACE = re.compile(r'%L?\d+|%n')
TAG = re.compile(r'</?[a-zA-Z][^>]*>')


def faults(found, catalog):
    """What would show wrong: a lost placeholder or tag, a count text without its two forms."""
    for entry, german in sorted(catalog.items()):
        source = entry.split(MEANING)[0]
        forms = german if isinstance(german, list) else [german]
        if not forms or not all(isinstance(f, str) and f for f in forms):
            yield entry, 'an empty text'
            continue
        if found.get(entry, '%n' in source) != isinstance(german, list):
            yield entry, 'a text with %n has two forms, any other text has one'
        if isinstance(german, list) and len(german) != 2:
            yield entry, 'two forms: for 1, and for any other count'
        for form in forms:
            if sorted(PLACE.findall(form)) != sorted(PLACE.findall(source)):
                yield entry, 'the placeholders differ'
            if sorted(TAG.findall(form)) != sorted(TAG.findall(source)):
                yield entry, 'the tags differ'
            if (source[:1].isspace() and not form[:1].isspace()) or (source[-1:].isspace() and not form[-1:].isspace()):
                yield entry, 'the space at the start or the end is lost'


def main():
    found = sources()
    if '--check' in sys.argv:
        catalog = json.loads(CATALOG.read_text(encoding='utf-8'))
        bad = list(faults(found, catalog))
        for source, why in bad:
            print(json.dumps(source, ensure_ascii=False), '-', why)
        print(len(catalog), 'texts,', len(bad), 'faults', file=sys.stderr)
        sys.exit(1 if bad else 0)
    if '--dump' in sys.argv:
        out = Path(sys.argv[sys.argv.index('--dump') + 1])
        out.write_text(json.dumps(found, ensure_ascii=False, indent=0, sort_keys=True))
        print(len(found), 'source texts')
        return
    catalog = json.loads(CATALOG.read_text(encoding='utf-8')) if CATALOG.exists() else {}
    if '--unused' in sys.argv:
        names = sorted(set(catalog) - set(found))
    else:
        names = sorted(set(found) - set(catalog))
    for name in names:
        print(json.dumps(name, ensure_ascii=False))
    print(len(names), 'texts', file=sys.stderr)


if __name__ == '__main__':
    main()
