# PATCH-002 - Global Themes
- Only **Tomo Light** (`org.tomo.light`) and **Tomo Dark** (`org.tomo.dark`) are shipped.
- `contents/defaults` rewritten so one click applies everything (see PATCH-003).
- `contents/colors` added: the colour scheme file is bundled in the theme, so colours apply even if the scheme is not yet installed.
- `metadata.json`: version 1.3.0 and a clearer description.
- The layout script keeps the Tomo Drawer fallback to Kickoff if the drawer is missing.
- The old `*.js.original` layout backups from your tree are kept untouched.
