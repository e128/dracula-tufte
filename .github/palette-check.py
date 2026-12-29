#!/usr/bin/env python3
"""Fail if any hex projection of the palette drifts from the oklch source.

tufte-dracula.css :root is the single source of truth. Two projections carry the
same colors as hex, as a static projection keyed by themeVariables name;
Mermaid 13 validates theme values and drops a malformed colour with a warning:

  mermaid-palette.json  - the declared hex palette, keyed by themeVariables name
  mermaid.js            - the same values inline (consumers inline it, no build)

contract-check.yml already pins mermaid.js to mermaid-palette.json. This closes
the remaining edge: mermaid-palette.json back to the CSS it claims to project.
It is what makes the "from" fields load-bearing rather than decorative.

Paths resolve from this script's location, so cwd does not matter (scripts/maintain.nu
calls it by absolute path). Exit 1 on any drift.

ponytail: stdlib-only Oklab -> sRGB, no colour-science dependency for 17 values.
"""
import json
import math
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def oklch_to_linear_raw(L, C, h):
    """oklch() -> linear sRGB, unclamped, so a channel outside 0..1 stays visible."""
    a = C * math.cos(math.radians(h))
    b = C * math.sin(math.radians(h))
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    )


def oklch_to_linear(L, C, h):
    """oklch() -> clamped linear sRGB. Clamping here is the gamut clip a browser does."""
    return tuple(min(1.0, max(0.0, v)) for v in oklch_to_linear_raw(L, C, h))


def max_chroma(L, h, eps=1e-4):
    """The largest chroma at this lightness and hue that still lands inside sRGB.

    Bisection, because there is no closed form: the sRGB boundary in Oklab is the
    surface where one of the three channels hits 0 or 1, and which channel that is
    depends on the hue. 40 halvings of 0..0.5 resolve it far finer than the three
    decimals a token is written to.
    """
    lo, hi = 0.0, 0.5
    for _ in range(40):
        mid = (lo + hi) / 2
        if all(-eps <= v <= 1 + eps for v in oklch_to_linear_raw(L, mid, h)):
            lo = mid
        else:
            hi = mid
    return lo


def oklch_to_linear_raw_p3(L, C, h):
    """oklch() -> linear Display P3, unclamped. Same Oklab step as sRGB, different matrix.

    The matrix is an OKLab-to-XYZ matrix composed with an XYZ-to-linear-Display-P3
    matrix (both from color.js, the reference implementation CSS Color 4 cites).
    Composing the same OKLab-to-XYZ matrix with an XYZ-to-linear-sRGB matrix instead
    reproduces the sRGB matrix above to 9 significant figures, which is what confirms
    this composition method rather than trusting it.
    """
    a = C * math.cos(math.radians(h))
    b = C * math.sin(math.radians(h))
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (
        3.1277689714 * l - 2.2571357626 * m + 0.1293667912 * s,
        -1.0910090184 * l + 2.4133317103 * m - 0.3223226919 * s,
        -0.0260108019 * l - 0.5080413317 * m + 1.5340521336 * s,
    )


def max_chroma_p3(L, h, eps=1e-4):
    """The largest chroma at this lightness and hue that still lands inside Display P3.

    Same bisection as max_chroma, against the wider P3 boundary. Only P3_WIDENED
    tokens in P3_MODES are ever checked against this instead of max_chroma.
    """
    lo, hi = 0.0, 0.5
    for _ in range(40):
        mid = (lo + hi) / 2
        if all(-eps <= v <= 1 + eps for v in oklch_to_linear_raw_p3(L, mid, h)):
            lo = mid
        else:
            hi = mid
    return lo


def oklch_to_hex(L, C, h):
    """oklch() -> #rrggbb, gamut-mapped, matching how a browser renders it.

    Chroma is reduced to the sRGB ceiling before conversion, rather than clipped
    per-channel afterward, because that is what a browser's own CSS Color 4 gamut
    mapping does: hold L and h, pull C in to the boundary. A P3-reaching token (see
    P3_WIDENED) has no exact sRGB hex, but every hex-only consumer (Mermaid, the
    editor themes `--dump` feeds) is sRGB regardless, so this is the nearest
    same-hue-and-lightness color they can actually show, not a hue-shifted guess.
    Every token that already fits in sRGB is untouched: this only ever pulls
    chroma in, never out.
    """

    def encode(x):
        return 12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055

    C = min(C, max_chroma(L, h))
    return "#%02x%02x%02x" % tuple(round(encode(v) * 255) for v in oklch_to_linear(L, C, h))


def contrast(one, two):
    """WCAG 2.x contrast ratio between two oklch triples, on the clipped values."""

    def relative_luminance(lch):
        r, g, b = oklch_to_linear(*lch)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b

    a, b = relative_luminance(one), relative_luminance(two)
    return (max(a, b) + 0.05) / (min(a, b) + 0.05)


stylesheet = (ROOT / "tufte-dracula.css").read_text()

# Only the :root block defines the palette. Scanning the whole stylesheet would let a
# --x: oklch(...) declared inside a component rule join the palette set and quietly
# widen the membership checks below, so a stale hex could start passing. Non-greedy up
# to a closing brace on its own line, and the first match is the real :root, and the
# @media one is a single inline line that never reaches this shape.
root = re.search(r":root \{(.*?)\n\s*\}", stylesheet, re.S)
if not root:
    sys.exit("Could not find the :root block in tufte-dracula.css.")
css = root.group(1)

triples = {
    name: (float(L), float(C), float(h))
    for name, L, C, h in re.findall(
        r"--([\w-]+):\s*oklch\(([\d.]+) ([\d.]+) ([\d.]+)\)", css
    )
}
palette = {name: oklch_to_hex(*lch) for name, lch in triples.items()}
if len(palette) < 17:
    sys.exit(f"Only parsed {len(palette)} oklch tokens from :root, expected 17.")

# The light palette is the base :root overlaid with the light block's overrides, which
# is how the cascade resolves it. mermaid.js carries the hex sets as a static projection
# and picks one at init from the --mermaid-scheme token.
# Computed ahead of --dump (below) so the editor/terminal themes can render a real light
# variant instead of only ever seeing the dark one.
light_block = re.search(
    r"@media \(prefers-color-scheme: light\) \{\s*:root \{(.*?)\n\s*\}", stylesheet, re.S
)
if not light_block:
    sys.exit("Could not find the light :root block in tufte-dracula.css.")
light_triples = dict(triples)
light_triples.update({
    name: (float(L), float(C), float(h))
    for name, L, C, h in re.findall(
        r"--([\w-]+):\s*oklch\(([\d.]+) ([\d.]+) ([\d.]+)\)", light_block.group(1)
    )
})
light_palette = {name: oklch_to_hex(*lch) for name, lch in light_triples.items()}

SEASON_TOKENS = {
    "surface", "surface-alt", "on-surface", "code-bg", "label", "muted",
    "rule-light", "link", "orange", "red", "purple", "pink", "green",
    "data-1", "data-2", "data-3", "data-4",
}

# A date-range palette is one row here. Everything the checks and `--dump` see
# derives from the row, so a new season is an entry plus a pair of CSS blocks,
# not an edit to every list in this file. The two conditions are design, not
# data: the season applies on screen only, and only when the reader states no
# contrast preference (NOTES.md, "Seasonal palettes"). The mode names are a
# convention: `<season>` overlays the dark palette, and `light-<season>`
# overlays the light one, which is the cascade order in the stylesheet.
DARK_SEASON_CONDITION = "@media screen and (prefers-contrast: no-preference)"
LIGHT_SEASON_CONDITION = (
    "@media screen and (prefers-color-scheme: light) and (prefers-contrast: no-preference)"
)
SEASONS = {
    "christmas": {
        "tokens": SEASON_TOKENS,   # tokens each seasonal block must restate
        "dark_floor": 4.2,         # text floor over the dark family's grounds
        "light_floor": 4.5,        # text floor over the light family's grounds
        "p3": True,                # the ramp holds a P3-reaching chroma
        "light_accents": True,     # the light variant joins the accent band
    },
    "thanksgiving": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "chartreuse": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "st-patrick": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "independence-day": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "poland": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "bois-jacques": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "halloween": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "aurora": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "oktoberfest": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "birthday": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "spring-thaw": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "april-rain": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
    "dogwood": {
        "tokens": SEASON_TOKENS,
        "dark_floor": 4.2,
        "light_floor": 4.5,
        "p3": True,
        "light_accents": True,
    },
}
season_blocks = {}
season_overrides = {}
for season, config in SEASONS.items():
    for mode, condition in (
        (season, DARK_SEASON_CONDITION),
        (f"light-{season}", LIGHT_SEASON_CONDITION),
    ):
        block = re.search(
            re.escape(condition) + r' \{\s*:root\[data-season="' + season + r'"\] \{(.*?)\n\s*\}',
            stylesheet, re.S,
        )
        if not block:
            sys.exit(f'DRIFT: no `{condition}` block with :root[data-season="{season}"]')
        season_blocks[mode] = block.group(1)
        overrides = {
            name: (float(L), float(C), float(h))
            for name, L, C, h in re.findall(
                r"--([\w-]+):\s*oklch\(([\d.]+) ([\d.]+) ([\d.]+)\)", block.group(1)
            )
        }
        missing = config["tokens"] - overrides.keys()
        if missing:
            sys.exit(f"DRIFT: {mode} is missing parseable seasonal declarations: "
                     + ", ".join(f"--{name}" for name in sorted(missing)))
        season_overrides[mode] = overrides

# Both seasonal rules match in light mode. The light rule wins over the dark
# seasonal rule, while the light :root still supplies its relative colors.
season_triples = {}
for season in SEASONS:
    season_triples[season] = {**triples, **season_overrides[season]}
    season_triples[f"light-{season}"] = {
        **light_triples, **season_overrides[season], **season_overrides[f"light-{season}"]
    }
triples_by_mode = {"dark": triples, "light": light_triples, **season_triples}
palettes_by_mode = {
    mode: {name: oklch_to_hex(*lch) for name, lch in lchs.items()}
    for mode, lchs in triples_by_mode.items()
}

# --dump is the generator side of the same parse: scripts/create-themes.nu needs the palette
# as data, and re-deriving oklch -> sRGB in Nushell would mean a second implementation
# of the matrix above, free to drift from the one CI checks. This comment used to say
# Nushell had no trig builtins. It does, since `math sin` and `math cos` both work, checked
# on 0.114.1, so the reason is one implementation, not a missing primitive.
# `bright` is the L + 0.07 rule the Ghostty ANSI slots already document; it lives
# here because it needs oklch, not because it is palette policy. The ceiling is
# 0.99, not 1.0: --on-surface sits at L 0.977, so an unclamped bump lands on
# #fffff9, a white with nothing above it. 0.99 keeps ANSI 15 at #fcfcf6. Dark and light
# get their own ceiling-checked bump off their own lightness, not one borrowed from the
# other: a light-mode token already sitting above 0.92 needs the same clamp dark tokens do.
if "--dump" in sys.argv:
    json.dump(
        {
            mode: {
                name: {"hex": hexval, "bright": oklch_to_hex(min(0.99, lchs[name][0] + 0.07), *lchs[name][1:])}
                for name, hexval in palettes_by_mode[mode].items()
            }
            for mode, lchs in triples_by_mode.items()
        },
        sys.stdout,
    )
    sys.exit(0)

pal = json.loads((ROOT / "mermaid-palette.json").read_text())
fail = 0

# 1. Each init hex projects its named variable through its own resolved palette.
#    Each variant must cover the same themeVariables keys as the default.
# `<Name>` is the season name with each hyphen-separated word capitalized:
# `christmas` -> `Christmas`, `new-year` -> `NewYear`.
def section_name(season):
    return "".join(word.capitalize() for word in season.split("-"))

section_palettes = {"init": palette, "initLight": light_palette}
for season in SEASONS:
    name = section_name(season)
    section_palettes[f"init{name}"] = palettes_by_mode[season]
    section_palettes[f"init{name}Light"] = palettes_by_mode[f"light-{season}"]
for section, source in section_palettes.items():
    if section not in pal:
        print(f"DRIFT: mermaid-palette.json has no {section} section")
        fail = 1
        continue
    keys = [k for k in pal[section] if k != "_comment"]
    if len(keys) < 20:
        sys.exit(f"{section} has only {len(keys)} keys, refusing to pass vacuously.")
    for key in keys:
        entry = pal[section][key]
        want = source.get(entry["from"].lstrip("-"))
        if want is None:
            print(f"DRIFT: {section}.{key} names {entry['from']}, which is not in :root")
            fail = 1
        elif entry["hex"] != want:
            print(f"DRIFT: {section}.{key} is {entry['hex']}, {entry['from']} computes to {want}")
            fail = 1
    if set(keys) != set(k for k in pal["init"] if k != "_comment"):
        print(f"DRIFT: {section} and init cover different themeVariables keys")
        fail = 1

# 2. Each classdef fill is exactly the variable its `from` field names, and that is
#    what makes `from` load-bearing here too. stroke/color are shared across every
#    role rather than named, so those get a membership check.
#
#    Both sets are checked, each against its own palette. `classdef` shipped alone and
#    dark-only for four releases, so a generator that emitted its hex onto a page a
#    reader could see in light mode painted dark-ramp fills at the 1.69 to 2.15:1 the
#    --data-* light values were added to fix everywhere else. `classdefLight` is that
#    projection, and the role sets are pinned equal so a role added to one set cannot
#    stay missing from the other.
#    Each set names the token its `color` field projects, because that field is text
#    painted on the fill and the two sets answer it in opposite directions: the dark
#    ramp is pale so the letter is --surface, the light ramp is mid-tone so the letter
#    is --on-surface. That pair is measured, not asserted, which is what caught the
#    light set at 3.45 to 3.53:1 had it reused --surface.
CLASSDEF = (
    ("classdef", palette, triples, "surface"),
    ("classdefLight", light_palette, light_triples, "on-surface"),
)
for section, source, lch_for, text_token in CLASSDEF:
    if section not in pal:
        print(f"DRIFT: mermaid-palette.json has no {section} section")
        fail = 1
        continue
    for role, entry in pal[section].items():
        if role == "_comment":
            continue
        want = source.get(entry["from"].lstrip("-"))
        if entry["fill"] != want:
            print(f"DRIFT: {section}.{role} fill is {entry['fill']}, {entry['from']} computes to {want}")
            fail = 1
        for found in (entry["stroke"], entry["color"]):
            if found not in source.values():
                print(f"DRIFT: {section}.{role} hex {found} is not a tufte-dracula.css palette color")
                fail = 1
        if entry["color"] != source[text_token]:
            print(
                f"DRIFT: {section}.{role} color is {entry['color']}, but this set paints "
                f"--{text_token} ({source[text_token]}) on its fill"
            )
            fail = 1
        elif want is not None:
            got = contrast(lch_for[text_token], lch_for[entry["from"].lstrip("-")])
            if got + 0.005 < 4.5:
                print(
                    f"CONTRAST: {section}.{role} paints --{text_token} on its "
                    f"{entry['from']} fill at {got:.2f}:1, below 4.5"
                )
                fail = 1
    if {r for r in pal[section] if r != "_comment"} != {
        r for r in pal["classdef"] if r != "_comment"
    }:
        print(f"DRIFT: {section} and classdef cover different node roles")
        fail = 1

# 3. The `/* was #xxxxxx */` provenance comments are read by whoever hand-edits
#    the stylesheet, so they have to stay true too. `.get`, not `[name]`: a token
#    this file cannot parse (alpha slash syntax, say) must report as drift rather
#    than crash with a KeyError that says nothing about which check failed.
for name, stated in re.findall(
    r"--([\w-]+):\s*oklch\([^)]*\);\s*/\* was (#[0-9a-f]{6})", css
):
    if palette.get(name) != stated:
        print(f"DRIFT: --{name} comment says {stated}, its oklch computes to {palette.get(name)}")
        fail = 1

# 4. contract-check.yml maps every palette key onto mermaid.js; this is the
#    reverse: a hex inline in mermaid.js that is no longer a palette color at all
#    (a hand-added themeVariable, a stale value under a renamed key).
known = set().union(*(set(p.values()) for p in palettes_by_mode.values()))
for found in sorted(set(re.findall(r"#[0-9a-f]{6}", (ROOT / "mermaid.js").read_text()))):
    if found not in known:
        print(f"DRIFT: mermaid.js hex {found} is not a tufte-dracula.css palette color")
        fail = 1

# 5. Every mode has to hold its own contrast floor. The seasonal screen palettes
#    use the same floors as the corresponding default and light palettes.
#    A measurement in prose is not a gate: a later edit to
#    one lightness value strands text at a ratio nobody re-derives. This check
#    re-derives all of them on every run.
#
#    A mode block only restates what it changes, so each palette is the default
#    overlaid with that block's overrides, which is also how the cascade resolves
#    it. Text tokens are checked against all THREE backgrounds a reader meets:
#    --code-bg carries the default palette's floor, and --surface-alt is the
#    row-hover fill, which NOTES.md names as one of the grounds a token has to
#    clear and which this check did not look at for two releases. It is the
#    hardest of the three in light mode, where --muted, --orange and --pink all
#    measured 4.44 to 4.47 on it while passing on the other two, so a `strong` or
#    an outbound arrow inside a hovered row was under 4.5 with nothing saying so.
#    Rule tokens are checked against --surface only: --rule-light is a hairline on
#    the page background, and 1.4.11 asks 3:1 of a non-text boundary, not of a
#    border drawn inside a code fill.
#
#    DATA stays on --surface and --code-bg. A diagram is not drawn inside a table
#    row, so the hover fill is not a ground a category fill ever lands on.
#
#    DATA is the diagram-category ramp, and it is a non-text boundary like a rule
#    rather than text: a chart mark or a classDef fill has to be tellable from the
#    card it sits on. It is checked against BOTH grounds because a diagram is drawn
#    on --code-bg while a bare SVG lands on --surface. Through v1.24.0 this ramp had
#    no light or print override and measured 1.69 to 2.15:1 there, which NOTES.md
#    recorded and accepted. v1.25.0 gave it both, so the floor is now gated.
TEXT = ["on-surface", "label", "muted", "link", "orange", "red", "purple", "pink", "green"]
RULES = ["rule-light"]
DATA = ["data-1", "data-2", "data-3", "data-4"]
MODES = {
    # name: (media condition, text floor, non-text boundary floor)
    #
    # 4.2 for the default, not 4.5: --purple sits at 4.23 against --code-bg. That
    # is the documented floor under "Color and the contrast budget", kept because
    # --purple-bright carries the one role that puts purple text on that fill.
    # The floor is pinned here so it cannot slip further without saying so.
    "default": (None, 4.2, 3.0),
    "prefers-contrast: more": ("@media (prefers-contrast: more)", 7.0, 3.0),
    "prefers-color-scheme: light": ("@media (prefers-color-scheme: light)", 4.5, 3.0),
}
for season, config in SEASONS.items():
    MODES[season] = (DARK_SEASON_CONDITION, config["dark_floor"], 3.0)
    MODES[f"light-{season}"] = (LIGHT_SEASON_CONDITION, config["light_floor"], 3.0)
MODES["print"] = ("@media print", 4.5, 3.0)
resolved = {}
for mode, (condition, text_floor, rule_floor) in MODES.items():
    if mode in season_triples:
        triples_for_mode = dict(season_triples[mode])
    else:
        triples_for_mode = dict(triples)
    if mode not in season_triples and condition is not None:
        block = re.search(
            re.escape(condition) + r" \{\s*:root \{(.*?)\n\s*\}", stylesheet, re.S
        )
        if not block:
            print(f"DRIFT: no `{condition}` block with a :root of its own")
            fail = 1
            continue
        overrides = {
            name: (float(L), float(C), float(h))
            for name, L, C, h in re.findall(
                r"--([\w-]+):\s*oklch\(([\d.]+) ([\d.]+) ([\d.]+)\)", block.group(1)
            )
        }
        if not overrides:
            print(f"DRIFT: the `{condition}` block redefines no oklch token")
            fail = 1
            continue
        triples_for_mode.update(overrides)
    resolved[mode] = triples_for_mode
    # --on-surface goes to `oklch(1 0 0)` in high contrast, which the triple regex
    # reads fine, and print writes `oklch(0.200 0 0)`. Both parse. A token that
    # stops parsing drops back to its default value rather than vanishing, so a
    # weakened override cannot pass by becoming unreadable.
    for role, floor in ((TEXT, text_floor), (RULES, rule_floor), (DATA, rule_floor)):
        for name in role:
            fg = triples_for_mode[name]
            if role is RULES:
                grounds = ["surface"]
            elif role is DATA:
                grounds = ["surface", "code-bg"]
            else:
                grounds = ["surface", "code-bg", "surface-alt"]
            for ground in grounds:
                got = contrast(fg, triples_for_mode[ground])
                if got + 0.005 < floor:
                    print(
                        f"CONTRAST: {mode} --{name} is {got:.2f}:1 on --{ground}, "
                        f"below the {floor} floor for this mode"
                    )
                    fail = 1

# 6. --mermaid-scheme is the whole mechanism that lets a diagram follow the palette,
#    and deleting it fails silently: mermaid.js reads an empty string, decides "not
#    light", and renders a dark diagram on a light page while every other check stays
#    green. That is the exact defect this token was added to fix, so it is gated
#    rather than trusted. The token is not an oklch() value, so nothing else here sees
#    it, and the JS side is checked by name because a renamed token is the same bug.
mermaid_js = (ROOT / "mermaid.js").read_text()
mermaid_scheme_checks = [
    (":root", "dark", css),
    ("the light :root block", "light", light_block.group(1)),
]
for season in SEASONS:
    mermaid_scheme_checks += [
        (f"the {season} :root block", season, season_blocks[season]),
        (f"the light-{season} :root block", f"light-{season}", season_blocks[f"light-{season}"]),
    ]
for where, want, block_text in mermaid_scheme_checks:
    if not re.search(r"--mermaid-scheme:\s*" + want + r"\s*;", block_text):
        print(f"DRIFT: {where} does not declare --mermaid-scheme: {want}")
        fail = 1
if "--mermaid-scheme" not in mermaid_js:
    print("DRIFT: mermaid.js never reads --mermaid-scheme, so a diagram cannot follow the palette")
    fail = 1
if "prefers-color-scheme" in mermaid_js:
    print("DRIFT: mermaid.js reads prefers-color-scheme, which reports the host, not the "
          "cascade, so the forced-light sample pages would render a dark diagram. Read "
          "--mermaid-scheme off the computed style instead")
    fail = 1

#    mermaid.js decides whether a `pre` is a scrollable region from the same width the
#    stylesheet gives it `overflow-x: auto`, and the two carry that number separately.
#    A breakpoint moved on one side alone puts the tab stop where nothing scrolls, or
#    takes it away from where something does, and neither shows up in a render of the
#    other side. So the literal is pinned in both files.
SCROLL_BREAKPOINT = "(max-width: 600px)"
if f"@media {SCROLL_BREAKPOINT}" not in stylesheet:
    print(f"DRIFT: tufte-dracula.css has no `@media {SCROLL_BREAKPOINT}` block, which is "
          f"where pre.mermaid gets its scroll axis")
    fail = 1
#    The match is against the matchMedia call, not the file: mermaid.js names the same
#    breakpoint in the comment beside it, and a bare substring check passed on that
#    comment while the live query said 700px. Caught by mutating it.
if f"matchMedia('{SCROLL_BREAKPOINT}')" not in mermaid_js:
    print(f"DRIFT: mermaid.js does not call matchMedia('{SCROLL_BREAKPOINT}'), so the "
          f"diagram region no longer tracks the width at which pre.mermaid can scroll")
    fail = 1

# 7. Every declared chroma has to be reachable in sRGB, in every mode. A value above
#    the ceiling is not an error the browser reports: it clips per channel and paints
#    something else, so the stylesheet documents a color it never renders and every
#    check above still passes, because they all measure the clipped result. The
#    high-contrast block shipped three of these. --red was `oklch(0.895 0.142 21.457)`
#    where the ceiling at that lightness and hue is 0.055, so the declared chroma was
#    259% of what sRGB can hold, and Chrome painted `oklch(0.842 0.087 20.795)`: 0.053
#    of lightness and 0.055 of chroma gone, ΔE_ok 0.077 from the stated value. --pink
#    also drifted 4.9 degrees of hue, which is the part that makes this more than
#    bookkeeping.
#
#    The trap this closes is directional. An editor reading C 0.142 sees chroma to
#    spare and raises L for more contrast, but the ceiling *shrinks* as L climbs
#    (0.159 at L 0.74 against 0.052 at L 0.90 on that hue), so the color washes out
#    faster than the numbers in front of them predict. Checked in all four modes, on
#    every token the triple regex parses, not just the ones with a contrast floor.
#
#    The 0.0005 slack is one unit in the third decimal a token is written to. Sitting
#    exactly on the boundary passes, and it is still a bad place to sit: a later
#    lightness nudge tips it out. Aim for the fraction of maximum chroma the dark
#    token holds, which is the method the --data-* ramp already documents.
#
#    Six vivid accents (--red, --orange, --purple, --pink, --green, --data-1..4) hold
#    a P3-reaching chroma in dark and light mode, gated by P3_WIDENED and P3_MODES.
#    High-contrast and print keep these same tokens at their original sRGB values, so
#    they still gate against the sRGB ceiling: a real sRGB clip in either untouched
#    mode still fails loudly rather than passing under a relaxation meant for two
#    modes it never applies to.
P3_WIDENED = {"red", "orange", "purple", "pink", "green", "data-1", "data-2", "data-3", "data-4"}
P3_MODES = {"default", "prefers-color-scheme: light"} | {
    mode
    for season, config in SEASONS.items()
    for mode in ((season, f"light-{season}") if config["p3"] else ())
}
for mode, triples_for_mode in resolved.items():
    for name, (L, C, h) in sorted(triples_for_mode.items()):
        wide = name in P3_WIDENED and mode in P3_MODES
        ceiling = max_chroma_p3(L, h) if wide else max_chroma(L, h)
        if C > ceiling + 0.0005:
            gamut = "P3" if wide else "sRGB"
            print(
                f"GAMUT: {mode} --{name} declares chroma {C:.3f} at L {L:.3f} hue {h:g}, "
                f"where {gamut} holds {ceiling:.3f} ({C / ceiling * 100:.0f}% of the ceiling). "
                f"The browser clips it to {oklch_to_hex(L, C, h)} instead."
            )
            fail = 1

# 8. Vividness is policy for some tokens, so it is pinned here rather than left in
#    prose. Chroma alone does not say how colorful a token looks: the sRGB ceiling
#    moves with lightness, so one absolute chroma reads as two different intensities
#    at two lightnesses. --red carried `0.142` in three modes and landed at 87% of the
#    ceiling in dark, 65% in light and 63% in print, which is one number producing
#    three different reds. It now holds 87% in all four, which keeps it the loudest
#    accent on purpose, and the light and print values that came out of that were also
#    strictly better on every measured pair. The --data-* ramp already held its
#    fractions exactly across modes; NOTES.md stated them and nothing enforced it.
#
#    The band is the fraction of maximum in-gamut chroma, checked in every mode. It is
#    wide enough for the third decimal a token is written to and narrow enough that a
#    lightness edit made without recomputing chroma trips it, which is the whole point:
#    L and C have to move together or the token changes character.
#
#    --link, --orange, --purple, --pink and --green are still deliberately absent from
#    this table. --orange, --purple, --pink and --green each hold one absolute chroma in
#    dark and a second one in light (see NOTES.md), so their fraction still floats
#    independently per mode rather than being pinned to an invariant. Pinning those
#    means rewriting the whole palette and re-measuring every ratio in this file,
#    which is a much larger change than the drift it would prevent. A table of five
#    tokens that is true beats a table of ten that is aspirational.
#
#    The five tokens below are pinned, and in dark and light mode the ceiling they are
#    measured against is now the P3 one (P3_WIDENED / P3_MODES, same as check 7). The
#    band numbers are unchanged; only the ruler is wider, in the two modes that widened.
VIVIDNESS = {
    "red": (0.85, 0.89),
    "data-1": (0.69, 0.73),
    "data-2": (0.54, 0.58),
    "data-3": (0.59, 0.63),
    "data-4": (0.55, 0.59),
}
for mode, triples_for_mode in resolved.items():
    for name, (low, high) in VIVIDNESS.items():
        L, C, h = triples_for_mode[name]
        ceiling = max_chroma_p3(L, h) if mode in P3_MODES else max_chroma(L, h)
        got = C / ceiling
        if not low <= got <= high:
            gamut = "P3" if mode in P3_MODES else "sRGB"
            print(
                f"VIVIDNESS: {mode} --{name} is {got * 100:.1f}% of the {gamut} ceiling at "
                f"L {L:.3f} hue {h:g}, outside the {low * 100:.0f} to {high * 100:.0f}% band. "
                f"Chroma {(low + high) / 2 * ceiling:.3f} would sit mid-band."
            )
            fail = 1

#    In light mode the five accents that float elsewhere are held to one band, so a
#    status green does not shout over an h2 purple. Dark mode already spreads 45 to 61%
#    and high contrast and print are compressed by design, so none of them is pinned.
LIGHT_ACCENTS = ("orange", "purple", "pink", "green", "link")
LIGHT_BAND = (0.55, 0.65)
LIGHT_ACCENT_MODES = sorted(
    {"prefers-color-scheme: light"}
    | {f"light-{season}" for season, config in SEASONS.items() if config["light_accents"]}
)
for light_mode in LIGHT_ACCENT_MODES:
    for name in LIGHT_ACCENTS:
        L, C, h = resolved[light_mode][name]
        ceiling = max_chroma_p3(L, h) if name in P3_WIDENED else max_chroma(L, h)
        got = C / ceiling
        if not LIGHT_BAND[0] <= got <= LIGHT_BAND[1]:
            print(f"VIVIDNESS: {light_mode} --{name} is {got * 100:.1f}% of its ceiling, outside the "
                  f"{LIGHT_BAND[0] * 100:.0f} to {LIGHT_BAND[1] * 100:.0f}% accent band")
            fail = 1

# 9. An accent used as a BACKGROUND is a pair no check above ever looks at. Check 5
#    only ever puts a token in the foreground, on --surface, --code-bg or
#    --surface-alt. Three components invert that: `.verdict-*`, `.step-node` and
#    `::selection` all paint --surface TEXT on an accent fill. Nothing gated any of
#    them, and the gap is not theoretical. `.step-node` takes its fill from an
#    --icon-color custom property that NOTES.md invited an author to set from the
#    --data-* ramp, and --surface on that ramp measures 3.45 to 3.53:1 in light mode
#    and 3.60:1 in print. Those are the same numbers NOTES.md already records as "a
#    real failure a reader would have copied" from the first draft of the .tag-dot
#    fixture, one component over, caught by hand that time.
#
#    So the ramp is now out of bounds for .step-node, stated in CONTRACT.md, and the
#    permitted set is pinned below. A .tag-dot or an .icon-chip may still carry a
#    --data-* color: the dot paints currentColor on an empty element, and the chip's
#    glyph is --on-surface on a 15%-alpha tint, which measures 8.06:1 and up. Only a
#    full-strength fill under real text is the problem.
#
#    Print is skipped for `.verdict-*` alone, because the print block replaces the
#    fill with `background: none` plus a currentColor ring and recolors the text, so
#    the pair this check describes does not exist on paper. `.step-node` has no print
#    override, so it is checked there like everywhere else.
INVERTED = {
    ".verdict-*": ("surface", ["green", "orange", "red", "muted"], {"print"}),
    ".step-node": ("surface", ["orange", "link", "purple", "green"], set()),
    "::selection": ("surface", ["purple"], set()),
}
for mode, triples_for_mode in resolved.items():
    floor = MODES[mode][1]
    for component, (text, grounds, skip) in INVERTED.items():
        if mode in skip:
            continue
        for ground in grounds:
            got = contrast(triples_for_mode[text], triples_for_mode[ground])
            if got + 0.005 < floor:
                print(
                    f"CONTRAST: {mode} {component} puts --{text} text on a --{ground} "
                    f"fill at {got:.2f}:1, below the {floor} floor for this mode"
                )
                fail = 1

#    The prohibition above needs a reason that stays true, not a comment. If a later
#    edit to the ramp made --surface legible on all four members in every mode, the
#    exclusion would be dead weight and this check says so out loud rather than
#    leaving a rule nobody can retire.
ramp_ok = True
for mode, triples_for_mode in resolved.items():
    for name in DATA:
        if contrast(triples_for_mode["surface"], triples_for_mode[name]) + 0.005 < MODES[mode][1]:
            ramp_ok = False
if ramp_ok:
    print(
        "STALE: --surface now clears the text floor on every --data-* member in every "
        "mode, so the .step-node exclusion in CONTRACT.md has no reason left. Either "
        "widen INVERTED['.step-node'] to include the ramp, or delete this check."
    )
    fail = 1

# 10. Two tokens are written with relative color syntax, and the triple regex above
#     cannot see either one. `--purple-bright: oklch(from var(--purple) calc(l + 0.07)
#     c h)` and `--highlight: oklch(from var(--orange) l c h / 0.35)` therefore sat
#     outside checks 5 and 7 entirely. That matters most for --purple-bright, because
#     it is the ONE token that puts purple text on --code-bg: NOTES.md records
#     --purple itself at 4.21:1 there, the tightest accent-on-ground pair in the
#     sheet, and accepts it precisely because no purple text renders on that fill.
#     --purple-bright is the counterexample to that reasoning, it renders on every
#     highlighted code block as .hljs-type, and nothing measured it. It currently
#     clears its floor with margin, so this closes a blind spot rather than a failure,
#     but a later nudge to --purple's lightness moves it silently either way.
#
#     Only two forms exist, so this resolves those two rather than implementing
#     relative color in general. A third form fails loudly below instead of being
#     silently skipped, which is the failure mode this check exists to remove.
RELATIVE = re.compile(
    r"--([\w-]+):\s*oklch\(from var\(--([\w-]+)\) "
    r"(?:calc\(l ([+-]) ([\d.]+)\)|l) c h(?: / ([\d.]+))?\)"
)


def relative_decls(text):
    out = {}
    for name, base, sign, delta, alpha in RELATIVE.findall(text):
        shift = 0.0 if not delta else (float(delta) if sign == "+" else -float(delta))
        out[name] = (base, shift, float(alpha) if alpha else 1.0)
    return out


def encode(x):
    return 12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055


def decode(x):
    return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4


def over(fg, bg, alpha):
    """Alpha-composite two oklch triples, in the gamma-encoded space a browser uses.

    Compositing the linear values instead reads several tenths of a ratio too bright,
    which is enough to turn a failing pair into a passing one. Reproducing NOTES.md's
    own recorded .kicker numbers (6.60:1 dark, 4.71:1 light) is what confirms this is
    the right space rather than an assumption about it.
    """
    f, b = oklch_to_linear(*fg), oklch_to_linear(*bg)
    return tuple(decode(encode(x) * alpha + encode(y) * (1 - alpha)) for x, y in zip(f, b))


def relative_luminance_lin(lin):
    return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]


def contrast_lin(one, two):
    a, b = relative_luminance_lin(one), relative_luminance_lin(two)
    return (max(a, b) + 0.05) / (min(a, b) + 0.05)


base_relative = relative_decls(css)
declared_relative = set(base_relative)
season_of_mode = {
    mode: season
    for season in SEASONS
    for mode in (season, f"light-{season}")
}
for mode, (condition, text_floor, rule_floor) in MODES.items():
    triples_for_mode = resolved.get(mode)
    if triples_for_mode is None:
        continue
    blocks = []
    if mode in season_of_mode:
        blocks = [season_blocks[mode]]
        if mode.startswith("light-"):
            season = season_of_mode[mode]
            blocks = [light_block.group(1), season_blocks[season], season_blocks[mode]]
    elif condition is not None:
        found = re.search(
            re.escape(condition) + r" \{\s*:root \{(.*?)\n\s*\}", stylesheet, re.S
        )
        blocks = [found.group(1)] if found else []
    rel = dict(base_relative)
    for block in blocks:
        rel.update(relative_decls(block))
    declared_relative |= set(rel)
    for name, (base, shift, alpha) in rel.items():
        # A mode may override the relative form with a literal, which print does for
        # --purple-bright and which prefers-contrast: more now has to do as well. Check
        # 7 already owns the gamut for a literal, because the triple regex sees it; the
        # contrast floor is checked here either way, since --purple-bright is in no
        # role list above and would otherwise be measured in two modes out of four.
        literal = name in triples_for_mode
        L, C, h = triples_for_mode[name] if literal else triples_for_mode[base]
        resolved_lch = (L, C, h) if literal else (L + shift, C, h)
        origin = f"--{name}" if literal else f"--{name} (from --{base})"
        if alpha == 1.0:
            for ground in ("surface", "code-bg", "surface-alt"):
                got = contrast(resolved_lch, triples_for_mode[ground])
                if got + 0.005 < text_floor:
                    print(
                        f"CONTRAST: {mode} {origin} is {got:.2f}:1 on "
                        f"--{ground}, below the {text_floor} floor for this mode"
                    )
                    fail = 1
            if not literal:
                ceiling = (
                    max_chroma_p3(resolved_lch[0], resolved_lch[2])
                    if base in P3_WIDENED and mode in P3_MODES
                    else max_chroma(resolved_lch[0], resolved_lch[2])
                )
                if C > ceiling + 0.0005:
                    print(
                        f"GAMUT: {mode} {origin} declares chroma {C:.3f} at "
                        f"L {resolved_lch[0]:.3f}, where the ceiling holds {ceiling:.3f}"
                    )
                    fail = 1
        else:
            # An alpha wash is a background, and --on-surface is what `mark` pins on
            # top of it. The floor is 4.5 in every mode, including prefers-contrast:
            # more, because the alpha caps what the composite can reach and NOTES.md
            # already records that trade: a lower alpha would make the highlight
            # harder to see, which is the one thing the element exists to do.
            for ground in ("surface", "code-bg"):
                composite = over(resolved_lch, triples_for_mode[ground], alpha)
                got = contrast_lin(oklch_to_linear(*triples_for_mode["on-surface"]), composite)
                if got + 0.005 < 4.5:
                    print(
                        f"CONTRAST: {mode} --on-surface on --{name} ({alpha:g} alpha of "
                        f"--{base}) over --{ground} is {got:.2f}:1, below 4.5"
                    )
                    fail = 1

#     A token that stops matching RELATIVE stops being checked, and a check that
#     silently covers nothing is worse than no check. Both names are pinned.
for name in ("purple-bright", "highlight"):
    if name not in declared_relative and name not in triples:
        print(
            f"DRIFT: --{name} is neither an oklch() triple nor a relative color this "
            f"file can parse, so nothing measures it in any mode"
        )
        fail = 1

# 11. Retired with the Mermaid pie, which was the only text painted on a data fill.
#     The number stays unused so that 12 and 13 keep the names NOTES.md uses.

# 12. The bar chart puts a --data-* member somewhere no check above looks: it is an
#     alpha wash of --data-1 painted UNDER the number in the same
#     cell, so the pair is --on-surface over that wash over --surface or over the
#     row-hover fill, and the alpha decides whether it clears the text floor. That is the
#     same shape as the .kicker measurement check 10 does for a :root token, except the
#     wash is written inside a rule, so no token exists for the regex to find.
#
#     The alpha is read out of the rule rather than restated here, so nudging it is what
#     fails this check instead of silently moving a text pair under the floor.
bar = re.search(
    r"table\.bar-chart td\.bar \{ --bar-tint: oklch\(from var\(--data-1\) l c h / ([\d.]+)\)",
    stylesheet,
)
if not bar:
    print("DRIFT: table.bar-chart td.bar no longer declares --bar-tint as an alpha of "
          "--data-1, so nothing measures the number that sits on the band")
    fail = 1
else:
    bar_alpha = float(bar.group(1))
    for mode, triples_for_mode in resolved.items():
        for ground in ("surface", "surface-alt"):
            for name in DATA:
                composite = over(triples_for_mode[name], triples_for_mode[ground], bar_alpha)
                got = contrast_lin(oklch_to_linear(*triples_for_mode["on-surface"]), composite)
                if got + 0.005 < 4.5:
                    print(
                        f"CONTRAST: {mode} --on-surface on a bar band ({bar_alpha:g} alpha "
                        f"of --{name}) over --{ground} is {got:.2f}:1, below 4.5"
                    )
                    fail = 1

#     The band paints through a background image, which Chrome drops when it prints
#     (verified by render). The print pin gives it back. Forced colors drops it outright
#     and cannot get it back, which costs the band and no number, so nothing is pinned
#     for that mode. `.tag-dot::before` rides the same print pin for the same reason.
pin = "table.bar-chart td.bar, .tag-dot::before { print-color-adjust: exact;"
if pin not in stylesheet:
    print(f"DRIFT: tufte-dracula.css no longer carries `{pin}`, so a bar band and a "
          f"legend dot print blank")
    fail = 1

# 13. .claude/statusline.sh hardcodes truecolor projections of ten :root tokens, and no
#     generator owns it: it is a harness file, not payload, so a palette edit can leave a
#     stale hex there that nobody reviews the way a page gets reviewed. Its own comment tells
#     the reader to recompute by hand, which is the drift this check replaces. Each constant
#     names its token and states the hex it projects to, so both the escape and the comment
#     are pinned, and a constant edited without its comment fails too.
STATUSLINE_TOKENS = {
    "PURPLE": "purple", "LINK": "link", "LABEL": "label", "MUTED": "muted",
    "RULE": "rule-light", "GREEN": "green", "ORANGE": "orange", "RED": "red",
    "PINK": "pink", "DATA1": "data-1",
}
statusline = ROOT / ".claude" / "statusline.sh"
if not statusline.exists():
    print("DRIFT: .claude/statusline.sh is missing, so its ten :root projections go unchecked")
    fail = 1
else:
    sl = statusline.read_text()
    for const, token in STATUSLINE_TOKENS.items():
        m = re.search(
            rf"^{const}='(\d+);(\d+);(\d+)'[^\n#]*#\s*--{re.escape(token)}\b\s*#([0-9a-f]{{6}})",
            sl, re.M,
        )
        if not m:
            print(f"DRIFT: .claude/statusline.sh has no {const} constant naming --{token} "
                  f"and the hex it projects to")
            fail = 1
            continue
        got = "#%02x%02x%02x" % tuple(int(v) for v in m.groups()[:3])
        want = palette.get(token)
        if want is None:
            print(f"DRIFT: .claude/statusline.sh {const} names --{token}, not a :root token")
            fail = 1
        elif got != want or f"#{m.group(4)}" != want:
            print(f"DRIFT: .claude/statusline.sh {const} is {got} / #{m.group(4)}, but "
                  f"--{token} computes to {want}")
            fail = 1

# 14. nav.toc sits on the one composite ground outside every check above: its background
#     is color-mix(in oklab, var(--surface-alt) 60%, transparent) painted over --surface,
#     and its two text tiers (--on-surface for links, --muted for the label) were named in
#     NOTES.md and measured by hand for several releases. A hand measurement is not a gate:
#     a later edit to the fraction or to either token can move the pair under its floor with
#     nothing re-deriving it. The fraction and the token are read out of the rule, and the
#     composite is re-derived in every mode here, in the same gamma-encoded space check 10
#     and 12 use for their alpha washes.
nav = re.search(
    r"nav\.toc \{[^}]*background:\s*color-mix\(in oklab, var\(--([\w-]+)\) ([\d.]+)%, transparent\)",
    stylesheet,
)
if not nav:
    print("DRIFT: nav.toc no longer declares a color-mix background of --surface-alt over "
          "--surface, so its composite ground is left unmeasured")
    fail = 1
else:
    mix_token, mix_alpha = nav.group(1), float(nav.group(2)) / 100
    for mode, triples_for_mode in resolved.items():
        composite = over(triples_for_mode[mix_token], triples_for_mode["surface"], mix_alpha)
        for name in ("on-surface", "muted"):
            got = contrast_lin(oklch_to_linear(*triples_for_mode[name]), composite)
            if got + 0.005 < MODES[mode][1]:
                print(
                    f"CONTRAST: {mode} --{name} on nav.toc "
                    f"({mix_alpha:g} of --{mix_token} over --surface) is {got:.2f}:1, "
                    f"below the {MODES[mode][1]} floor for this mode"
                )
                fail = 1

print("Palette drift." if fail else f"Palette OK ({len(palette)} tokens, {len(MODES)} modes).")
sys.exit(fail)
