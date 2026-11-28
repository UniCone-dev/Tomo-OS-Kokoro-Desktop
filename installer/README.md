# Installer

```bash
cd installer
./install.sh               # install for your user (~/.local/share)
./apply.sh light           # or: dark   - applies the whole Tomo look in one step
./uninstall.sh             # removes everything and restores your old settings
```

System-wide (also installs and activates the SDDM login screen):

```bash
sudo ./install.sh --system                      # + --plymouth light|dark for the boot splash
```

Useful options: `--dry-run`, `--no-style-build`, `--no-sddm-activate`, `apply.sh --no-layout`, `--no-wallpaper`, `--accent mint|sky|sakura|lavender|gray`.
Keep `installer/` and `themes/` next to each other.
