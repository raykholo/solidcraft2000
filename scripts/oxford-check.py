#!/usr/bin/env python3
"""Check tracked UTF-8 English prose and source text for missing serial commas.

The deliberately broad pattern also sees comments and source expressions. Reviewed
exceptions use path + exact matched text + reason in oxford-allow.txt (tab separated).
Binary files and other projects' license texts are skipped; no generated build directories are walked.
"""
from pathlib import Path
import re
import subprocess
import sys

PATTERN = re.compile(r"\b[\w'-]+, [\w' -]{1,40}? (?:and|or) [\w'-]+")
ROOT = Path(__file__).resolve().parent.parent


def candidates(text):
    for number, line in enumerate(text.splitlines(), 1):
        for match in PATTERN.finditer(line):
            yield number, match.group()


def main():
    allowed = set()
    for line in (ROOT / 'scripts/oxford-allow.txt').read_text().splitlines():
        if not line or line.startswith('#'):
            continue
        path, fragment, reason = line.split('\t', 2)
        if not reason.strip():
            raise ValueError('Allowlist entries require a reason')
        allowed.add((path, fragment))
    paths = subprocess.check_output(['git', 'ls-files', '--cached', '--others', '--exclude-standard', '-z'], cwd=ROOT).decode().split('\0')
    failures = []
    for path in paths:
        if not path or path.startswith('.lane/') or path.startswith('linux/appimage-loader/licenses/') or path in ('scripts/oxford-check.py', 'scripts/oxford-allow.txt', 'COMMIT_MSG.txt'):
            continue
        try:
            text = (ROOT / path).read_text(encoding='utf-8')
        except (UnicodeError, OSError):
            continue
        if '\0' in text:
            continue
        for number, fragment in candidates(text):
            if (path, fragment) not in allowed:
                failures.append(f'{path}:{number}: {fragment}')
    print('\n'.join(failures) if failures else 'Oxford comma check passed')
    return bool(failures)


if __name__ == '__main__':
    sys.exit(main())
