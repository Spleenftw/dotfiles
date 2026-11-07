#!/usr/bin/env python3
"""Check publication privacy; never print the matched values or change Git refs."""
import argparse
import ipaddress
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PRIVATE_NAMES = {'.ssh', '.gnupg', '.aws', '.kube', '.netrc', '.npmrc', '.pypirc',
                 'known_hosts', 'known_hosts.old', 'authorized_keys', 'fish_history',
                 'fish_variables', '.bash_history', '.zsh_history', '.netrwhist',
                 'credentials.json', 'credentials', 'auth.json', 'secrets.json'}
LEGACY_ROOTS = {'awesome', 'polybar', 'autorandr', 'picom', 'Scripts', 'fish', 'kitty',
                'nvim', 'starship', 'code_extensions', 'example', 'playbook.yaml', 'init.sh'}
RULES = {
    'private-key': re.compile(rb'-----BEGIN (?:OPENSSH |RSA |EC |DSA |PGP )?PRIVATE KEY(?: BLOCK)?-----'),
    'provider-token': re.compile(rb'(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{30,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{15,})'),
    'url-with-credentials': re.compile(rb'https?://[^\s/:@]{1,80}:[^\s/@]{3,160}@'),
    'internal-domain': re.compile(rb'\b(?:[A-Za-z0-9_-]+\.)+(?:lan|internal)\b'),
    'absolute-home': re.compile(rb'(?<![A-Za-z0-9_$])/(?:home|Users)/([A-Za-z0-9_.-]+)'),
    'private-ip': re.compile(rb'\b(?:\d{1,3}\.){3}\d{1,3}\b'),
}
SAMPLE_USERS = {b'foo', b'user', b'username', b'example', b'YOUR_USERNAME', b'USER'}


def path_issues(path):
    p = Path(path)
    if p.parts and (p.parts[0] in LEGACY_ROOTS or
                    any(x in {'awesome', 'polybar', 'picom'} for x in p.parts)):
        yield 'legacy-desktop'
    if any(x in PRIVATE_NAMES or x == '.env' or x.startswith('.env.') and x != '.env.example'
           or x.startswith('id_') for x in p.parts):
        yield 'private-file'
    if any(x.endswith(('.pem', '.key', '.p12', '.pfx', '.kdbx', '.ovpn')) for x in p.parts):
        yield 'credential-file'


def content_issues(data):
    for name, pattern in RULES.items():
        for match in pattern.finditer(data):
            if name == 'absolute-home' and match.group(1) in SAMPLE_USERS:
                continue
            if name == 'private-ip':
                try:
                    ip = ipaddress.ip_address(match.group().decode())
                except ValueError:
                    continue
                if ip.version != 4:
                    continue
                first, second = ip.packed[:2]
                if not (first == 10 or first == 172 and 16 <= second <= 31
                        or first == 192 and second == 168 or first == 100 and 64 <= second <= 127):
                    continue
            yield name, data[:match.start()].count(b'\n') + 1


def git(*args):
    return subprocess.check_output(['git', '-C', str(ROOT), *args])


def worktree_findings():
    paths = git('ls-files', '--cached', '--others', '--exclude-standard', '-z').split(b'\0')
    for raw in sorted(set(paths)):
        if not raw:
            continue
        path = raw.decode('utf-8')
        file = ROOT/path
        if not file.exists() and not file.is_symlink():
            continue
        for problem in path_issues(path):
            yield f'{path}: {problem}'
        if file.is_symlink():
            yield f'{path}: symlink-requires-review'
            continue
        for name, line in content_issues(file.read_bytes()):
            yield f'{path}:{line}: {name}'


def staged_findings():
    # Read the index, not the worktree: cleaning a file after git add must not hide it.
    for row in git('ls-files', '--stage', '-z').split(b'\0'):
        if not row:
            continue
        header, raw_path = row.split(b'\t', 1)
        mode, oid, stage = header.split()
        path = raw_path.decode('utf-8')
        for problem in path_issues(path):
            yield f'{path}: {problem}'
        if mode == b'120000' or stage != b'0':
            yield f'{path}: symlink-or-conflict-requires-review'
            continue
        for name, line in content_issues(git('cat-file', 'blob', oid.decode())):
            yield f'{path}:{line}: {name}'


def history_findings():
    objects = git('rev-list', '--objects', '--all').decode().splitlines()
    seen = set()
    for item in objects:
        oid, _, path = item.partition(' ')
        for problem in path_issues(path):
            yield f'object {oid[:12]} {path}: {problem}'
        if oid in seen:
            continue
        seen.add(oid)
        if git('cat-file', '-t', oid).strip() != b'blob':
            continue
        for name, line in content_issues(git('cat-file', 'blob', oid)):
            yield f'object {oid[:12]} {path}:{line}: {name}'
    # Commit messages and identities are publishable Git objects as well.
    for oid in git('rev-list', '--all').decode().splitlines():
        for name, _ in content_issues(git('cat-file', 'commit', oid)):
            yield f'commit {oid[:12]}: {name}'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument('--staged', action='store_true', help='Inspect the exact Git index to be committed')
    group.add_argument('--history', action='store_true', help='Also inspect every local branch/tag and commit metadata')
    args = parser.parse_args()
    findings = sorted(set(staged_findings() if args.staged else worktree_findings()))
    if args.history:
        findings += sorted(set(history_findings()))
    for finding in findings:
        print(finding)
    print(f'{len(findings)} finding(s). Matched values are never displayed.')
    return bool(findings)


if __name__ == '__main__':
    sys.exit(main())
