# Dracula-Tufte (muted): VS Code theme

The source has `package.json` (the extension manifest), `extension.vsixmanifest`
(the VSIX container manifest), and color themes under `themes/`: dark
(`dracula-tufte-color-theme.json`), light (`dracula-tufte-light-color-theme.json`),
Christmas (`dracula-tufte-christmas-color-theme.json`), Thanksgiving
(`dracula-tufte-thanksgiving-color-theme.json`), Chartreuse
(`dracula-tufte-chartreuse-color-theme.json`), St Patrick
(`dracula-tufte-st-patrick-color-theme.json`), Independence Day
(`dracula-tufte-independence-day-color-theme.json`), Poland
(`dracula-tufte-poland-color-theme.json`), Bois Jacques
(`dracula-tufte-bois-jacques-color-theme.json`), Aurora
(`dracula-tufte-aurora-color-theme.json`), Birthday
(`dracula-tufte-birthday-color-theme.json`), Oktoberfest
(`dracula-tufte-oktoberfest-color-theme.json`), Halloween
(`dracula-tufte-halloween-color-theme.json`), Spring Thaw
(`dracula-tufte-spring-thaw-color-theme.json`), April Rain
(`dracula-tufte-april-rain-color-theme.json`), and Dogwood
(`dracula-tufte-dogwood-color-theme.json`). Each theme holds workbench colors and
TextMate scopes. `package.json`'s `contributes.themes` lists them, light with
`uiTheme: vs` and the rest with `uiTheme: vs-dark`; VS Code's own "Auto Detect Color
Scheme" setting is what switches between dark and light with the OS, same as any other
extension shipping both appearances. A seasonal theme is selected by hand and does not
follow the calendar.

## Generated, do not hand-edit

`scripts/create-themes.nu` writes each one from its `.in` template, then packages
`dist/dracula-tufte-vscode-<version>.vsix`, the same way it packages the Rider plugin zip. Edit the template, never the rendered
file or the `.vsix`.

```sh
nu scripts/create-themes.nu
nu scripts/create-themes.nu --check
```

## Install

`dist/dracula-tufte-vscode-<version>.vsix` is tracked in this repo and rebuilt
on every regeneration, the same way `themes/rider/dist/dracula-tufte-rider-<version>.zip`
is.

```sh
code --install-extension themes/vscode/dist/dracula-tufte-vscode-<version>.vsix
```

Or, from the Extensions view: `...` menu -> **Install from VSIX...** -> pick
the file. Either way, reload when prompted, then `Ctrl/Cmd+K Ctrl/Cmd+T` and
pick **Dracula-Tufte (muted)**, **Dracula-Tufte (muted) Light**,
**Dracula-Tufte (muted) Christmas**, **Dracula-Tufte (muted) Thanksgiving**,
**Dracula-Tufte (muted) Chartreuse**, **Dracula-Tufte (muted) St Patrick**,
**Dracula-Tufte (muted) Independence Day**, **Dracula-Tufte (muted) Poland**,
**Dracula-Tufte (muted) Bois Jacques**, **Dracula-Tufte (muted) Aurora**,
**Dracula-Tufte (muted) Birthday**, **Dracula-Tufte (muted) Oktoberfest**,
**Dracula-Tufte (muted) Halloween**, **Dracula-Tufte (muted) Spring Thaw**,
**Dracula-Tufte (muted) April Rain**, or **Dracula-Tufte (muted) Dogwood**.

There is still no marketplace listing, so this is the only install path aside
from the unpacked folder below.

## Unpacked, for editing the theme itself

Extensions view -> `...` menu -> **Install from Location...** -> pick
`themes/vscode/` -> reload when prompted. This is the one install path that
reflects an edited `.in` template without a rebuild, so it is the faster loop
while working on the theme itself; the `.vsix` above is what to ship.

To try it without installing anything, run VS Code's Extension Development
Host instead:

```sh
code --extensionDevelopmentPath="$(pwd)/themes/vscode"
```

## Role mapping

Same accent-to-role assignment as the Rider scheme. See
[`../rider/README.md`](../rider/README.md) for the table. VS Code-only notes:

- **Types are `--purple` at L+0.07**, matching Rider exactly (`entity.name.type`,
  `entity.name.class`, `support.type`, `support.class`). Plain `--purple` stays on
  progress-bar and predefined-symbol roles, which VS Code's `tokenColors` schema
  has no scope for, so it only surfaces on `editorBracketHighlight.foreground5`
  and `markup.italic`.
- **Parameters are `--orange`**, not `--label`. The Rider table lists parameters
  under the orange row alongside numbers and constants; `variable.other.property`
  and `variable.other.member` (object fields) are what take `--label`.
- **Git decorations and diagnostics reuse Zed's already-shipped choices**
  (`../zed/dracula-tufte.json.in`) rather than inventing a second mapping: modified
  and renamed are `--data-1`, added and untracked are `--data-3`, conflicting is
  `--data-2`, errors and deletions are `--red`, warnings are `--orange`.
