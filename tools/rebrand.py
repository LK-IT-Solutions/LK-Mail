#!/usr/bin/env python3
"""Rebrand the upstream app (Hyperbox) to LK Mail.

Run it from the project root after each merge of the upstream repo: it is idempotent. It changes
only what a person sees and what identifies the app on a system:

- the product name in user-facing strings (string literals in code, desktop files, user docs),
- the app ID, the binary name, the home folder and the names of the release files,
- the address of the repo.

It does not change the names of crates, modules, QML modules, environment variables, wire and
file formats (`X-HYPERBOX-*`, `.hyperbox`, `.hyperbox-theme`) or code comments: these stay the
same as upstream, so that upstream changes merge with few conflicts.

    python3 tools/rebrand.py            # apply
    python3 tools/rebrand.py --check    # list the files that would change, change nothing

Longer names move the line breaks of Rust code: run `cargo fmt --all` after it.
"""

import re
import subprocess
import sys
from pathlib import Path

NAME = 'LK Mail'  # the product name in sentences
TECH = 'LKMail'  # the product name as one word: release files, the bundle, the data folder
SLUG = 'lk-mail'  # the binary, the home folder (`~/.lk-mail`) and the URI scheme
APP_ID = 'io.github.lk_it_solutions.LKMail'
REPO = 'LK-IT-Solutions/LK-Mail'

OLD_APP_ID = 'email.hyperbox.Hyperbox'
KEEP = 'rebrand:keep'
# The app's QML module keeps the name `Hyperbox`: every QML file imports it under that name.
MODULE = re.compile(r'QmlModule::new\("Hyperbox"\)|init_qml_module!\("Hyperbox"\)|^\s*import Hyperbox\s*$')

# Files and folders that the script never changes.
SKIP = (
    'Cargo.lock', 'LICENSE', 'CLAUDE.md', 'AGENTS.md', 'CONTEXT.md', 'tools/rebrand.py',
    'services/', 'docs/adr/', 'docs/bench/', 'docs/brand/', 'docs/providers/',
    'crates/core/build.rs', 'crates/core/src/profile.rs',
    'crates/tokens/data/', 'crates/migrate/tests/fixtures/',
    # The catalog's keys are the QML source texts as they are; tools/i18n.py checks them.
    'crates/app/i18n/',
)

# Files whose product name is a technical value (the icon's name in the asset catalog, the
# icon documents).
NO_WORD = ('packaging/macos/Info.plist', 'crates/desktop/data/icons/', 'crates/spell/')

# Docs for the people who use or install the app: the product name changes in every line.
USER_DOCS = (
    'README.md', 'SUPPORT.md', 'SECURITY.md', 'CONTRIBUTING.md', 'CODE_OF_CONDUCT.md',
    'docs/install.md', 'docs/guide.md', 'docs/bug-report.md', '.github/',
)

# Code: the product name changes only inside string literals.
LEXED = {'.rs', '.qml', '.js', '.mjs', '.cpp', '.h', '.hpp', '.mm', '.m', '.c'}
# Data and scripts: the product name changes in every line that is not a comment.
HASH_COMMENTS = {'.sh', '.ps1', '.py', '.yml', '.yaml', '.nix', '.rb', '.toml', '.source', ''}

# The app ID, the repo and the technical names: every line of every file, comments included.
IDENTITY = [
    (re.compile(re.escape(OLD_APP_ID)), APP_ID),
    (re.compile(r'/email/hyperbox/Hyperbox\b'), '/' + APP_ID.replace('.', '/')),
    (re.compile(r'id="email\.hyperbox"'), 'id="%s"' % APP_ID.rsplit('.', 1)[0]),
    (re.compile(r'\borg\.hyperbox\.Account\b'), APP_ID + '.Account'),
    (re.compile(r'gh-releases-zsync\|daedlock\|hyperbox\|'),
     'gh-releases-zsync|%s|' % REPO.replace('/', '|')),
    (re.compile(r'\bdaedlock/hyperbox(?![\w-])'), REPO),
    # The installers come from the latest release, not from a web site.
    (re.compile(r'https://hyperbox\.email/install\.(sh|ps1)\b'),
     r'https://github.com/%s/releases/latest/download/install.\1' % REPO),
    (re.compile(r'https://hyperbox\.email/download\b'), 'https://github.com/%s/releases/latest' % REPO),
    # Release files, bundles and the updater's package ID: one word, as the tools need.
    (re.compile(r'\bHyperbox\.(app|AppImage|AppDir)\b'), TECH + r'.\1'),
    (re.compile(r'(?<![\w-])Hyperbox-(?![a-z])|(?<![\w-])Hyperbox-(?=linux|macos|windows)'), TECH + '-'),
    (re.compile(r'(?<=--packId )Hyperbox\b'), TECH),
    (re.compile(r'(?<=--packTitle )Hyperbox\b'), '"%s"' % NAME),
    (re.compile(r'(?<=--packAuthors )Hyperbox\b'), '"LK IT Solutions"'),
    (re.compile(r'(?<=velopack[/.])Hyperbox\b'), TECH),
    (re.compile(r"(?<=LOCALAPPDATA ')Hyperbox(?=')"), TECH),
    (re.compile(r'(?<=-n )Hyperbox(?= -i )'), '"%s"' % NAME),
    (re.compile(r'\b[Hh]yperbox\.exe\b'), SLUG + '.exe'),
    # The PDB has `_` for the `-` of the binary's name: the linker writes it so.
    (re.compile(r'\bhyperbox\.pdb\b'), SLUG.replace('-', '_') + '.pdb'),
    (re.compile(r'\bhyperbox\.(dSYM|log)\b'), SLUG + r'.\1'),
    (re.compile(r'\bhyperbox-(?=\$version|\$\{pkgver\}|<version>|"\$VERSION)'), SLUG + '-'),
    # The binary.
    (re.compile(r'(?<=bin/)hyperbox(?![\w.-])'), SLUG),
    (re.compile(r'(?<=MacOS/)hyperbox(?![\w.-])'), SLUG),
    (re.compile(r'(?<=(?:debug|lease)/)hyperbox(?![\w.-])'), SLUG),
    (re.compile(r'(?<=Exec=)hyperbox\b'), SLUG),
    (re.compile(r'(?<=<binary>)hyperbox(?=</binary>)'), SLUG),
    (re.compile(r'(?<=<key>CFBundleExecutable</key>\n  <string>)hyperbox(?=</string>)'), SLUG),
    (re.compile(r'\bCARGO_BIN_EXE_hyperbox(?![\w-])'), 'CARGO_BIN_EXE_' + SLUG),
    (re.compile(r'(?<=rustc-link-arg-bin=)hyperbox(?==)'), SLUG),
    (re.compile(r'(?<=--bin )hyperbox(?![\w-])'), SLUG),
    (re.compile(r'\bhyperbox(?= mcp\b)'), SLUG),
    (re.compile(r'(?<=mcp add )hyperbox\b'), SLUG),
    # The home folder, the URI scheme and the package.
    (re.compile(r'(?<=/\.)hyperbox(?![\w.])'), SLUG),
    (re.compile(r'(?<=x-scheme-handler/)hyperbox\b'), SLUG),
    (re.compile(r'\bhyperbox(?=://)'), SLUG),
    (re.compile(r'\bhyperbox-bin\b'), SLUG + '-bin'),
    (re.compile(r'(?<=opt/)hyperbox(?![\w.-])'), SLUG),
    (re.compile(r'(?<=pipe\\)hyperbox-'), SLUG + '-'),
    (re.compile(r'(?<=")hyperbox(?=: )'), SLUG),
    # Product tokens in headers and calendar files.
    (re.compile(r'\bHyperbox/(?=\{)'), TECH + '/'),
    (re.compile(r'(?<=")hyperbox/(?=\{)'), SLUG + '/'),
    (re.compile(r'(?<=[Rr]un: )hyperbox\b'), SLUG),
    (re.compile(r'//Hyperbox//Hyperbox\b'), '//%s//%s' % (NAME, NAME)),
]

# The product name as a word. Not a part of an identifier, a path, a module name (`Hyperbox.Ui`)
# or a header name (`X-Hyperbox-…`).
WORD = re.compile(
    r'(?:(?<=\\n)|(?<=\\t)|(?<![\w.$/@\\-])(?<!::))Hyperbox(?![\w/])(?!\.[A-Za-z])(?!-[A-Z])'
)


# The text before a raw string (`r"…"`, `br"…"`) is not the end of an identifier.
IDENT = re.compile(r'(?:.[A-Za-ac-z0-9_]|^[A-Za-z0-9_])$', re.S)
REGEX_BEFORE = re.compile(r'(?:^|[(,=:\[!&|?{};]|return)\s*$')
REGEX = re.compile(r'/(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n\[])+/[a-z]*')


def word(text):
    return WORD.sub(NAME, text)


def lexed(text, rust):
    """Apply `word` inside the string literals of C-like code, and nowhere else."""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        two = text[i:i + 2]
        if two == '//':
            j = text.find('\n', i)
            j = n if j < 0 else j
            out.append(text[i:j])
            i = j
        elif two == '/*':
            j = text.find('*/', i + 2)
            j = n if j < 0 else j + 2
            out.append(text[i:j])
            i = j
        elif rust and c == 'r' and re.match(r'r#*"', text[i:i + 8]) and not IDENT.match(text[max(i - 2, 0):i]):
            hashes = len(re.match(r'r(#*)"', text[i:i + 8]).group(1))
            end = '"' + '#' * hashes
            j = text.find(end, i + 2 + hashes)
            j = n if j < 0 else j + len(end)
            out.append(word(text[i:j]))
            i = j
        elif c == '"' or (not rust and c in "'`"):
            j = i + 1
            while j < n and text[j] != c:
                j += 2 if text[j] == '\\' else 1
            j = min(j + 1, n)
            out.append(word(text[i:j]))
            i = j
        elif not rust and c == '/' and REGEX_BEFORE.search(text[max(i - 40, 0):i]):
            # A JavaScript regular expression: it can hold quotes.
            m = REGEX.match(text, i)
            j = m.end() if m else i + 1
            out.append(text[i:j])
            i = j
        elif rust and c == "'":
            # A char literal or a lifetime: neither holds the name.
            m = re.match(r"'(?:\\.[^']*|[^\\'])'", text[i:i + 12])
            j = i + (len(m.group(0)) if m else 1)
            out.append(text[i:j])
            i = j
        else:
            j = i + 1
            while j < n and text[j] not in '"\'`/r':
                j += 1
            out.append(text[i:j])
            i = j
    return ''.join(out)


def by_line(text, comment):
    lines = text.split('\n')
    for k, line in enumerate(lines):
        if comment and line.lstrip().startswith(comment):
            continue
        lines[k] = word(line)
    return '\n'.join(lines)


def rebrand(path, text):
    """Rebrand `text`. A line with the `rebrand:keep` mark names upstream on purpose: it stays.
    So does a line that names the app's QML module."""
    old = text.split('\n')
    new = rebrand_all(path, text).split('\n')
    assert len(old) == len(new), path
    return '\n'.join(o if KEEP in o or MODULE.search(o) else n for o, n in zip(old, new))


def rebrand_all(path, text):
    for pattern, new in IDENTITY:
        text = pattern.sub(new, text)
    suffix = Path(path).suffix
    if path.startswith(NO_WORD):
        return text
    if path.startswith(USER_DOCS):
        return word(text)
    if suffix == '.md':
        return text
    if suffix in LEXED:
        return lexed(text, suffix == '.rs')
    if suffix == '.toml' and path.startswith('crates/'):
        return text  # the crates' own descriptions
    return by_line(text, '#' if suffix in HASH_COMMENTS else None)


def renamed(path):
    return path.replace(OLD_APP_ID, APP_ID)


def main():
    check = '--check' in sys.argv
    root = Path(__file__).resolve().parent.parent
    files = subprocess.run(['git', 'ls-files'], cwd=root, check=True, capture_output=True,
                           text=True).stdout.splitlines()
    changed = []
    for path in files:
        if path.startswith(SKIP):
            continue
        file = root / path
        if file.is_symlink() or not file.is_file():
            continue
        target = renamed(path)
        try:
            with open(file, encoding='utf-8', newline='') as f:
                old = f.read()
        except UnicodeDecodeError:
            old = new = None  # a binary file: only its name can change
        else:
            new = rebrand(path, old)
        if new == old and target == path:
            continue
        changed.append(path)
        if check:
            continue
        if new != old:
            with open(file, 'w', encoding='utf-8', newline='') as f:
                f.write(new)
        if target != path:
            (root / target).parent.mkdir(parents=True, exist_ok=True)
            subprocess.run(['git', 'mv', path, target], cwd=root, check=True)
    print('\n'.join(changed))
    print(f'{len(changed)} files {"would change" if check else "changed"}', file=sys.stderr)
    return 1 if check and changed else 0


if __name__ == '__main__':
    sys.exit(main())
