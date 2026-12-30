# ScriptBash

Collection de scripts Bash utilitaires pour l'administration système Linux.

## Scripts

| Script | Description |
|--------|-------------|
| `update_all.sh` | Met à jour tous les paquets APT, Snap, Flatpak et AppImage |
| `sauv-sys.sh` | Sauvegarde des paquets installés, configs et fichiers importants |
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

## Licence

MIT
