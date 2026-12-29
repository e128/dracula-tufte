#!/usr/bin/env nu
# create-themes.nu regenerates everything under themes/ from tufte-dracula.css,
# then packages the Rider theme as an installable plugin jar and the VS Code
# theme as an installable .vsix.
# Run: `nu scripts/create-themes.nu` | `… --check` | `… --no-jar` | `… --no-vsix`
#
# Each theme is a `.in` template beside its output. The template is the real
# file with every colour replaced by a placeholder, so a diff between the two
# reads as "which colours moved", not "what changed". Placeholders:
#
#   {{green}}                  a :root oklch token, as bare rrggbb
#   {{green.bright}}           the same hue and chroma at L + 0.07 (capped 0.99)
#   {{mix:surface:red:20}}     20% red over surface, mixed in sRGB
#   {{version}}                the template version parsed out of the CSS
#
# Templates write bare hex, never `#rrggbb`, because the `#` belongs to the format, so
# Ghostty and the Rider theme.json write `#{{green}}` and the .icls writes
# `{{green}}`. One placeholder vocabulary, no per-file escaping rule.
#
# Every placeholder resolves against the dark palette by default, since every template
# predates light/dark parity and reads that way unchanged. A `light:` prefix
# (`{{light:green}}`, `{{light:mix:surface:red:20}}`, `{{light:green.bright}}`) forces
# that one placeholder to the light palette instead. Two ways a target uses this:
#
#   - A whole light-mode output file (Rider's `-light.icls`, VS Code's
#     `-light-color-theme.json`, Ghostty's `-light`, iTerm2's light preset) is a
#     separate `.in` template rendered with `--scheme light`, so every bare
#     placeholder in it means light with no prefix needed. This is the shape for a
#     format that only ever carries one appearance per file.
#   - Zed's one file carries both: the dark theme object renders with bare
#     placeholders under the default `--scheme dark` render, and the light theme
#     object beside it in the same template uses `light:`-prefixed placeholders so
#     one render pass produces both. This is the shape for a format whose own
#     schema already holds multiple appearances in one document.
#
# iTerm2's .itermcolors and Passenger's `passenger-themes.json` index are the outputs
# with no `.in` template. A plist color is three float components, not a hex string, so
# there is nothing for `{{}}` substitution to land on in the first, and the second is a
# list of file names with no colour in it at all. `render-itermcolors` builds the plist
# straight from $palette, the same way `package` builds the Rider zip from code, and
# `render-passenger-index` builds the index straight from the THEMES rows. Both are
# gated the same way too: rendered in memory and compared to the file on disk.
#
# ponytail: template + substitution, not a themed-file generator. The colours
# are the only thing that tracks the stylesheet; 20 KB of XML that never moves
# has no business being emitted from a script. oklch -> sRGB comes from
# `.github/palette-check.py --dump` rather than a Nushell reimplementation:
# Nushell has no trig builtins, and a second copy of the Oklab matrix would be
# free to drift from the one CI checks.

# path self is this file, so its dirname is scripts/ and ROOT is the repo above it.
# Everything resolves from ROOT, never from cwd, so this runs from anywhere in the tree.
const ROOT = path self | path dirname | path dirname

# Each row is (template, output, scheme). Theme outputs sit beside their templates,
# but spelling both keeps the list greppable from either direction. `scheme` picks
# which palette bare placeholders resolve against; every row not naming one defaults
# to dark, which is every row that predates light/dark parity.
#
# Rider, VS Code, Ghostty and CotEditor ship light and dark as two rows pointing at
# two templates (an IDE, terminal or syntax-editor theme is one appearance per file
# in all four formats). Every template-bearing target also ships one dark-family row
# per season in the seasonal palette; Rider adds a light row per season beside it,
# since its plugin carries every appearance as its own theme. A target
# whose template carries no appearance name (CotEditor, opencode) reuses its dark
# template for those rows; every other target has a seasonal template beside its base
# one. Zed ships all appearances from the one row above, its own template holding them
# together (see the placeholder comment above), so its seasonal objects live in that
# template rather than in extra rows. Passenger holds dark and light in one file per
# theme, like Zed, so each theme is one row and its light object prefixes every
# placeholder with `light:` or `light-<season>:`; the row's `scheme` picks the dark
# palette. iTerm2 has no `.in` template at all, so it is not in this list; see
# `render-itermcolors` below. Passenger's theme source also needs an index, which
# `render-passenger-index` derives from these rows.
#
# CotEditor pairs themes by name: two files whose names differ only by a trailing
# " (Dark)" or " (Light)" switch together when the window appearance changes. The
# space matters. Keep both names in that shape or the pair silently stops pairing.
const THEMES = [
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte (Dark).cottheme", scheme: "dark"}
  {template: "themes/coteditor/Dracula-Tufte (Light).cottheme.in", output: "themes/coteditor/Dracula-Tufte (Light).cottheme", scheme: "light"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Christmas (Dark).cottheme", scheme: "christmas"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Thanksgiving (Dark).cottheme", scheme: "thanksgiving"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Chartreuse (Dark).cottheme", scheme: "chartreuse"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte St Patrick (Dark).cottheme", scheme: "st-patrick"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Independence Day (Dark).cottheme", scheme: "independence-day"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Poland (Dark).cottheme", scheme: "poland"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Bois Jacques (Dark).cottheme", scheme: "bois-jacques"}
  {template: "themes/ghostty/dracula-tufte.in", output: "themes/ghostty/dracula-tufte", scheme: "dark"}
  {template: "themes/ghostty/dracula-tufte-light.in", output: "themes/ghostty/dracula-tufte-light", scheme: "light"}
  {template: "themes/ghostty/dracula-tufte-xmas.in", output: "themes/ghostty/dracula-tufte-xmas", scheme: "christmas"}
  {template: "themes/ghostty/dracula-tufte-thanksgiving.in", output: "themes/ghostty/dracula-tufte-thanksgiving", scheme: "thanksgiving"}
  {template: "themes/ghostty/dracula-tufte-chartreuse.in", output: "themes/ghostty/dracula-tufte-chartreuse", scheme: "chartreuse"}
  {template: "themes/ghostty/dracula-tufte-st-patrick.in", output: "themes/ghostty/dracula-tufte-st-patrick", scheme: "st-patrick"}
  {template: "themes/ghostty/dracula-tufte-independence-day.in", output: "themes/ghostty/dracula-tufte-independence-day", scheme: "independence-day"}
  {template: "themes/ghostty/dracula-tufte-poland.in", output: "themes/ghostty/dracula-tufte-poland", scheme: "poland"}
  {template: "themes/ghostty/dracula-tufte-bois-jacques.in", output: "themes/ghostty/dracula-tufte-bois-jacques", scheme: "bois-jacques"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte.json", scheme: "dark"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-christmas.json", scheme: "christmas"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-thanksgiving.json", scheme: "thanksgiving"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-chartreuse.json", scheme: "chartreuse"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-st-patrick.json", scheme: "st-patrick"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-independence-day.json", scheme: "independence-day"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-poland.json", scheme: "poland"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-bois-jacques.json", scheme: "bois-jacques"}
  {template: "themes/rider/dracula-tufte.icls.in", output: "themes/rider/dracula-tufte.icls", scheme: "dark"}
  {template: "themes/rider/dracula-tufte-light.icls.in", output: "themes/rider/dracula-tufte-light.icls", scheme: "light"}
  {template: "themes/rider/dracula-tufte-xmas.icls.in", output: "themes/rider/dracula-tufte-xmas.icls", scheme: "christmas"}
  {template: "themes/rider/dracula-tufte-thanksgiving.icls.in", output: "themes/rider/dracula-tufte-thanksgiving.icls", scheme: "thanksgiving"}
  {template: "themes/rider/dracula-tufte-chartreuse.icls.in", output: "themes/rider/dracula-tufte-chartreuse.icls", scheme: "chartreuse"}
  {template: "themes/rider/dracula-tufte-st-patrick.icls.in", output: "themes/rider/dracula-tufte-st-patrick.icls", scheme: "st-patrick"}
  {template: "themes/rider/dracula-tufte-independence-day.icls.in", output: "themes/rider/dracula-tufte-independence-day.icls", scheme: "independence-day"}
  {template: "themes/rider/dracula-tufte-poland.icls.in", output: "themes/rider/dracula-tufte-poland.icls", scheme: "poland"}
  {template: "themes/rider/dracula-tufte-bois-jacques.icls.in", output: "themes/rider/dracula-tufte-bois-jacques.icls", scheme: "bois-jacques"}
  {template: "themes/rider/dracula-tufte-xmas-light.icls.in", output: "themes/rider/dracula-tufte-xmas-light.icls", scheme: "light-christmas"}
  {template: "themes/rider/dracula-tufte-thanksgiving-light.icls.in", output: "themes/rider/dracula-tufte-thanksgiving-light.icls", scheme: "light-thanksgiving"}
  {template: "themes/rider/dracula-tufte-chartreuse-light.icls.in", output: "themes/rider/dracula-tufte-chartreuse-light.icls", scheme: "light-chartreuse"}
  {template: "themes/rider/dracula-tufte-st-patrick-light.icls.in", output: "themes/rider/dracula-tufte-st-patrick-light.icls", scheme: "light-st-patrick"}
  {template: "themes/rider/dracula-tufte-independence-day-light.icls.in", output: "themes/rider/dracula-tufte-independence-day-light.icls", scheme: "light-independence-day"}
  {template: "themes/rider/dracula-tufte-poland-light.icls.in", output: "themes/rider/dracula-tufte-poland-light.icls", scheme: "light-poland"}
  {template: "themes/rider/dracula-tufte-bois-jacques-light.icls.in", output: "themes/rider/dracula-tufte-bois-jacques-light.icls", scheme: "light-bois-jacques"}
  {template: "themes/rider/dracula-tufte.theme.json.in", output: "themes/rider/dracula-tufte.theme.json", scheme: "dark"}
  {template: "themes/rider/dracula-tufte-light.theme.json.in", output: "themes/rider/dracula-tufte-light.theme.json", scheme: "light"}
  {template: "themes/rider/dracula-tufte-xmas.theme.json.in", output: "themes/rider/dracula-tufte-xmas.theme.json", scheme: "christmas"}
  {template: "themes/rider/dracula-tufte-thanksgiving.theme.json.in", output: "themes/rider/dracula-tufte-thanksgiving.theme.json", scheme: "thanksgiving"}
  {template: "themes/rider/dracula-tufte-chartreuse.theme.json.in", output: "themes/rider/dracula-tufte-chartreuse.theme.json", scheme: "chartreuse"}
  {template: "themes/rider/dracula-tufte-st-patrick.theme.json.in", output: "themes/rider/dracula-tufte-st-patrick.theme.json", scheme: "st-patrick"}
  {template: "themes/rider/dracula-tufte-independence-day.theme.json.in", output: "themes/rider/dracula-tufte-independence-day.theme.json", scheme: "independence-day"}
  {template: "themes/rider/dracula-tufte-poland.theme.json.in", output: "themes/rider/dracula-tufte-poland.theme.json", scheme: "poland"}
  {template: "themes/rider/dracula-tufte-bois-jacques.theme.json.in", output: "themes/rider/dracula-tufte-bois-jacques.theme.json", scheme: "bois-jacques"}
  {template: "themes/rider/dracula-tufte-xmas-light.theme.json.in", output: "themes/rider/dracula-tufte-xmas-light.theme.json", scheme: "light-christmas"}
  {template: "themes/rider/dracula-tufte-thanksgiving-light.theme.json.in", output: "themes/rider/dracula-tufte-thanksgiving-light.theme.json", scheme: "light-thanksgiving"}
  {template: "themes/rider/dracula-tufte-chartreuse-light.theme.json.in", output: "themes/rider/dracula-tufte-chartreuse-light.theme.json", scheme: "light-chartreuse"}
  {template: "themes/rider/dracula-tufte-st-patrick-light.theme.json.in", output: "themes/rider/dracula-tufte-st-patrick-light.theme.json", scheme: "light-st-patrick"}
  {template: "themes/rider/dracula-tufte-independence-day-light.theme.json.in", output: "themes/rider/dracula-tufte-independence-day-light.theme.json", scheme: "light-independence-day"}
  {template: "themes/rider/dracula-tufte-poland-light.theme.json.in", output: "themes/rider/dracula-tufte-poland-light.theme.json", scheme: "light-poland"}
  {template: "themes/rider/dracula-tufte-bois-jacques-light.theme.json.in", output: "themes/rider/dracula-tufte-bois-jacques-light.theme.json", scheme: "light-bois-jacques"}
  {template: "themes/rider/META-INF/plugin.xml.in", output: "themes/rider/META-INF/plugin.xml", scheme: "dark"}
  {template: "themes/tmux/dracula-tufte.conf.in", output: "themes/tmux/dracula-tufte.conf", scheme: "dark"}
  {template: "themes/tmux/dracula-tufte-christmas.conf.in", output: "themes/tmux/dracula-tufte-christmas.conf", scheme: "christmas"}
  {template: "themes/tmux/dracula-tufte-thanksgiving.conf.in", output: "themes/tmux/dracula-tufte-thanksgiving.conf", scheme: "thanksgiving"}
  {template: "themes/tmux/dracula-tufte-chartreuse.conf.in", output: "themes/tmux/dracula-tufte-chartreuse.conf", scheme: "chartreuse"}
  {template: "themes/tmux/dracula-tufte-st-patrick.conf.in", output: "themes/tmux/dracula-tufte-st-patrick.conf", scheme: "st-patrick"}
  {template: "themes/tmux/dracula-tufte-independence-day.conf.in", output: "themes/tmux/dracula-tufte-independence-day.conf", scheme: "independence-day"}
  {template: "themes/tmux/dracula-tufte-poland.conf.in", output: "themes/tmux/dracula-tufte-poland.conf", scheme: "poland"}
  {template: "themes/tmux/dracula-tufte-bois-jacques.conf.in", output: "themes/tmux/dracula-tufte-bois-jacques.conf", scheme: "bois-jacques"}
  {template: "themes/vscode/extension.vsixmanifest.in", output: "themes/vscode/extension.vsixmanifest", scheme: "dark"}
  {template: "LICENSE", output: "themes/vscode/LICENSE.txt", scheme: "dark"}
  {template: "themes/vscode/package.json.in", output: "themes/vscode/package.json", scheme: "dark"}
  {template: "themes/vscode/themes/dracula-tufte-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-color-theme.json", scheme: "dark"}
  {template: "themes/vscode/themes/dracula-tufte-light-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-light-color-theme.json", scheme: "light"}
  {template: "themes/vscode/themes/dracula-tufte-christmas-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-christmas-color-theme.json", scheme: "christmas"}
  {template: "themes/vscode/themes/dracula-tufte-thanksgiving-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-thanksgiving-color-theme.json", scheme: "thanksgiving"}
  {template: "themes/vscode/themes/dracula-tufte-chartreuse-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-chartreuse-color-theme.json", scheme: "chartreuse"}
  {template: "themes/vscode/themes/dracula-tufte-st-patrick-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-st-patrick-color-theme.json", scheme: "st-patrick"}
  {template: "themes/vscode/themes/dracula-tufte-independence-day-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-independence-day-color-theme.json", scheme: "independence-day"}
  {template: "themes/vscode/themes/dracula-tufte-poland-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-poland-color-theme.json", scheme: "poland"}
  {template: "themes/vscode/themes/dracula-tufte-bois-jacques-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-bois-jacques-color-theme.json", scheme: "bois-jacques"}
  {template: "themes/zed/dracula-tufte.json.in", output: "themes/zed/dracula-tufte.json", scheme: "dark"}
  {template: "themes/ghostty/dracula-tufte-spring-thaw.in", output: "themes/ghostty/dracula-tufte-spring-thaw", scheme: "spring-thaw"}
  {template: "themes/ghostty/dracula-tufte-april-rain.in", output: "themes/ghostty/dracula-tufte-april-rain", scheme: "april-rain"}
  {template: "themes/ghostty/dracula-tufte-dogwood.in", output: "themes/ghostty/dracula-tufte-dogwood", scheme: "dogwood"}
  {template: "themes/ghostty/dracula-tufte-halloween.in", output: "themes/ghostty/dracula-tufte-halloween", scheme: "halloween"}
  {template: "themes/ghostty/dracula-tufte-aurora.in", output: "themes/ghostty/dracula-tufte-aurora", scheme: "aurora"}
  {template: "themes/ghostty/dracula-tufte-oktoberfest.in", output: "themes/ghostty/dracula-tufte-oktoberfest", scheme: "oktoberfest"}
  {template: "themes/ghostty/dracula-tufte-birthday.in", output: "themes/ghostty/dracula-tufte-birthday", scheme: "birthday"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Spring Thaw (Dark).cottheme", scheme: "spring-thaw"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte April Rain (Dark).cottheme", scheme: "april-rain"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Dogwood (Dark).cottheme", scheme: "dogwood"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Halloween (Dark).cottheme", scheme: "halloween"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Aurora (Dark).cottheme", scheme: "aurora"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Oktoberfest (Dark).cottheme", scheme: "oktoberfest"}
  {template: "themes/coteditor/Dracula-Tufte (Dark).cottheme.in", output: "themes/coteditor/Dracula-Tufte Birthday (Dark).cottheme", scheme: "birthday"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-spring-thaw.json", scheme: "spring-thaw"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-april-rain.json", scheme: "april-rain"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-dogwood.json", scheme: "dogwood"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-halloween.json", scheme: "halloween"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-aurora.json", scheme: "aurora"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-oktoberfest.json", scheme: "oktoberfest"}
  {template: "themes/opencode/dracula-tufte.json.in", output: "themes/opencode/dracula-tufte-birthday.json", scheme: "birthday"}
  {template: "themes/passenger/dracula-tufte.json.in", output: "themes/passenger/dracula-tufte.json", scheme: "dark"}
  {template: "themes/passenger/dracula-tufte-christmas.json.in", output: "themes/passenger/dracula-tufte-christmas.json", scheme: "christmas"}
  {template: "themes/passenger/dracula-tufte-thanksgiving.json.in", output: "themes/passenger/dracula-tufte-thanksgiving.json", scheme: "thanksgiving"}
  {template: "themes/passenger/dracula-tufte-chartreuse.json.in", output: "themes/passenger/dracula-tufte-chartreuse.json", scheme: "chartreuse"}
  {template: "themes/passenger/dracula-tufte-st-patrick.json.in", output: "themes/passenger/dracula-tufte-st-patrick.json", scheme: "st-patrick"}
  {template: "themes/passenger/dracula-tufte-independence-day.json.in", output: "themes/passenger/dracula-tufte-independence-day.json", scheme: "independence-day"}
  {template: "themes/passenger/dracula-tufte-poland.json.in", output: "themes/passenger/dracula-tufte-poland.json", scheme: "poland"}
  {template: "themes/passenger/dracula-tufte-bois-jacques.json.in", output: "themes/passenger/dracula-tufte-bois-jacques.json", scheme: "bois-jacques"}
  {template: "themes/passenger/dracula-tufte-spring-thaw.json.in", output: "themes/passenger/dracula-tufte-spring-thaw.json", scheme: "spring-thaw"}
  {template: "themes/passenger/dracula-tufte-april-rain.json.in", output: "themes/passenger/dracula-tufte-april-rain.json", scheme: "april-rain"}
  {template: "themes/passenger/dracula-tufte-dogwood.json.in", output: "themes/passenger/dracula-tufte-dogwood.json", scheme: "dogwood"}
  {template: "themes/passenger/dracula-tufte-halloween.json.in", output: "themes/passenger/dracula-tufte-halloween.json", scheme: "halloween"}
  {template: "themes/passenger/dracula-tufte-aurora.json.in", output: "themes/passenger/dracula-tufte-aurora.json", scheme: "aurora"}
  {template: "themes/passenger/dracula-tufte-oktoberfest.json.in", output: "themes/passenger/dracula-tufte-oktoberfest.json", scheme: "oktoberfest"}
  {template: "themes/passenger/dracula-tufte-birthday.json.in", output: "themes/passenger/dracula-tufte-birthday.json", scheme: "birthday"}
  {template: "themes/rider/dracula-tufte-spring-thaw.icls.in", output: "themes/rider/dracula-tufte-spring-thaw.icls", scheme: "spring-thaw"}
  {template: "themes/rider/dracula-tufte-april-rain.icls.in", output: "themes/rider/dracula-tufte-april-rain.icls", scheme: "april-rain"}
  {template: "themes/rider/dracula-tufte-dogwood.icls.in", output: "themes/rider/dracula-tufte-dogwood.icls", scheme: "dogwood"}
  {template: "themes/rider/dracula-tufte-halloween.icls.in", output: "themes/rider/dracula-tufte-halloween.icls", scheme: "halloween"}
  {template: "themes/rider/dracula-tufte-spring-thaw.theme.json.in", output: "themes/rider/dracula-tufte-spring-thaw.theme.json", scheme: "spring-thaw"}
  {template: "themes/rider/dracula-tufte-april-rain.theme.json.in", output: "themes/rider/dracula-tufte-april-rain.theme.json", scheme: "april-rain"}
  {template: "themes/rider/dracula-tufte-dogwood.theme.json.in", output: "themes/rider/dracula-tufte-dogwood.theme.json", scheme: "dogwood"}
  {template: "themes/rider/dracula-tufte-halloween.theme.json.in", output: "themes/rider/dracula-tufte-halloween.theme.json", scheme: "halloween"}
  {template: "themes/rider/dracula-tufte-spring-thaw-light.icls.in", output: "themes/rider/dracula-tufte-spring-thaw-light.icls", scheme: "light-spring-thaw"}
  {template: "themes/rider/dracula-tufte-april-rain-light.icls.in", output: "themes/rider/dracula-tufte-april-rain-light.icls", scheme: "light-april-rain"}
  {template: "themes/rider/dracula-tufte-dogwood-light.icls.in", output: "themes/rider/dracula-tufte-dogwood-light.icls", scheme: "light-dogwood"}
  {template: "themes/rider/dracula-tufte-halloween-light.icls.in", output: "themes/rider/dracula-tufte-halloween-light.icls", scheme: "light-halloween"}
  {template: "themes/rider/dracula-tufte-spring-thaw-light.theme.json.in", output: "themes/rider/dracula-tufte-spring-thaw-light.theme.json", scheme: "light-spring-thaw"}
  {template: "themes/rider/dracula-tufte-april-rain-light.theme.json.in", output: "themes/rider/dracula-tufte-april-rain-light.theme.json", scheme: "light-april-rain"}
  {template: "themes/rider/dracula-tufte-dogwood-light.theme.json.in", output: "themes/rider/dracula-tufte-dogwood-light.theme.json", scheme: "light-dogwood"}
  {template: "themes/rider/dracula-tufte-halloween-light.theme.json.in", output: "themes/rider/dracula-tufte-halloween-light.theme.json", scheme: "light-halloween"}
  {template: "themes/rider/dracula-tufte-aurora.icls.in", output: "themes/rider/dracula-tufte-aurora.icls", scheme: "aurora"}
  {template: "themes/rider/dracula-tufte-aurora.theme.json.in", output: "themes/rider/dracula-tufte-aurora.theme.json", scheme: "aurora"}
  {template: "themes/rider/dracula-tufte-aurora-light.icls.in", output: "themes/rider/dracula-tufte-aurora-light.icls", scheme: "light-aurora"}
  {template: "themes/rider/dracula-tufte-aurora-light.theme.json.in", output: "themes/rider/dracula-tufte-aurora-light.theme.json", scheme: "light-aurora"}
  {template: "themes/rider/dracula-tufte-oktoberfest.icls.in", output: "themes/rider/dracula-tufte-oktoberfest.icls", scheme: "oktoberfest"}
  {template: "themes/rider/dracula-tufte-oktoberfest.theme.json.in", output: "themes/rider/dracula-tufte-oktoberfest.theme.json", scheme: "oktoberfest"}
  {template: "themes/rider/dracula-tufte-oktoberfest-light.icls.in", output: "themes/rider/dracula-tufte-oktoberfest-light.icls", scheme: "light-oktoberfest"}
  {template: "themes/rider/dracula-tufte-oktoberfest-light.theme.json.in", output: "themes/rider/dracula-tufte-oktoberfest-light.theme.json", scheme: "light-oktoberfest"}
  {template: "themes/rider/dracula-tufte-birthday.icls.in", output: "themes/rider/dracula-tufte-birthday.icls", scheme: "birthday"}
  {template: "themes/rider/dracula-tufte-birthday.theme.json.in", output: "themes/rider/dracula-tufte-birthday.theme.json", scheme: "birthday"}
  {template: "themes/rider/dracula-tufte-birthday-light.icls.in", output: "themes/rider/dracula-tufte-birthday-light.icls", scheme: "light-birthday"}
  {template: "themes/rider/dracula-tufte-birthday-light.theme.json.in", output: "themes/rider/dracula-tufte-birthday-light.theme.json", scheme: "light-birthday"}
  {template: "themes/tmux/dracula-tufte-spring-thaw.conf.in", output: "themes/tmux/dracula-tufte-spring-thaw.conf", scheme: "spring-thaw"}
  {template: "themes/tmux/dracula-tufte-april-rain.conf.in", output: "themes/tmux/dracula-tufte-april-rain.conf", scheme: "april-rain"}
  {template: "themes/tmux/dracula-tufte-dogwood.conf.in", output: "themes/tmux/dracula-tufte-dogwood.conf", scheme: "dogwood"}
  {template: "themes/tmux/dracula-tufte-halloween.conf.in", output: "themes/tmux/dracula-tufte-halloween.conf", scheme: "halloween"}
  {template: "themes/tmux/dracula-tufte-aurora.conf.in", output: "themes/tmux/dracula-tufte-aurora.conf", scheme: "aurora"}
  {template: "themes/tmux/dracula-tufte-oktoberfest.conf.in", output: "themes/tmux/dracula-tufte-oktoberfest.conf", scheme: "oktoberfest"}
  {template: "themes/tmux/dracula-tufte-birthday.conf.in", output: "themes/tmux/dracula-tufte-birthday.conf", scheme: "birthday"}
  {template: "themes/vscode/themes/dracula-tufte-spring-thaw-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-spring-thaw-color-theme.json", scheme: "spring-thaw"}
  {template: "themes/vscode/themes/dracula-tufte-april-rain-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-april-rain-color-theme.json", scheme: "april-rain"}
  {template: "themes/vscode/themes/dracula-tufte-dogwood-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-dogwood-color-theme.json", scheme: "dogwood"}
  {template: "themes/vscode/themes/dracula-tufte-halloween-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-halloween-color-theme.json", scheme: "halloween"}
  {template: "themes/vscode/themes/dracula-tufte-aurora-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-aurora-color-theme.json", scheme: "aurora"}
  {template: "themes/vscode/themes/dracula-tufte-oktoberfest-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-oktoberfest-color-theme.json", scheme: "oktoberfest"}
  {template: "themes/vscode/themes/dracula-tufte-birthday-color-theme.json.in", output: "themes/vscode/themes/dracula-tufte-birthday-color-theme.json", scheme: "birthday"}
]

# iTerm2's ANSI slots, in the same hue-to-slot assignment the Ghostty template already
# settled on. Kept as one table so a future terminal target reuses it by name instead
# of re-deriving which token is "yellow".
const ANSI_SLOTS = [
  {idx: 0,  key: "surface-alt"}
  {idx: 1,  key: "red"}
  {idx: 2,  key: "green"}
  {idx: 3,  key: "data-4"}
  {idx: 4,  key: "data-1"}
  {idx: 5,  key: "purple"}
  {idx: 6,  key: "link"}
  {idx: 7,  key: "label"}
  {idx: 8,  key: "rule-light"}
  {idx: 9,  key: "red.bright"}
  {idx: 10, key: "green.bright"}
  {idx: 11, key: "orange"}
  {idx: 12, key: "data-1.bright"}
  {idx: 13, key: "pink"}
  {idx: 14, key: "link.bright"}
  {idx: 15, key: "on-surface.bright"}
]

const ITERM_OUT = "themes/iterm2/dracula-tufte.itermcolors"
const ITERM_LIGHT_OUT = "themes/iterm2/dracula-tufte-light.itermcolors"

def main [
  --check       # render in memory and fail on drift instead of writing
  --no-jar      # skip Rider packaging, just write the theme files
  --no-vsix     # skip VS Code packaging, just write the theme files
] {
  let palette = (^python3 ($ROOT | path join ".github/palette-check.py") --dump | from json)
  let version = (version-of-css)

  mut drift = []
  for row in $THEMES {
    let template = ($ROOT | path join $row.template)
    let out = ($ROOT | path join $row.output)
    let rendered = (render (open --raw $template) $palette $version $row.scheme)
    # A Passenger theme is strict JSON, and a stray comma or an unquoted token is a
    # theme Passenger refuses whole. Byte comparison cannot see that: a malformed
    # template and its malformed output agree. Parse the rendered text here so the
    # gate reaches the thing the format actually requires.
    if ($row.output | str starts-with "themes/passenger/") {
      if ($row.output | str ends-with ".json") {
        $rendered | from json | ignore
      }
    }
    if $check {
      if (not ($out | path exists)) or (open --raw $out) != $rendered {
        $drift = ($drift | append $row.output)
      }
    } else {
      $rendered | save --force --raw $out
      print $"  → ($row.output)"
    }
  }

  # Passenger's theme source is a folder holding a passenger-themes.json that lists
  # its files. Build it from the THEMES rows rather than keep a second list in the
  # template: a row that renders a theme the index does not name is a theme Passenger
  # never offers, and the two would drift apart in silence.
  let passenger_themes = ($THEMES
    | where {|r| ($r.output | path dirname) == "themes/passenger"}
    | where {|r| ($r.output | path basename) | str ends-with ".json"}
    | get output
    | each {|o| $o | path basename})
  let passenger_index = (render-passenger-index $passenger_themes)
  let passenger_index_path = ($ROOT | path join "themes" "passenger" "passenger-themes.json")
  if $check {
    if (not ($passenger_index_path | path exists)) or (open --raw $passenger_index_path) != $passenger_index {
      $drift = ($drift | append "themes/passenger/passenger-themes.json")
    }
  } else {
    $passenger_index | save --force --raw $passenger_index_path
    print "  → themes/passenger/passenger-themes.json"
  }

  for pair in [
    {out: $ITERM_OUT, scheme: "dark"}
    {out: $ITERM_LIGHT_OUT, scheme: "light"}
    {out: "themes/iterm2/dracula-tufte-christmas.itermcolors", scheme: "christmas"}
    {out: "themes/iterm2/dracula-tufte-thanksgiving.itermcolors", scheme: "thanksgiving"}
    {out: "themes/iterm2/dracula-tufte-chartreuse.itermcolors", scheme: "chartreuse"}
    {out: "themes/iterm2/dracula-tufte-st-patrick.itermcolors", scheme: "st-patrick"}
    {out: "themes/iterm2/dracula-tufte-independence-day.itermcolors", scheme: "independence-day"}
    {out: "themes/iterm2/dracula-tufte-poland.itermcolors", scheme: "poland"}
    {out: "themes/iterm2/dracula-tufte-bois-jacques.itermcolors", scheme: "bois-jacques"}
    {out: "themes/iterm2/dracula-tufte-spring-thaw.itermcolors", scheme: "spring-thaw"}
    {out: "themes/iterm2/dracula-tufte-april-rain.itermcolors", scheme: "april-rain"}
    {out: "themes/iterm2/dracula-tufte-dogwood.itermcolors", scheme: "dogwood"}
    {out: "themes/iterm2/dracula-tufte-halloween.itermcolors", scheme: "halloween"}
    {out: "themes/iterm2/dracula-tufte-aurora.itermcolors", scheme: "aurora"}
    {out: "themes/iterm2/dracula-tufte-oktoberfest.itermcolors", scheme: "oktoberfest"}
    {out: "themes/iterm2/dracula-tufte-birthday.itermcolors", scheme: "birthday"}
  ] {
    let iterm_path = ($ROOT | path join $pair.out)
    let iterm_rendered = (render-itermcolors $palette $version $pair.scheme)
    if $check {
      if (not ($iterm_path | path exists)) or (open --raw $iterm_path) != $iterm_rendered {
        $drift = ($drift | append $pair.out)
      }
    } else {
      $iterm_rendered | save --force --raw $iterm_path
      print $"  → ($pair.out)"
    }
  }

  let plugin = (plugin-path $version)
  if not $no_jar {
    if $check {
      # Build a throwaway and compare bytes. Only meaningful because package
      # freezes every entry timestamp. See there.
      let probe = ($plugin | path dirname | path join ".probe.zip")
      package $probe $version
      if (not ($plugin | path exists)) or (open --raw $plugin) != (open --raw $probe) {
        $drift = ($drift | append ($plugin | path relative-to $ROOT))
      }
      rm --force $probe
      # A plugin for a version we no longer build is installable and unmaintained.
      # `bump` deletes them; this is what notices when something else did not.
      # Globs .jar too: the bare-jar artefact this replaced must not linger, since
      # it is the shape Install Plugin from Disk refuses.
      for old in (glob ($plugin | path dirname | path join "*.{jar,zip}")) {
        if $old != $plugin and ($old | path basename | str starts-with "dracula-tufte-rider-") {
          $drift = ($drift | append $"($old | path relative-to $ROOT) , built for a version no longer stamped")
        }
      }
    } else {
      package $plugin $version
      print $"  → ($plugin | path relative-to $ROOT)"
      print "Install: Rider → Settings → Plugins → gear → Install Plugin from Disk…"
    }
  }

  let vsix = (vscode-plugin-path $version)
  if not $no_vsix {
    if $check {
      # Same reproducible-bytes probe the Rider jar uses above, for the same reason:
      # the vsix is tracked, and a drift here ships a stale one to whoever installs it.
      let probe = ($vsix | path dirname | path join ".probe.vsix")
      package-vscode $probe $version
      if (not ($vsix | path exists)) or (open --raw $vsix) != (open --raw $probe) {
        $drift = ($drift | append ($vsix | path relative-to $ROOT))
      }
      rm --force $probe
      for old in (glob ($vsix | path dirname | path join "dracula-tufte-vscode-*.vsix")) {
        if $old != $vsix {
          $drift = ($drift | append $"($old | path relative-to $ROOT) , built for a version no longer stamped")
        }
      }
    } else {
      package-vscode $vsix $version
      print $"  → ($vsix | path relative-to $ROOT)"
      print $"Install: code --install-extension ($vsix | path relative-to $ROOT)"
    }
  }

  if $check {
    if ($drift | is-empty) {
      print "Themes fresh."
    } else {
      $drift | each {|f| print $"STALE: ($f). Run `nu scripts/create-themes.nu`" }
      exit 1
    }
  }
}

def plugin-path [version: string]: nothing -> path {
  $ROOT | path join "themes" "rider" "dist" $"dracula-tufte-rider-($version).zip"
}

def vscode-plugin-path [version: string]: nothing -> path {
  $ROOT | path join "themes" "vscode" "dist" $"dracula-tufte-vscode-($version).vsix"
}

# Passenger reads a folder as a theme source when it holds passenger-themes.json,
# a list of the theme files inside it. The list is derived from the same THEMES rows
# that render the files, so it cannot name a theme that was not written or omit one
# that was. It is not a .in template: there is nothing in it to substitute, and a
# second hand-kept list is exactly the drift this avoids.
def render-passenger-index [themes: list<string>]: nothing -> string {
  let lines = ($themes | each {|t| "    " + ($t | to json -r)} | str join ",\n")
  [
    "{"
    '  "format": 1,'
    '  "themes": ['
    $lines
    "  ],"
    '  "codeColours": []'
    "}"
    ""
  ] | str join "\n"
}

# Line 2 of the stylesheet is machine-read in three places already (build-sample.nu,
# maintain.nu bump, and here). Fail loudly rather than stamping a plugin "v", because a
# jar with a blank version installs fine and then never updates.
def version-of-css []: nothing -> string {
  let line = (open --raw ($ROOT | path join "tufte-dracula.css") | lines | get 1)
  let m = ($line | parse --regex 'v(?<v>\d+\.\d+\.\d+)')
  if ($m | is-empty) {
    error make {msg: $"tufte-dracula.css line 2 carries no version: ($line)"}
  }
  $m | first | get v
}

def render [text: string, palette: record, version: string, scheme: string = "dark"]: nothing -> string {
  mut out = $text
  for key in ($text | parse --regex '\{\{(?<k>[^}]+)\}\}' | get k | uniq) {
    $out = ($out | str replace --all $"{{($key)}}" (resolve $key $palette $version $scheme))
  }
  $out
}

# `key` resolves against the palette named by `scheme` (`dark`, `light`, or a season such as
# `christmas`, or that season's light pair `light-christmas`), unless it carries a palette name
# as its prefix (any `--dump` name, such as `light:`, `christmas:` or `light-christmas:`), which
# wins regardless of `scheme`. See the THEMES placeholder comment above for which templates need
# the prefix.
def resolve [key: string, palette: record, version: string, scheme: string = "dark"]: nothing -> string {
  if $key == "version" { return $version }

  let i = ($key | str index-of ":")
  if $i > 0 {
    let prefix = ($key | str substring ..<$i)
    if $prefix in ($palette | columns) {
      return (resolve-flat ($key | str substring ($i + 1)..) ($palette | get $prefix))
    }
  }
  resolve-flat $key ($palette | get $scheme)
}

def resolve-flat [key: string, flat: record]: nothing -> string {
  if ($key | str starts-with "mix:") {
    let p = ($key | split row ":")
    if ($p | length) != 4 {
      error make {msg: $"bad placeholder {{($key)}}: want mix:base:accent:percent"}
    }
    return (mix (token $flat $p.1) (token $flat $p.2) ($p.3 | into float))
  }

  if ($key | str ends-with ".bright") {
    let name = ($key | str replace ".bright" "")
    return (field $flat $name "bright")
  }

  token $flat $key
}

def token [palette: record, name: string]: nothing -> string {
  field $palette $name "hex"
}

def field [palette: record, name: string, which: string]: nothing -> string {
  if $name not-in ($palette | columns) {
    error make {msg: $"--($name) is not an oklch token in tufte-dracula.css :root"}
  }
  $palette | get $name | get $which | str substring 1..
}

def mix [base: string, accent: string, percent: float]: nothing -> string {
  let t = ($percent / 100)
  [0 1 2] | each {|i|
    let a = (channel $base $i)
    let b = (channel $accent $i)
    ($a + (($b - $a) * $t)) | math round | into int | byte-hex
  } | str join
}

def channel [hex: string, i: int]: nothing -> int {
  # One digit at a time: a pair such as `0b` reads as a binary prefix to `into int --radix 16`.
  let hi = ($hex | str substring ($i * 2)..<($i * 2 + 1) | into int --radix 16)
  let lo = ($hex | str substring ($i * 2 + 1)..<($i * 2 + 2) | into int --radix 16)
  $hi * 16 + $lo
}

def byte-hex []: int -> string {
  $in | format number | get lowerhex | str replace "0x" ""
      | fill --alignment right --character "0" --width 2
}

def iterm-component [hex: string, i: int]: nothing -> string {
  ((channel $hex $i) | into float) / 255 | into string
}

def iterm-real-dict [hex: string, alpha: float]: nothing -> string {
  [
    "  <dict>"
    "    <key>Color Space</key>"
    "    <string>sRGB</string>"
    "    <key>Red Component</key>"
    $"    <real>(iterm-component $hex 0)</real>"
    "    <key>Green Component</key>"
    $"    <real>(iterm-component $hex 1)</real>"
    "    <key>Blue Component</key>"
    $"    <real>(iterm-component $hex 2)</real>"
    "    <key>Alpha Component</key>"
    $"    <real>($alpha)</real>"
    "  </dict>"
  ] | str join "\n"
}

def iterm-key [name: string, hex: string, alpha: float]: nothing -> string {
  [$"  <key>($name)</key>" (iterm-real-dict $hex $alpha)] | str join "\n"
}

# Same slot map the Ghostty template renders, projected into iTerm2's
# float-component plist instead of a `theme = ` key file. iTerm2 has no single-file
# dual-mode option: a profile's "Use different colors for light and dark mode" takes
# two separately-imported presets, so `scheme` picks which palette this pass renders
# and main() calls this once per appearance and once per season.
def render-itermcolors [palette: record, version: string, scheme: string = "dark"]: nothing -> string {
  mut entries = []
  for slot in $ANSI_SLOTS {
    $entries = ($entries | append (iterm-key $"Ansi ($slot.idx) Color" (resolve $slot.key $palette $version $scheme) 1.0))
  }
  $entries = ($entries | append (iterm-key "Background Color" (resolve "surface" $palette $version $scheme) 1.0))
  $entries = ($entries | append (iterm-key "Foreground Color" (resolve "on-surface" $palette $version $scheme) 1.0))
  $entries = ($entries | append (iterm-key "Bold Color" (resolve "on-surface" $palette $version $scheme) 1.0))
  $entries = ($entries | append (iterm-key "Cursor Color" (resolve "pink" $palette $version $scheme) 1.0))
  $entries = ($entries | append (iterm-key "Cursor Text Color" (resolve "surface" $palette $version $scheme) 1.0))
  $entries = ($entries | append (iterm-key "Cursor Guide Color" (resolve "code-bg.bright" $palette $version $scheme) 0.25))
  $entries = ($entries | append (iterm-key "Selection Color" (resolve "code-bg.bright" $palette $version $scheme) 1.0))
  $entries = ($entries | append (iterm-key "Selected Text Color" (resolve "on-surface" $palette $version $scheme) 1.0))
  $entries = ($entries | append (iterm-key "Link Color" (resolve "link" $palette $version $scheme) 1.0))

  [
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
    '<plist version="1.0">'
    '<dict>'
    ($entries | str join "\n")
    '</dict>'
    '</plist>'
    ''
  ] | str join "\n"
}

# Rider loads a UI theme only from a plugin, so the installable artefact is built
# here, and it is a zip wrapping a jar, not a bare jar. That distinction is the
# whole reason this function is shaped the way it is.
#
# A bare jar dropped straight into `<config>/plugins/` loads fine. Verified: Rider
# 2026.2 logs `Loaded custom plugins: … Dracula-Tufte (muted) …` and the theme
# appears. What a bare jar does NOT survive is Settings → Plugins → gear → Install
# Plugin from Disk…, which refused it on a second machine while the same file
# copied by hand into the same plugins directory worked. Bare-jar plugins are the
# legacy form; every other plugin in that directory is `Name/lib/*.jar`, and so is
# every marketplace theme (checked against Catppuccin Theme 3.6.1). So:
#
#   dracula-tufte-rider-<version>.zip
#     Dracula-Tufte/
#     Dracula-Tufte/lib/
#     Dracula-Tufte/lib/dracula-tufte-rider-<version>.jar
#         META-INF/
#         META-INF/MANIFEST.MF
#         META-INF/LICENSE
#         META-INF/plugin.xml
#         dracula-tufte.theme.json
#         dracula-tufte.xml
#
# Directory entries are written in their own right, ahead of what is inside them.
# Naming only the files gives a zip with no directory entries, which is legal, and
# java.util.zip reads it back without complaint, but not the shape of anything
# known to load, and the one jar that had demonstrably loaded here carried them.
#
# MANIFEST.MF holds no build stamps on purpose. A real Gradle-built manifest
# records the JVM, the OS and the platform build, all of which move between
# machines and would break reproducibility below for nothing: the IDE reads the
# plugin descriptor, not the manifest.
#
# The artefact is tracked, so it has to be byte-reproducible from the same inputs,
# or every run shows up as a diff and no staleness gate can say anything. Three
# things make it so, and all three are load-bearing:
#
#   - `touch -t 198001010000` on every staged entry. A zip records each file's
#     mtime in its header, so an unfrozen build of identical content is a
#     different file. 1980-01-01 is the earliest a zip can store. It has to be
#     applied twice: once before the inner jar is built, and again to the jar
#     itself, which is created new and therefore carries a live mtime.
#   - `-X` drops the uid/gid and extended attributes, which differ per machine.
#   - Entries are named in a fixed order rather than swept up with `-r`. Recursion
#     walks in readdir order, which is not a promise; naming them also stops a new
#     META-INF/*.in template riding along into a shipped jar, which the first
#     build did.
#
# Staged rather than zipped in place because the scheme has to enter the jar as
# dracula-tufte.xml: a theme's `editorScheme` resolves through SchemeManager,
# which registers only *.xml out of a plugin, so a bundled .icls loads as nothing
# and Rider logs "refers to unknown color scheme" while still showing the UI
# theme. It stays .icls on disk, which is what Import Scheme… expects.
def package [out: path, version: string] {
  let dir = ($ROOT | path join "themes" "rider")
  let dist = ($dir | path join "dist")
  let stage = ($dist | path join "stage")
  let jar_name = $"dracula-tufte-rider-($version).jar"

  # Build the inner jar from its own staging tree. Each appearance has a theme.json
  # and an icls file, and plugin.xml registers each themeProvider.
  let jstage = ($stage | path join "jar")
  rm --recursive --force $stage
  mkdir ($jstage | path join "META-INF")
  cp ($ROOT | path join "LICENSE") ($jstage | path join "META-INF" "LICENSE")
  cp ($dir | path join "META-INF" "plugin.xml") ($jstage | path join "META-INF" "plugin.xml")
  cp ($dir | path join "dracula-tufte.theme.json") ($jstage | path join "dracula-tufte.theme.json")
  cp ($dir | path join "dracula-tufte.icls") ($jstage | path join "dracula-tufte.xml")
  cp ($dir | path join "dracula-tufte-light.theme.json") ($jstage | path join "dracula-tufte-light.theme.json")
  cp ($dir | path join "dracula-tufte-light.icls") ($jstage | path join "dracula-tufte-light.xml")
  cp ($dir | path join "dracula-tufte-xmas.theme.json") ($jstage | path join "dracula-tufte-xmas.theme.json")
  cp ($dir | path join "dracula-tufte-xmas.icls") ($jstage | path join "dracula-tufte-xmas.xml")
  cp ($dir | path join "dracula-tufte-thanksgiving.theme.json") ($jstage | path join "dracula-tufte-thanksgiving.theme.json")
  cp ($dir | path join "dracula-tufte-thanksgiving.icls") ($jstage | path join "dracula-tufte-thanksgiving.xml")
  cp ($dir | path join "dracula-tufte-chartreuse.theme.json") ($jstage | path join "dracula-tufte-chartreuse.theme.json")
  cp ($dir | path join "dracula-tufte-chartreuse.icls") ($jstage | path join "dracula-tufte-chartreuse.xml")
  cp ($dir | path join "dracula-tufte-st-patrick.theme.json") ($jstage | path join "dracula-tufte-st-patrick.theme.json")
  cp ($dir | path join "dracula-tufte-st-patrick.icls") ($jstage | path join "dracula-tufte-st-patrick.xml")
  cp ($dir | path join "dracula-tufte-independence-day.theme.json") ($jstage | path join "dracula-tufte-independence-day.theme.json")
  cp ($dir | path join "dracula-tufte-poland.theme.json") ($jstage | path join "dracula-tufte-poland.theme.json")
  cp ($dir | path join "dracula-tufte-independence-day.icls") ($jstage | path join "dracula-tufte-independence-day.xml")
  cp ($dir | path join "dracula-tufte-poland.icls") ($jstage | path join "dracula-tufte-poland.xml")
  cp ($dir | path join "dracula-tufte-bois-jacques.theme.json") ($jstage | path join "dracula-tufte-bois-jacques.theme.json")
  cp ($dir | path join "dracula-tufte-bois-jacques.icls") ($jstage | path join "dracula-tufte-bois-jacques.xml")
  cp ($dir | path join "dracula-tufte-xmas-light.theme.json") ($jstage | path join "dracula-tufte-xmas-light.theme.json")
  cp ($dir | path join "dracula-tufte-xmas-light.icls") ($jstage | path join "dracula-tufte-xmas-light.xml")
  cp ($dir | path join "dracula-tufte-thanksgiving-light.theme.json") ($jstage | path join "dracula-tufte-thanksgiving-light.theme.json")
  cp ($dir | path join "dracula-tufte-thanksgiving-light.icls") ($jstage | path join "dracula-tufte-thanksgiving-light.xml")
  cp ($dir | path join "dracula-tufte-chartreuse-light.theme.json") ($jstage | path join "dracula-tufte-chartreuse-light.theme.json")
  cp ($dir | path join "dracula-tufte-chartreuse-light.icls") ($jstage | path join "dracula-tufte-chartreuse-light.xml")
  cp ($dir | path join "dracula-tufte-st-patrick-light.theme.json") ($jstage | path join "dracula-tufte-st-patrick-light.theme.json")
  cp ($dir | path join "dracula-tufte-st-patrick-light.icls") ($jstage | path join "dracula-tufte-st-patrick-light.xml")
  cp ($dir | path join "dracula-tufte-independence-day-light.theme.json") ($jstage | path join "dracula-tufte-independence-day-light.theme.json")
  cp ($dir | path join "dracula-tufte-poland-light.theme.json") ($jstage | path join "dracula-tufte-poland-light.theme.json")
  cp ($dir | path join "dracula-tufte-independence-day-light.icls") ($jstage | path join "dracula-tufte-independence-day-light.xml")
  cp ($dir | path join "dracula-tufte-poland-light.icls") ($jstage | path join "dracula-tufte-poland-light.xml")
  cp ($dir | path join "dracula-tufte-bois-jacques-light.theme.json") ($jstage | path join "dracula-tufte-bois-jacques-light.theme.json")
  cp ($dir | path join "dracula-tufte-bois-jacques-light.icls") ($jstage | path join "dracula-tufte-bois-jacques-light.xml")
  cp ($dir | path join "dracula-tufte-spring-thaw.theme.json") ($jstage | path join "dracula-tufte-spring-thaw.theme.json")
  cp ($dir | path join "dracula-tufte-april-rain.theme.json") ($jstage | path join "dracula-tufte-april-rain.theme.json")
  cp ($dir | path join "dracula-tufte-dogwood.theme.json") ($jstage | path join "dracula-tufte-dogwood.theme.json")
  cp ($dir | path join "dracula-tufte-halloween.theme.json") ($jstage | path join "dracula-tufte-halloween.theme.json")
  cp ($dir | path join "dracula-tufte-spring-thaw.icls") ($jstage | path join "dracula-tufte-spring-thaw.xml")
  cp ($dir | path join "dracula-tufte-april-rain.icls") ($jstage | path join "dracula-tufte-april-rain.xml")
  cp ($dir | path join "dracula-tufte-dogwood.icls") ($jstage | path join "dracula-tufte-dogwood.xml")
  cp ($dir | path join "dracula-tufte-halloween.icls") ($jstage | path join "dracula-tufte-halloween.xml")
  cp ($dir | path join "dracula-tufte-aurora.theme.json") ($jstage | path join "dracula-tufte-aurora.theme.json")
  cp ($dir | path join "dracula-tufte-aurora.icls") ($jstage | path join "dracula-tufte-aurora.xml")
  cp ($dir | path join "dracula-tufte-oktoberfest.theme.json") ($jstage | path join "dracula-tufte-oktoberfest.theme.json")
  cp ($dir | path join "dracula-tufte-oktoberfest.icls") ($jstage | path join "dracula-tufte-oktoberfest.xml")
  cp ($dir | path join "dracula-tufte-birthday.theme.json") ($jstage | path join "dracula-tufte-birthday.theme.json")
  cp ($dir | path join "dracula-tufte-birthday.icls") ($jstage | path join "dracula-tufte-birthday.xml")
  cp ($dir | path join "dracula-tufte-spring-thaw-light.theme.json") ($jstage | path join "dracula-tufte-spring-thaw-light.theme.json")
  cp ($dir | path join "dracula-tufte-april-rain-light.theme.json") ($jstage | path join "dracula-tufte-april-rain-light.theme.json")
  cp ($dir | path join "dracula-tufte-dogwood-light.theme.json") ($jstage | path join "dracula-tufte-dogwood-light.theme.json")
  cp ($dir | path join "dracula-tufte-halloween-light.theme.json") ($jstage | path join "dracula-tufte-halloween-light.theme.json")
  cp ($dir | path join "dracula-tufte-spring-thaw-light.icls") ($jstage | path join "dracula-tufte-spring-thaw-light.xml")
  cp ($dir | path join "dracula-tufte-april-rain-light.icls") ($jstage | path join "dracula-tufte-april-rain-light.xml")
  cp ($dir | path join "dracula-tufte-dogwood-light.icls") ($jstage | path join "dracula-tufte-dogwood-light.xml")
  cp ($dir | path join "dracula-tufte-halloween-light.icls") ($jstage | path join "dracula-tufte-halloween-light.xml")
  cp ($dir | path join "dracula-tufte-aurora-light.theme.json") ($jstage | path join "dracula-tufte-aurora-light.theme.json")
  cp ($dir | path join "dracula-tufte-aurora-light.icls") ($jstage | path join "dracula-tufte-aurora-light.xml")
  cp ($dir | path join "dracula-tufte-oktoberfest-light.theme.json") ($jstage | path join "dracula-tufte-oktoberfest-light.theme.json")
  cp ($dir | path join "dracula-tufte-oktoberfest-light.icls") ($jstage | path join "dracula-tufte-oktoberfest-light.xml")
  cp ($dir | path join "dracula-tufte-birthday-light.theme.json") ($jstage | path join "dracula-tufte-birthday-light.theme.json")
  cp ($dir | path join "dracula-tufte-birthday-light.icls") ($jstage | path join "dracula-tufte-birthday-light.xml")
  [ "Manifest-Version: 1.0"
    "Implementation-Title: Dracula-Tufte (muted)"
    $"Implementation-Version: ($version)"
    ""
  ] | str join "\n" | save --force --raw ($jstage | path join "META-INF" "MANIFEST.MF")

  # Files before directories: writing a file bumps its parent's mtime.
  for f in [
    "META-INF/MANIFEST.MF" "META-INF/LICENSE" "META-INF/plugin.xml" "dracula-tufte.theme.json" "dracula-tufte.xml"
    "dracula-tufte-light.theme.json" "dracula-tufte-light.xml"
    "dracula-tufte-xmas.theme.json" "dracula-tufte-xmas.xml"
    "dracula-tufte-thanksgiving.theme.json" "dracula-tufte-thanksgiving.xml"
    "dracula-tufte-chartreuse.theme.json" "dracula-tufte-chartreuse.xml"
    "dracula-tufte-st-patrick.theme.json" "dracula-tufte-st-patrick.xml"
    "dracula-tufte-independence-day.theme.json" "dracula-tufte-independence-day.xml"
    "dracula-tufte-poland.theme.json" "dracula-tufte-poland.xml"
    "dracula-tufte-bois-jacques.theme.json" "dracula-tufte-bois-jacques.xml"
    "dracula-tufte-xmas-light.theme.json" "dracula-tufte-xmas-light.xml"
    "dracula-tufte-thanksgiving-light.theme.json" "dracula-tufte-thanksgiving-light.xml"
    "dracula-tufte-chartreuse-light.theme.json" "dracula-tufte-chartreuse-light.xml"
    "dracula-tufte-st-patrick-light.theme.json" "dracula-tufte-st-patrick-light.xml"
    "dracula-tufte-independence-day-light.theme.json" "dracula-tufte-independence-day-light.xml" "META-INF"
    "dracula-tufte-poland-light.theme.json" "dracula-tufte-poland-light.xml"
    "dracula-tufte-bois-jacques-light.theme.json" "dracula-tufte-bois-jacques-light.xml" "META-INF"
    "dracula-tufte-spring-thaw.theme.json" "dracula-tufte-spring-thaw.xml"
    "dracula-tufte-april-rain.theme.json" "dracula-tufte-april-rain.xml"
    "dracula-tufte-dogwood.theme.json" "dracula-tufte-dogwood.xml"
    "dracula-tufte-halloween.theme.json" "dracula-tufte-halloween.xml"
    "dracula-tufte-aurora.theme.json" "dracula-tufte-aurora.xml"
    "dracula-tufte-oktoberfest.theme.json" "dracula-tufte-oktoberfest.xml"
    "dracula-tufte-birthday.theme.json" "dracula-tufte-birthday.xml"
    "dracula-tufte-spring-thaw-light.theme.json" "dracula-tufte-spring-thaw-light.xml"
    "dracula-tufte-april-rain-light.theme.json" "dracula-tufte-april-rain-light.xml"
    "dracula-tufte-dogwood-light.theme.json" "dracula-tufte-dogwood-light.xml"
    "dracula-tufte-halloween-light.theme.json" "dracula-tufte-halloween-light.xml"
    "dracula-tufte-aurora-light.theme.json" "dracula-tufte-aurora-light.xml"
    "dracula-tufte-oktoberfest-light.theme.json" "dracula-tufte-oktoberfest-light.xml"
    "dracula-tufte-birthday-light.theme.json" "dracula-tufte-birthday-light.xml"
  ] {
    ^touch -t 198001010000 ($jstage | path join $f)
  }

  let jar = ($stage | path join "lib" $jar_name)
  mkdir ($stage | path join "lib")
  cd $jstage
  let jz = (^zip -q -X $jar "META-INF/" META-INF/MANIFEST.MF META-INF/LICENSE META-INF/plugin.xml
    dracula-tufte.theme.json dracula-tufte.xml dracula-tufte-light.theme.json dracula-tufte-light.xml
    dracula-tufte-xmas.theme.json dracula-tufte-xmas.xml
    dracula-tufte-thanksgiving.theme.json dracula-tufte-thanksgiving.xml
    dracula-tufte-chartreuse.theme.json dracula-tufte-chartreuse.xml
    dracula-tufte-st-patrick.theme.json dracula-tufte-st-patrick.xml
    dracula-tufte-independence-day.theme.json dracula-tufte-independence-day.xml
    dracula-tufte-poland.theme.json dracula-tufte-poland.xml
    dracula-tufte-bois-jacques.theme.json dracula-tufte-bois-jacques.xml
    dracula-tufte-xmas-light.theme.json dracula-tufte-xmas-light.xml
    dracula-tufte-thanksgiving-light.theme.json dracula-tufte-thanksgiving-light.xml
    dracula-tufte-chartreuse-light.theme.json dracula-tufte-chartreuse-light.xml
    dracula-tufte-st-patrick-light.theme.json dracula-tufte-st-patrick-light.xml
    dracula-tufte-independence-day-light.theme.json dracula-tufte-independence-day-light.xml
    dracula-tufte-poland-light.theme.json dracula-tufte-poland-light.xml
    dracula-tufte-bois-jacques-light.theme.json dracula-tufte-bois-jacques-light.xml
    dracula-tufte-spring-thaw.theme.json dracula-tufte-spring-thaw.xml
    dracula-tufte-april-rain.theme.json dracula-tufte-april-rain.xml
    dracula-tufte-dogwood.theme.json dracula-tufte-dogwood.xml
    dracula-tufte-halloween.theme.json dracula-tufte-halloween.xml
    dracula-tufte-aurora.theme.json dracula-tufte-aurora.xml
    dracula-tufte-oktoberfest.theme.json dracula-tufte-oktoberfest.xml
    dracula-tufte-birthday.theme.json dracula-tufte-birthday.xml
    dracula-tufte-spring-thaw-light.theme.json dracula-tufte-spring-thaw-light.xml
    dracula-tufte-april-rain-light.theme.json dracula-tufte-april-rain-light.xml
    dracula-tufte-dogwood-light.theme.json dracula-tufte-dogwood-light.xml
    dracula-tufte-halloween-light.theme.json dracula-tufte-halloween-light.xml
    dracula-tufte-aurora-light.theme.json dracula-tufte-aurora-light.xml
    dracula-tufte-oktoberfest-light.theme.json dracula-tufte-oktoberfest-light.xml
    dracula-tufte-birthday-light.theme.json dracula-tufte-birthday-light.xml | complete)
  cd $ROOT
  if $jz.exit_code != 0 {
    rm --recursive --force $stage
    error make {msg: $"zip failed building ($jar_name): ($jz.stderr)"}
  }

  # The outer zip wants Dracula-Tufte/lib/<jar>, so the plugin directory has to be
  # a real path on disk for `zip` to name. `lib` is renamed under it rather than
  # built there in the first place so the jar staging tree can be thrown away.
  let plugin_dir = ($stage | path join "Dracula-Tufte")
  rm --recursive --force $jstage
  mkdir $plugin_dir
  mv ($stage | path join "lib") $plugin_dir
  ^touch -t 198001010000 ($plugin_dir | path join "lib" $jar_name)
  ^touch -t 198001010000 ($plugin_dir | path join "lib")
  ^touch -t 198001010000 $plugin_dir
  rm --force $out

  cd $stage
  let z = (^zip -q -X $out "Dracula-Tufte/" "Dracula-Tufte/lib/" $"Dracula-Tufte/lib/($jar_name)" | complete)
  cd $ROOT
  rm --recursive --force $stage
  if $z.exit_code != 0 {
    error make {msg: $"zip failed: ($z.stderr)"}
  }
}

# VS Code's unpacked-folder install path (Extensions view → … → Install from
# Location…) already works with nothing but the source tree, unlike Rider,
# which cannot load a theme without a plugin at all. A .vsix is still worth
# building: it is the form every other install path expects (the `code
# --install-extension` CLI, drag-and-drop onto the Extensions view, the
# marketplace's own upload format), and it is the one this repo's README no
# longer has to explain away with "there is no .vsix, use Install from
# Location instead."
#
# `@vscode/vsce` is the tool that normally builds this file, and it was tried
# first. Two things ruled it out. Its default file-list step shells out to
# `npm`/`yarn` for dependency detection, and that call failed silently on this
# tree, packaging a .vsix with only the two container manifests and none of
# the actual extension, no error, exit code 0. `--no-dependencies --no-yarn`
# routes around it, but reaching for npm at all, even just to be told there
# are no dependencies, is a second toolchain this repo does not otherwise
# need: `nu`, `python3` and `zip` cover every other artefact here, Rider's jar
# included, and AGENTS.md's "no build step" already governs the payload this
# repo ships, not only the two inlined files. A .vsix is, underneath, exactly
# what the Rider zip already is: a specific directory shape zipped with `-X`.
# Hand-building it needs the same tool this repo already runs, and nothing
# else.
#
#   dracula-tufte-vscode-<version>.vsix
#     [Content_Types].xml
#     extension.vsixmanifest
#     extension/
#       package.json
#       LICENSE.txt
#       readme.md
#       themes/
#         dracula-tufte-color-theme.json
#
# That shape, and the manifest and content-types text below, are not a guess
# at the format: they are what `@vscode/vsce package --no-dependencies
# --no-yarn` actually produced from this same package.json and README once
# dependency detection was routed around, trimmed of the empty placeholder
# `<Property>` rows vsce emits for fields this extension does not use, then
# verified installable with `code --install-extension` and selectable via
# Ctrl/Cmd+K Ctrl/Cmd+T. `extension/readme.md` is lowercase because that is
# the name vsce gave it and the manifest's own `Path` has to agree.
#
# `[Content_Types].xml` carries no `{{version}}` and nothing else that ever
# changes, so it is written here rather than as a same-named `.in` template on
# disk: git and most shells treat the literal `[` and `]` in a bare filename
# as glob metacharacters, and a file with nothing to substitute gains nothing
# from the template mechanism the other themes need. `render-itermcolors`
# above is the same call: build it from code when there is no `{{}}` to fill.
#
# Byte-reproducible for the same reason the Rider jar is, and by the same
# three measures: every staged entry gets `touch -t 198001010000` (files
# before the directories that hold them, since writing a file bumps its
# parent's mtime), `-X` drops uid/gid and extended attributes, and the zip is
# built from a fixed entry list rather than `-r`, so `--check` can compare
# bytes instead of trusting that a rebuild came out the same.
def package-vscode [out: path, version: string] {
  let dir = ($ROOT | path join "themes" "vscode")
  let dist = ($dir | path join "dist")
  let stage = ($dist | path join "stage")
  let extension = ($stage | path join "extension")

  rm --recursive --force $stage
  mkdir ($extension | path join "themes")
  cp ($dir | path join "package.json") ($extension | path join "package.json")
  cp ($dir | path join "LICENSE.txt") ($extension | path join "LICENSE.txt")
  cp ($dir | path join "README.md") ($extension | path join "readme.md")
  cp ($dir | path join "themes" "dracula-tufte-color-theme.json") ($extension | path join "themes" "dracula-tufte-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-light-color-theme.json") ($extension | path join "themes" "dracula-tufte-light-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-christmas-color-theme.json") ($extension | path join "themes" "dracula-tufte-christmas-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-thanksgiving-color-theme.json") ($extension | path join "themes" "dracula-tufte-thanksgiving-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-chartreuse-color-theme.json") ($extension | path join "themes" "dracula-tufte-chartreuse-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-st-patrick-color-theme.json") ($extension | path join "themes" "dracula-tufte-st-patrick-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-independence-day-color-theme.json") ($extension | path join "themes" "dracula-tufte-independence-day-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-poland-color-theme.json") ($extension | path join "themes" "dracula-tufte-poland-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-bois-jacques-color-theme.json") ($extension | path join "themes" "dracula-tufte-bois-jacques-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-spring-thaw-color-theme.json") ($extension | path join "themes" "dracula-tufte-spring-thaw-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-april-rain-color-theme.json") ($extension | path join "themes" "dracula-tufte-april-rain-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-dogwood-color-theme.json") ($extension | path join "themes" "dracula-tufte-dogwood-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-halloween-color-theme.json") ($extension | path join "themes" "dracula-tufte-halloween-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-aurora-color-theme.json") ($extension | path join "themes" "dracula-tufte-aurora-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-oktoberfest-color-theme.json") ($extension | path join "themes" "dracula-tufte-oktoberfest-color-theme.json")
  cp ($dir | path join "themes" "dracula-tufte-birthday-color-theme.json") ($extension | path join "themes" "dracula-tufte-birthday-color-theme.json")
  cp ($dir | path join "extension.vsixmanifest") ($stage | path join "extension.vsixmanifest")
  content-types | save --force --raw ($stage | path join "[Content_Types].xml")

  for f in [
    "extension/themes/dracula-tufte-color-theme.json" "extension/themes/dracula-tufte-light-color-theme.json"
    "extension/themes/dracula-tufte-christmas-color-theme.json" "extension/themes/dracula-tufte-thanksgiving-color-theme.json" "extension/themes/dracula-tufte-chartreuse-color-theme.json" "extension/themes/dracula-tufte-st-patrick-color-theme.json" "extension/themes/dracula-tufte-poland-color-theme.json" "extension/themes/dracula-tufte-bois-jacques-color-theme.json" "extension/themes/dracula-tufte-independence-day-color-theme.json" "extension/themes"
    "extension/themes/dracula-tufte-spring-thaw-color-theme.json"
    "extension/themes/dracula-tufte-april-rain-color-theme.json"
    "extension/themes/dracula-tufte-dogwood-color-theme.json"
    "extension/themes/dracula-tufte-halloween-color-theme.json"
    "extension/themes/dracula-tufte-aurora-color-theme.json"
    "extension/themes/dracula-tufte-oktoberfest-color-theme.json"
    "extension/themes/dracula-tufte-birthday-color-theme.json"
    "extension/package.json" "extension/LICENSE.txt" "extension/readme.md" "extension"
    "extension.vsixmanifest" "[Content_Types].xml"
  ] {
    ^touch -t 198001010000 ($stage | path join $f)
  }

  rm --force $out
  cd $stage
  let z = (^zip -q -X $out "[Content_Types].xml" "extension.vsixmanifest"
    "extension/" "extension/package.json" "extension/LICENSE.txt" "extension/readme.md"
    "extension/themes/" "extension/themes/dracula-tufte-color-theme.json" "extension/themes/dracula-tufte-light-color-theme.json"
    "extension/themes/dracula-tufte-christmas-color-theme.json" "extension/themes/dracula-tufte-thanksgiving-color-theme.json" "extension/themes/dracula-tufte-chartreuse-color-theme.json" "extension/themes/dracula-tufte-st-patrick-color-theme.json" "extension/themes/dracula-tufte-independence-day-color-theme.json" "extension/themes/dracula-tufte-poland-color-theme.json" "extension/themes/dracula-tufte-bois-jacques-color-theme.json"
    "extension/themes/dracula-tufte-spring-thaw-color-theme.json"
    "extension/themes/dracula-tufte-april-rain-color-theme.json"
    "extension/themes/dracula-tufte-dogwood-color-theme.json"
    "extension/themes/dracula-tufte-halloween-color-theme.json"
    "extension/themes/dracula-tufte-aurora-color-theme.json"
    "extension/themes/dracula-tufte-oktoberfest-color-theme.json"
    "extension/themes/dracula-tufte-birthday-color-theme.json" | complete)
  cd $ROOT
  rm --recursive --force $stage
  if $z.exit_code != 0 {
    error make {msg: $"zip failed: ($z.stderr)"}
  }
}

def content-types []: nothing -> string {
  let types = ('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    + '<Default Extension=".json" ContentType="application/json"/>'
    + '<Default Extension=".md" ContentType="text/markdown"/>'
    + '<Default Extension=".txt" ContentType="text/plain"/>'
    + '<Default Extension=".vsixmanifest" ContentType="text/xml"/></Types>')
  ['<?xml version="1.0" encoding="utf-8"?>' $types ''] | str join "\n"
}
