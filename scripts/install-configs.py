#!/usr/bin/env python3
"""Install file-level links with a manifest for safe, complete rollback."""
import argparse
from datetime import datetime
import json
import os
from pathlib import Path
import shutil
import tempfile


def install(root, home, state, dry=False):
    source_root = root/'home'
    config_dirs = {'alacritty', 'dotfiles', 'environment.d', 'fish', 'gtk-3.0',
                   'gtk-4.0', 'hypr', 'kitty', 'nvim', 'rofi', 'waybar', 'wofi'}
    private_names = {'.ssh', '.gnupg', '.aws', '.kube', 'fish_history',
                     'fish_variables', '.netrwhist', 'known_hosts', 'authorized_keys',
                     '.netrc', '.npmrc', '.pypirc', 'credentials', 'credentials.json', 'auth.json'}
    sources = []
    for source in sorted(source_root.rglob('*')):
        rel = source.relative_to(source_root)
        if '__pycache__' in rel.parts or rel.parts[:3] == ('.config', 'dotfiles', 'generated'):
            continue
        if source.is_symlink():
            raise RuntimeError(f'Lien source refusé avant installation : {rel}')
        if not source.is_file():
            continue
        allowed = (len(rel.parts) >= 3 and rel.parts[0] == '.config' and rel.parts[1] in config_dirs
                   or len(rel.parts) == 3 and rel.parts[:2] == ('.local', 'bin')
                   and (rel.name.startswith('dotfiles-') or rel.name == 'dotfiles_menu.py')
                   or rel.parts[:3] == ('.local', 'share', 'dotfiles') and len(rel.parts) == 4
                   and rel.name in {'wallpaper.jpg', 'lockscreen.jpg'})
        if not allowed or any(p in private_names or p.startswith(('id_', '.env'))
                              or p.endswith(('.pem', '.key', '.p12', '.pfx', '.kdbx', '.ovpn'))
                              for p in rel.parts):
            raise RuntimeError(f'Fichier privé ou hors du bureau pris en charge : {rel}')
        sources.append(source)
    # Validate before moving anything.
    if not sources:
        raise RuntimeError('Aucun fichier de configuration trouvé.')
    backup = state/'dotfiles/backups'/(datetime.now().strftime('%Y%m%d-%H%M%S-%f')+'-'+str(os.getpid()))
    changes = []
    for source in sources:
        rel = source.relative_to(source_root)
        target = home/rel
        if target.is_symlink() and os.readlink(target) == str(source):
            continue
        if target.is_dir() and not target.is_symlink():
            raise RuntimeError(f'Un dossier occupe un fichier cible : {target}')
        changes.append((source, rel, target))
    if dry:
        for _, _, target in changes:
            print(f'Installer {target}')
        return
    backup.mkdir(parents=True)
    manifest = {'home': str(home), 'links': []}
    manifest_file = backup/'manifest.json'
    manifest_file.write_text(json.dumps(manifest, indent=2)+'\n')
    for source, rel, target in changes:
        saved = backup/'originals'/rel
        existed = target.exists() or target.is_symlink()
        # Record the destination before touching the original, including broken links.
        manifest['links'].append({'path': str(rel), 'source': str(source), 'original': existed})
        manifest_file.write_text(json.dumps(manifest, indent=2)+'\n')
        target.parent.mkdir(parents=True, exist_ok=True)
        if existed:
            saved.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(target), str(saved))
        target.symlink_to(source)
    fonts = home/'.local/share/fonts/dotfiles'
    fonts.mkdir(parents=True, exist_ok=True)
    for font in (root/'assets/fonts').glob('*.ttf'):
        shutil.copy2(font, fonts/font.name)
    print(f'Sauvegarde et manifeste : {backup}')


def restore(backup):
    data = json.loads((backup/'manifest.json').read_text())
    home = Path(data['home'])
    for entry in reversed(data['links']):
        rel = Path(entry['path'])
        if rel.is_absolute() or '..' in rel.parts:
            raise RuntimeError(f'Chemin invalide dans le manifeste : {rel}')
        target = home/rel
        saved = backup/'originals'/rel
        if target.is_symlink() and os.readlink(target) == entry['source']:
            target.unlink()
        elif target.exists() or target.is_symlink():
            print(f'Conservé (remplacé depuis) : {target}')
            continue
        if saved.exists() or saved.is_symlink():
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(saved), str(target))
    print('Restauration terminée ; les paquets et polices restent installés.')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--dry-run', action='store_true')
    parser.add_argument('--restore', type=Path)
    args = parser.parse_args()
    if args.restore:
        restore(args.restore.resolve())
    else:
        home = Path.home()
        install(Path(__file__).resolve().parents[1], home,
                Path(os.environ.get('XDG_STATE_HOME', home/'.local/state')), args.dry_run)


if __name__ == '__main__':
    main()
