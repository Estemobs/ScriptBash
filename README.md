# ScriptBash

Collection de scripts Bash utilitaires pour l'administration système Linux.

## Scripts

| Script | Description |
|--------|-------------|
| `update_all.sh` | Met à jour tous les paquets APT, Snap, Flatpak et AppImage |
| `sauv-sys.sh` | Sauvegarde chiffrée des listes de paquets, des réglages et des fichiers personnels |
| `ip_scanner.sh` | Scanne le réseau local pour détecter les hôtes actifs |
| `bot_discord.sh` | Démarre les bots Discord DDC et cocoyico |
| `install-branch-check.sh` | Hook pre-commit pour bloquer les commits sur master/main |
| `disk_log_monitor.sh` | Surveillance de l'espace disque |
| `driver_update_check.sh` | Vérification des mises à jour de drivers |
| `ssh_check.sh` | Vérification des connexions SSH |
| `temp_email_alerts.sh` | Alerte email en cas de température excessive |
| `resource_report.sh` | Rapport d'utilisation des ressources système |
| `usb_eject.sh` | Démontage des périphériques USB avant de les débrancher |

## Utilisation

```bash
chmod +x script.sh
./script.sh
```

Certains scripts nécessitent `sudo` (sauv-sys.sh, update_all.sh).

Pour lancer un script automatiquement, ajouter une ligne avec `crontab -e` (`sudo crontab -e` s'il nécessite `sudo`) :

```cron
# Tous les dimanches à 10 h
0 10 * * 0 /chemin/vers/ScriptBash/update_all.sh
```

`sauv-sys.sh` pose des questions : il ne peut pas être planifié.

## Sauvegarde et restauration

`sudo ./sauv-sys.sh` crée `~/backup_DATE.tar.gz.gpg`, chiffrée avec une phrase de passe. **Sans cette phrase, l'archive est illisible.** Copier ensuite l'archive sur un autre disque.

Les dossiers cachés sauvegardés sont ceux de la liste `HIDDEN`, en haut du script (`.config`, `.local/share`, `.ssh`, `.gnupg`...). Les caches, la corbeille, les dossiers `Games` et les jeux Steam installés sont ignorés.

Pendant la sauvegarde, prévoir assez de place dans `~` pour une copie complète et l'archive.

Pour restaurer :

```bash
# 1. Déchiffrer dans un dossier temporaire
mkdir -m 700 ~/restore
gpg --decrypt backup_DATE.tar.gz.gpg | tar -xz -C ~/restore --strip-components=1

# 2. Remettre les fichiers personnels (écrase les fichiers du même nom)
rsync -a ~/restore/home/"$USER"/ ~/

# 3. Réinstaller les paquets
xargs -a ~/restore/apt-packages.txt sudo apt install -y
xargs -r -a ~/restore/flatpak-apps.txt flatpak install -y flathub

# 4. Réglages GNOME et tâches planifiées
dconf load /org/gnome/ < ~/restore/gnome-settings.dconf
crontab ~/restore/crontab.txt

# 5. Supprimer la copie en clair
chmod -R u+rwX ~/restore && rm -rf ~/restore
```

`snap-packages.txt`, `pip-packages.txt`, `npm-packages.txt`, `sudo-crontab.txt` et `root.bashrc` sont à reprendre à la main. Un fichier absent veut dire que l'outil n'était pas installé ou n'avait rien à enregistrer (voir `backup.log`).

## Licence

MIT
