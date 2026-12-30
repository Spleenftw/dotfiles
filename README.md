# dotfiles

Un bureau Wayland pour **Debian 13**, basé sur Hyprland, avec des couleurs générées par pywal à partir du fond d’écran.

Cette configuration personnelle utilise un clavier **français AZERTY** et **Alt** comme touche principale. Elle fournit le bureau, les terminaux et leurs réglages, ainsi qu’un installateur et un outil de restauration.

## Le bureau

| Composant | Outil |
| --- | --- |
| Gestionnaire de fenêtres | Hyprland, configuration Lua |
| Barre | Waybar |
| Verrouillage et veille | Hyprlock et Hypridle |
| Lanceur d’applications | Rofi |
| Menus Wi-Fi et Bluetooth | Wofi, NetworkManager et BlueZ |
| Notifications | Sway Notification Center |
| Terminaux | Alacritty et Kitty |
| Shell | Fish avec Tide, fzf et autopair |
| Éditeur | Neovim |
| Fond et couleurs | swaybg et pywal16 |
| Agent SSH | Bitwarden Desktop |

Les polices et deux fonds d’écran sont inclus. Waybar et Wofi sont installés depuis les paquets Debian, sans compilation.

## Installation

### Prérequis

- Debian 13, sur une architecture amd64 ou arm64.
- Un utilisateur avec accès à `sudo` et une connexion Internet.
- Des pilotes graphiques et un firmware adaptés au matériel.

La configuration Lua cible **Hyprland 0.55.2**. L’installateur utilise des versions précises de Hyprland et Hyprlock dans `trixie-backports` ; il s’arrête si elles ne sont plus disponibles.

### Depuis le dépôt

Depuis Gitea (`git.interlope.xyz`) :

```sh
git clone https://git.interlope.xyz/interlope/dotfiles "$HOME/.local/share/dotfiles-repo"
cd "$HOME/.local/share/dotfiles-repo"
./install.sh
```

Depuis Github (`github.com`) :

```sh
git clone https://github.com/spleenftw/dotfiles "$HOME/.local/share/dotfiles-repo"
cd "$HOME/.local/share/dotfiles-repo"
./install.sh
```

Lancer le script avec son utilisateur habituel, **sans préfixer la commande par `sudo`**.

L’installation ajoute les paquets du bureau, Brave et le client natif Bitwarden. Elle configure les services Bluetooth et NetworkManager, installe GDM si nécessaire et choisit Fish comme shell de connexion. Les fichiers de configuration existants sont sauvegardés avant leur remplacement.

Une fois l’installation terminée, fermer la session et sélectionner **Hyprland** dans le gestionnaire de connexion.

### Avec le bootstrap

```sh
curl -fsSL https://git.interlope.xyz/interlope/dotfiles/raw/branch/main/bootstrap.sh | bash
```

Le bootstrap conserve le dépôt dans `~/.local/share/dotfiles-repo`. Pour choisir un autre emplacement, utiliser la variable `$DOTFILES_DIR` :

```sh
curl -fsSL https://git.interlope.xyz/interlope/dotfiles/raw/branch/main/bootstrap.sh \
  | DOTFILES_DIR="$HOME/Git/dotfiles" bash
```

Le bootstrap utilise le dépôt Gitea par défaut. Pour utiliser le dépôt GitHub :

```sh
curl -fsSL https://raw.githubusercontent.com/spleenftw/dotfiles/main/bootstrap.sh \
  | DOTFILES_REPO="https://github.com/spleenftw/dotfiles.git" bash
```

`DOTFILES_REPO` permet aussi de choisir un autre dépôt ou une URL SSH. Pour un dossier déjà cloné, utiliser la même URL que son remote `origin`.

**Conserver le dossier du dépôt après l’installation** : les configurations sont des liens vers ses fichiers.

### Options

```sh
./install.sh --dry-run       # Afficher les fichiers à installer, sans modification
./install.sh --configs-only  # Installer les configurations sans paquets ni sudo
./scripts/check-desktop.sh   # Vérifier les dépendances et fichiers requis
```

Le mode `--configs-only` nécessite les dépendances déjà installées, notamment Fish et pywal. Il ne change ni les services système ni le shell de connexion.

## Raccourcis

| Raccourci | Action |
| --- | --- |
| Alt + Entrée | Ouvrir Alacritty |
| Alt + Q | Fermer la fenêtre |
| Alt + Tab | Changer de fenêtre |
| Alt + W | Ouvrir le lanceur d’applications |
| Alt + R | Exécuter une commande |
| Alt + F | Ouvrir Brave |
| Alt + N | Ouvrir Neovim dans Alacritty |
| Alt + C | Ouvrir VS Code si installé, sinon Neovim |
| Alt + L | Verrouiller la session |
| Alt + Maj + S | Capturer une zone et la copier dans le presse-papiers |
| Alt + `&`, `é`, `"`, `'`, `(`, `-` | Rejoindre les espaces de travail 1 à 6 |
| Alt + Maj + touche d’espace de travail | Y déplacer la fenêtre |
| Alt + Ctrl + R | Recharger Hyprland |
| Alt + Maj + Q | Quitter Hyprland |

Dans Waybar, le double-clic sur le réseau ou le Bluetooth ouvre le menu correspondant. Le clic droit ouvre l’éditeur de connexions ou Blueman.

La cloche à gauche de la barre ouvre les notifications Gotify dans Rofi. Au premier clic, renseigner l’adresse HTTPS du serveur et un jeton créé dans **Clients**. Le jeton est enregistré dans `~/.config/waybar-gotify/account.json`, accessible au seul utilisateur.

Choisir une notification pour la lire dans la même fenêtre. **Échap** ou **Retour** ramène à la ligne sélectionnée. **Plus anciennes** permet de remonter l’historique. La cloche affiche un point si de nouveaux messages sont arrivés depuis la dernière ouverture de la boîte de réception.

Pour recevoir des alertes sur le bureau, faire un clic droit sur la cloche, choisir un canal puis **Activer les pop-ups pour ce canal**. Le même bouton permet de les désactiver. Chaque canal démarre en mode silencieux. Waybar vérifie les nouveaux messages toutes les 30 secondes, même quand le menu est fermé. Plusieurs messages d’un même canal reçus entre deux relevés sont regroupés dans une alerte.

## Fond d’écran et couleurs

```sh
dotfiles-wallpaper "/chemin/vers/image.jpg"
dotfiles-wallpaper "/chemin/vers/un/dossier"
```

Dans Fish, la fonction `setwall` propose la même commande :

```fish
setwall "/chemin/vers/image.jpg"
setwall  # Choisir une autre image aléatoire dans le dossier disponible
```

Pour définir son dossier de fonds d’écran dans Fish :

```fish
set -Ux WALLPAPER_DIR "$HOME/Pictures/Wallpapers"
```

Pywal calcule les couleurs à l’installation et lors des changements de fond. Elles sont exportées pour Waybar, Rofi, Wofi, Alacritty, Kitty et Hyprlock dans `~/.config/dotfiles/generated/`, un dossier exclu de Git.

Waybar se recharge automatiquement. Les menus et Hyprlock utilisent les nouvelles couleurs à leur prochaine ouverture ; Kitty les prend en compte au lancement d’une nouvelle instance. Le fond de verrouillage reste indépendant du fond du bureau.

Au démarrage, le dernier fond est restauré s’il existe. Sinon, le fond inclus dans le dépôt est utilisé.

## Personnalisation

Les fichiers installés se trouvent dans [`home/`](home/). Modifier un fichier à travers son lien dans `~/.config` modifie aussi le dépôt.

- **Hyprland** : réglages et raccourcis dans `home/.config/hypr/hyprland.lua`.
- **Réglages propres à une machine** : créer `~/.config/hypr/local.lua`, chargé à la fin de la configuration et ignoré par Git.
- **Waybar** : modules dans `home/.config/waybar/config.jsonc`, apparence dans `style.css`.
- **Fish** : configuration, alias et fonctions dans `home/.config/fish/`.
- **Alias personnels** : les placer dans `~/.bash_aliases`, hors du dépôt. Fish charge ce fichier s’il existe, après les alias fournis.
- **Menu d’extinction** : actions dans `home/.config/rofi/scripts/powermenu.sh`, apparence dans `powermenu.rasi`.
- **Fonds** : `wallpaper.jpg` et `lockscreen.jpg` dans `home/.local/share/dotfiles/`.
- **SSH** : conserver les hôtes et réglages personnels dans `~/.ssh/config`, hors du dépôt. L’installateur ne modifie pas ce fichier ; les dossiers `.ssh/` sont ignorés par Git.

Le Wi-Fi (première interface `wl*`) et le rétroéclairage utilisent la détection automatique. Les réglages d’écran, les pilotes et les profils réseau restent à adapter au matériel.

### Bitwarden

Ouvrir Bitwarden, se connecter au coffre, activer l’agent SSH et le déverrouiller. Le socket attendu est `~/.bitwarden-ssh-agent.sock`.

```sh
ssh-add -l
```

Les comptes, clés privées, coffres et sessions navigateur ne sont pas fournis. L’indicateur Tailscale est facultatif : sans client installé, il affiche `off`. L’inscription à un réseau Tailscale ou Headscale se configure séparément.

## Mise à jour

Depuis le dossier du dépôt :

```sh
git pull --ff-only
./install.sh --configs-only
```

Enregistrer ou sauvegarder ses modifications locales avant la mise à jour. Relancer l’installation complète si la liste des dépendances a changé.

## Restaurer les configurations précédentes

L’installateur affiche le chemin de sa sauvegarde dans `~/.local/state/dotfiles/backups/`. Utiliser ce chemin pour restaurer les fichiers précédents :

```sh
./scripts/restore.sh "$HOME/.local/state/dotfiles/backups/NOM_DE_LA_SAUVEGARDE"
```

La restauration retire les liens créés et remet les originaux. Elle conserve les fichiers remplacés manuellement depuis l’installation. Elle ne désinstalle pas les paquets, les polices ou les services et ne rétablit pas le shell de connexion.

## Organisation

| Dossier | Contenu |
| --- | --- |
| [`home/`](home/) | Configurations installées dans le dossier utilisateur |
| [`scripts/`](scripts/) | Dépendances, installation, vérification et restauration |
| [`assets/`](assets/) | Polices, licences et sources de pywal16 |
| [`tests/`](tests/) | Test d’installation et de restauration dans un HOME temporaire |

Le point d’entrée pour installer le bureau Hyprland et Waybar est `./install.sh` (ou `bootstrap.sh` pour télécharger le dépôt). Toutes les configurations déployées sont regroupées dans `home/`.

## Validation et limites

```sh
python3 tests/test-install.py
```

Le test vérifie l’installation des liens, la génération des couleurs avec pywal, le démarrage de Fish, la syntaxe Hyprland et la restauration, sans toucher aux configurations de l’utilisateur.

Ce dépôt configure le bureau et ses outils. Il ne restaure pas les données personnelles et n’installe pas les applications sans rapport avec ce bureau. Les paquets Debian et les applications tierces évoluent : le résultat n’est pas une image système figée. L’installation graphique complète sur une machine vierge reste à valider.

## Publication et confidentialité

Avant de publier, suivre les contrôles de [SECURITY.md](SECURITY.md), y compris le scan de toutes les branches et de l’historique. Un fichier supprimé du dernier commit peut rester accessible dans les anciens commits. Le hook de contrôle fourni est facultatif et s’active explicitement dans son clone.
