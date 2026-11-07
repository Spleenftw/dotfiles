"""Offline privacy regression checks. Creates no commits and touches no user config."""
import importlib.util
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def load(name, filename):
    spec = importlib.util.spec_from_file_location(name, ROOT/'scripts'/filename)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


audit = load('public_safety', 'public-safety.py')
installer = load('installer', 'install-configs.py')
assert list(audit.path_issues('home/.ssh/config'))
assert list(audit.path_issues('awesome/rc.lua'))
assert list(audit.path_issues('home/.config/fish/fish_variables'))
assert not list(audit.path_issues('home/.config/fish/functions/ssh.fish'))
assert list(audit.content_issues(('10'+'.23.45.67').encode()))
assert not list(audit.content_issues(b'127.0.0.1'))
assert not list(audit.content_issues(b'"$ROOT/home/.local/bin/tool"'))

with tempfile.TemporaryDirectory(prefix='dotfiles-privacy-test-') as folder:
    temp = Path(folder)
    home = temp/'target-home'
    source = temp/'source'
    valid = source/'home/.config/hypr/hyprland.lua'
    valid.parent.mkdir(parents=True)
    valid.write_text('-- harmless fixture\n')
    private = source/'home/.ssh/config'
    private.parent.mkdir()
    private.write_text('Host example\n')
    try:
        installer.install(source, home, temp/'state')
    except RuntimeError:
        pass
    else:
        raise AssertionError('Private SSH source accepted')
    assert not home.exists(), 'Validation must precede all user-config changes'
    private.unlink()
    outside = temp/'outside'
    outside.write_text('harmless fixture\n')
    valid.unlink()
    valid.symlink_to(outside)
    try:
        installer.install(source, home, temp/'state')
    except RuntimeError:
        pass
    else:
        raise AssertionError('External source symlink accepted')
    assert not home.exists()

    # A clean worktree must not hide sensitive data already staged in the index.
    repo = temp/'index-test'
    subprocess.run(['git', 'init', '-q', str(repo)], check=True)
    file = repo/'fixture.txt'
    file.write_text('10'+'.23.45.67\n')
    subprocess.run(['git', '-C', str(repo), 'add', 'fixture.txt'], check=True)
    file.write_text('public fixture\n')
    audit.ROOT = repo
    assert list(audit.staged_findings())
    assert not list(audit.worktree_findings())
print('PASS private paths / address redaction / no partial install / symlinks / staged content')
