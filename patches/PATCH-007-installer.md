# PATCH-007 - Installer
- Scripts moved to `installer/` and read assets from `themes/`.
- `install.sh --system`: installs SDDM + Plymouth and writes `/etc/sddm.conf.d/99-tomo-kokoro.conf` (`--no-sddm-activate` to skip); `--plymouth light|dark` activates a boot splash.
- `apply.sh`: window decoration set to Auto, wallpaper applied, `--no-wallpaper` option.
- Everything is tracked in a manifest; `uninstall.sh` restores earlier files and settings.
- Tested in a sandbox: user install, uninstall, DESTDIR system install, dry-run, apply with stubbed KDE tools.
