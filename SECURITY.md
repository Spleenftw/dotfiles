# Publication du dépôt

Le dépôt contient la configuration Hyprland/Waybar/Hyprlock et ses outils. Les configurations SSH personnelles, clés, coffres, comptes, profils réseau, historiques et anciens exports Awesome/Polybar doivent rester hors Git.

Avant de publier des changements :

```sh
python3 scripts/public-safety.py
python3 scripts/public-safety.py --staged
python3 scripts/public-safety.py --history
gitleaks dir . --redact --max-archive-depth 3 --ignore-gitleaks-allow
gitleaks git . --log-opts='--all --full-history' --redact --max-archive-depth 3 --ignore-gitleaks-allow
```

Installer Gitleaks depuis ses releases officielles, en vérifiant la somme SHA-256. Les scans s’exécutent localement et ne téléversent pas le dépôt. Le contrôle Python signale les chemins privés, anciennes configurations, marqueurs de secrets et informations internes, sans afficher les valeurs détectées. Gitleaks complète ce contrôle ; aucun scan ne prouve à lui seul l’absence de secrets.

Pour activer le garde-fou avant chaque commit, explicitement et uniquement dans son clone :

```sh
git config core.hooksPath .githooks
```

Le hook vérifie les fichiers réellement présents dans l’index, même si leur contenu a changé dans le dossier de travail depuis `git add`. Si Gitleaks est installé, il est également exécuté. Le hook ne crée ni commit ni push.

L’installateur valide les fichiers de `home/` avant toute modification de la configuration utilisateur : il refuse les liens sources, les fichiers privés et les dossiers hors du périmètre déclaré du bureau. Les chemins ignorés par Git ne constituent pas à eux seuls une protection suffisante : un fichier déjà suivi reste publiable.

Supprimer un fichier dans un nouveau commit ne le retire pas des anciens commits. Avant de republier un dépôt contenant des informations privées dans son historique, assainir toutes les branches et tous les tags, ou préparer un nouvel historique à partir d’un export vérifié. Cette opération doit être approuvée explicitement par le propriétaire. Les métadonnées des commits (noms, courriels, messages) font aussi partie des données publiées.

Si un véritable secret a été exposé, le révoquer ou le remplacer avant le nettoyage. Une réécriture ne supprime pas les clones, forks et caches déjà existants ; vérifier également les anciennes copies distantes, pull requests, releases et artefacts CI.

Références : [Gitleaks](https://github.com/gitleaks/gitleaks), [GitHub : retirer des données sensibles](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository).
