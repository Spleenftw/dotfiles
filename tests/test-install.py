from pathlib import Path
import tempfile, os, subprocess, json, importlib.util, ast
root=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('installer',root/'scripts/install-configs.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
with tempfile.TemporaryDirectory(prefix='dotfiles-test-',dir=None) as temp:
 home=Path(temp).resolve();state=home/'.local/state'; ssh=home/'.ssh/config';ssh.parent.mkdir();ssh.write_text('Host original\n')
 # A broken legacy symlink must also be backed up and restored.
 target=home/'.config/fish/config.fish';target.parent.mkdir(parents=True);target.symlink_to('/nonexistent/old-config')
 m.install(root,home,state)
 backups=list((state/'dotfiles/backups').iterdir()); b=backups[0]
 assert not ssh.is_symlink() and ssh.read_text()=='Host original\n';assert target.is_symlink();assert (home/'.local/bin/dotfiles-screenshot').exists()
 env={**os.environ,'HOME':str(home),'XDG_CONFIG_HOME':str(home/'.config'),'XDG_CACHE_HOME':str(home/'.cache'),'XDG_DATA_HOME':str(home/'.local/share'),'XDG_STATE_HOME':str(state),'XDG_RUNTIME_DIR':str(home/'runtime'),'TERM':'xterm-256color'}
 (home/'runtime').mkdir(mode=0o700)
 wal = __import__('shutil').which('wal') or str(Path.home()/'.local/bin/wal')
 subprocess.run([wal,'-n','-s','-e','-i',str(home/'.local/share/dotfiles/wallpaper.jpg')],env=env,check=True,capture_output=True)
 subprocess.run(['python3',str(home/'.local/bin/dotfiles-theme'),'--no-reload'],env=env,check=True)
 for f in ['colors.css','colors.rasi','wofi.css','colors-hyprland.conf','colors-kitty.conf','colors-alacritty.toml']: assert (home/'.config/dotfiles/generated'/f).stat().st_size>0
 import tomllib
 tomllib.loads((home/'.config/dotfiles/generated/colors-alacritty.toml').read_text())
 fish=subprocess.run(['fish','--interactive','-c','functions -q fish_prompt; and functions -q fzf_configure_bindings; and test "$tide_left_prompt_items" != ""; and test "$SSH_AUTH_SOCK" = "$HOME/.bitwarden-ssh-agent.sock"'],env=env,capture_output=True,text=True)
 print('Fish return:',fish.returncode,'stderr:',fish.stderr)
 assert fish.returncode==0
 validation=subprocess.run(['Hyprland','--verify-config','-c',str(home/'.config/hypr/hyprland.lua')],env=env,capture_output=True,text=True)
 print('Hyprland verify return:',validation.returncode)
 if validation.returncode: print(validation.stdout[-3000:],validation.stderr[-1000:])
 assert validation.returncode==0
 # Running twice must not move already correct links.
 m.install(root,home,state)
 assert len(json.loads(b.joinpath('manifest.json').read_text())['links'])>0
 m.restore(b)
 assert ssh.read_text()=='Host original\n'
 assert target.is_symlink() and os.readlink(target)=='/nonexistent/old-config'
 assert not (home/'.local/bin/dotfiles-screenshot').exists()
print('PASS install/theme/fish/idempotence/restore')
