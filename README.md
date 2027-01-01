# ScriptBash

Collection of utility Bash scripts for Linux system administration.

## Scripts

| Script | Description |
|--------|-------------|
| `update_all.sh` | Updates all APT, Snap, Flatpak and AppImage packages |
| `sauv-sys.sh` | Encrypted backup of package lists, settings and personal files |
| `ip_scanner.sh` | Scans the local network for active hosts |
| `install-branch-check.sh` | Pre-commit hook that blocks commits on master/main |
| `disk_log_monitor.sh` | Disk space monitoring |
| `driver_update_check.sh` | Driver update check |
| `ssh_check.sh` | SSH connection check |
| `temp_email_alerts.sh` | Email alert when the temperature is too high |
| `resource_report.sh` | System resource usage report |
| `usb_eject.sh` | Unmounts USB devices before you unplug them |

## What it looks like

`update_all.sh` logs each step and skips the tools that are not installed (APT output shortened here):

<img src="docs/images/update-all.png" alt="Output of update_all.sh: APT packages updated, Snap and Flatpak skipped because they are not installed" width="700">

`ip_scanner.sh` lists the hosts of the local network (test network with made-up hosts):

<img src="docs/images/ip-scanner.png" alt="Output of ip_scanner.sh: table of three hosts with name, IP address, MAC address and vendor" width="600">

## Usage

```bash
chmod +x script.sh
./script.sh
```

Some scripts need `sudo` (sauv-sys.sh, update_all.sh).

To run a script automatically, add a line with `crontab -e` (`sudo crontab -e` if it needs `sudo`):

```cron
# Every Sunday at 10:00
0 10 * * 0 /path/to/ScriptBash/update_all.sh
```

`sauv-sys.sh` asks questions, so it cannot be scheduled.

## Backup and restore

`sudo ./sauv-sys.sh` creates `~/backup_DATE.tar.gz.gpg`, encrypted with a passphrase. **Without this passphrase, the archive cannot be read.** Then copy the archive to another disk.

The hidden folders that are saved are those in the `HIDDEN` list at the top of the script (`.config`, `.local/share`, `.ssh`, `.gnupg`...). Caches, the trash, `Games` folders and installed Steam games are skipped.

During the backup, `~` needs enough space for a full copy plus the archive.

To restore:

```bash
# 1. Decrypt into a temporary folder
mkdir -m 700 ~/restore
gpg --decrypt backup_DATE.tar.gz.gpg | tar -xz -C ~/restore --strip-components=1

# 2. Put the personal files back (overwrites files with the same name)
rsync -a ~/restore/home/"$USER"/ ~/

# 3. Reinstall the packages
xargs -a ~/restore/apt-packages.txt sudo apt install -y
xargs -r -a ~/restore/flatpak-apps.txt flatpak install -y flathub

# 4. GNOME settings and scheduled tasks
dconf load /org/gnome/ < ~/restore/gnome-settings.dconf
crontab ~/restore/crontab.txt

# 5. Delete the unencrypted copy
chmod -R u+rwX ~/restore && rm -rf ~/restore
```

`snap-packages.txt`, `pip-packages.txt`, `npm-packages.txt`, `sudo-crontab.txt` and `root.bashrc` must be restored by hand. A missing file means that the tool was not installed or had nothing to save (see `backup.log`).

## License

MIT
