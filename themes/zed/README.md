# Dracula-Tufte (muted): Zed theme

The theme file uses schema `v0.2.0`. Zed's `themes` array holds dark, light, and
seasonal themes in one file. The seasonal themes use the season's dark block and are
selected by hand.

## Generated, do not hand-edit

`scripts/create-themes.nu` writes `dracula-tufte.json` from `dracula-tufte.json.in`.
Edit the template.

```sh
nu scripts/create-themes.nu
nu scripts/create-themes.nu --check
```

## Install

```sh
cp themes/zed/dracula-tufte.json ~/.config/zed/themes/
```

Zed picks it up without a restart. `cmd-k cmd-t`, then **Dracula-Tufte (muted)**,
**Dracula-Tufte (muted) Light**, **Dracula-Tufte (muted) Christmas**, **Dracula-Tufte (muted) Thanksgiving**,
**Dracula-Tufte (muted) Chartreuse**, **Dracula-Tufte (muted) St Patrick**,
**Dracula-Tufte (muted) Independence Day**, **Dracula-Tufte (muted) Poland**,
**Dracula-Tufte (muted) Bois Jacques**, **Dracula-Tufte (muted) Aurora**,
**Dracula-Tufte (muted) Birthday**, **Dracula-Tufte (muted) Oktoberfest**,
**Dracula-Tufte (muted) Halloween**, **Dracula-Tufte (muted) Spring Thaw**,
**Dracula-Tufte (muted) April Rain**, or **Dracula-Tufte (muted) Dogwood**.
**Theme: Auto** follows the system appearance and
picks between dark and light on its own, since both live in the one installed file.

## Role mapping

Same accent-to-role assignment as the Rider scheme. See
[`../rider/README.md`](../rider/README.md) for the table. Zed-only decisions:

- **`title` is `--pink` at weight 400**, matching `h1` in the stylesheet rather
  than the bold a Markdown heading usually gets. `emphasis` is `--purple`
  italic (`h2`) and `emphasis.strong` is `--orange` at 600 (`strong`), so a
  Markdown buffer reads in the same colours as the rendered page.
- **`text.literal` is `--green`**, the inline-`code` colour, for the same reason.
- **Terminal ANSI matches `../ghostty/dracula-tufte` slot for slot.** The `dim_*`
  slots have no Ghostty counterpart; they are the accent at 65% over
  `--surface`.
- **Player 1 is `--pink`**, so the primary cursor is the same colour Rider uses.
  Players 2-7 are `--link` and the `--data-*` ramp: collaborator cursors are a
  category, and the ramp is what categories draw from.
