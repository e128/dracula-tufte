#!/usr/bin/env python3
"""Render each fixture in each appearance mode, and prove the palette applied.

Light mode and high-contrast mode are media queries, so nothing in the fixture
set shows them: `samples/dark.html` follows the host and the other two palettes are
invisible until a reader's OS asks for them. That left both without coverage.

Headless Chrome cannot be told which media query to match. It reads
prefers-color-scheme from the host, so the same command paints dark on a
dark-appearance mac and light on a bare CI runner, which is no basis for a gate.
So each render rewrites EVERY mode condition in a scratch copy: the target one
becomes `@media all` and the rest become `@media not all`, which never matches.
Neutralising the others is the half that makes it host-independent, and leaving
it out is what failed CI on the first attempt, because the runner reports
prefers-color-scheme: light, so the untouched fixture painted light and the
"dark" case measured the light palette. The conditions are checked as strings in
the real fixture, so a deleted or misspelled query still fails.

What each mode asserts:

  1. the fixture contains every mode `@media` condition verbatim
  2. Chrome renders the rewritten copy without error
  3. the top-left pixel is the mode's `--surface`, within a tolerance

Check 3 is what makes this more than a screenshot. It reads the first pixel of
the first PNG scanline, which needs no image library: for the first pixel of row
0 every PNG filter predicts from a left and an above byte that are both zero, so
the filtered bytes are the raw bytes. `.github/palette-check.py` check 6 gates
the contrast inside each palette; this gates that the palette arrives at all.

Check 3 does not distinguish contrast mode from dark, because the high-contrast
block deliberately leaves `--surface` alone. It raises the accents and darkens
`--surface-alt`. Sampling a text pixel instead would mean fighting antialiasing
for no gain: check 1 already fails on a deleted or misspelled query, and check 6
already fails on a weakened value. What the contrast render adds is that the mode
paints without error, and an image a person can look at.

The season modes (`season`, `season-light`, `season-thanksgiving`,
`season-thanksgiving-light`, `season-chartreuse`, `season-chartreuse-light`,
`season-st-patrick`, `season-st-patrick-light`, `season-independence-day`,
`season-independence-day-light`, `season-poland`, `season-poland-light`,
`season-bois-jacques`, `season-bois-jacques-light`, `season-halloween`,
`season-halloween-light`, `season-aurora`, `season-aurora-light`,
`season-oktoberfest`, `season-oktoberfest-light`, `season-birthday`,
`season-birthday-light`) add their
`data-season` value to the scratch copy's `<html>`
by hand, because the head snippet that sets it in a real page is a script and every
script is stripped. A season light mode also switches on the plain light block, the way a
reader on a light system sees both blocks match.

The PNGs are written for a human to look at. CI uploads them as artifacts.

**Every `<script>` is stripped from the scratch copy before Chrome ever sees it.**
Check 3 reads `body { background }`, which paints from CSS before any script runs,
so `mermaid.js` and `filter.js` are dead weight here: a CDN fetch neither check
needs, plus every `pre.mermaid` fence laying itself out through Mermaid's own
renderer, ELK included, for a background pixel that never depended on any of it.
This surfaced as a real cost, not a theoretical one: adding twelve more fences to
`samples/dark-charts.html` (see NOTES.md, Diagram types) took this script from
under a minute to over seven on a GitHub-hosted runner, rendering that same
fixture three times (once per mode) with thirteen diagrams laid out each time.
Stripping the scripts also drops the one network dependency this file used to
have with nothing here that reads its result.

Run: python3 .github/render-modes.py <outdir>

ponytail: no puppeteer, no playwright, no PIL. A `--screenshot` subprocess and
ten lines of zlib.
"""
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent

FIXTURES = ["samples/dark.html", "samples/dark-conn-map.html", "samples/dark-timeline.html", "samples/dark-charts.html"]

# surface is the expected top-left pixel: `body { background: var(--surface) }`.
# dark is the default palette, so no condition of its own, and it is what shows when
# every mode condition is switched off.
CONTRAST = "@media (prefers-contrast: more)"
LIGHT = "@media (prefers-color-scheme: light)"
SEASON = "@media screen and (prefers-contrast: no-preference)"
SEASON_LIGHT = "@media screen and (prefers-color-scheme: light) and (prefers-contrast: no-preference)"
CONDITIONS = [CONTRAST, LIGHT, SEASON, SEASON_LIGHT]
# mode: (conditions switched on, the data-season value or None, expected surface).
# The season modes need the attribute set in the scratch copy, because every script is
# stripped before Chrome sees it and the head snippet that sets it at runtime never runs.
# Season light is the light block plus both season blocks, which is the cascade a reader
# on a light system in season gets: the season block is declared later at higher
# specificity, so it wins every token it restates.
MODES = {
    "dark": ((), None, "#2a2b3c"),
    "light": ((LIGHT,), None, "#fcfcf8"),
    "contrast": ((CONTRAST,), None, "#2a2b3c"),
    "season": ((SEASON,), "christmas", "#182c1f"),
    "season-light": ((LIGHT, SEASON, SEASON_LIGHT), "christmas", "#fdf9ea"),
    "season-thanksgiving": ((SEASON,), "thanksgiving", "#291b0f"),
    "season-thanksgiving-light": ((LIGHT, SEASON, SEASON_LIGHT), "thanksgiving", "#feedd8"),
    "season-chartreuse": ((SEASON,), "chartreuse", "#4d5208"),
    "season-chartreuse-light": ((LIGHT, SEASON, SEASON_LIGHT), "chartreuse", "#cce630"),
    "season-st-patrick": ((SEASON,), "st-patrick", "#02331d"),
    "season-st-patrick-light": ((LIGHT, SEASON, SEASON_LIGHT), "st-patrick", "#d6f7dc"),
    "season-independence-day": ((SEASON,), "independence-day", "#101d38"),
    "season-independence-day-light": ((LIGHT, SEASON, SEASON_LIGHT), "independence-day", "#e8f3ff"),
    "season-poland": ((SEASON,), "poland", "#371111"),
    "season-poland-light": ((LIGHT, SEASON, SEASON_LIGHT), "poland", "#fceae8"),
    "season-bois-jacques": ((SEASON,), "bois-jacques", "#11161d"),
    "season-bois-jacques-light": ((LIGHT, SEASON, SEASON_LIGHT), "bois-jacques", "#dfe7ef"),
    "season-halloween": ((SEASON,), "halloween", "#271326"),
    "season-halloween-light": ((LIGHT, SEASON, SEASON_LIGHT), "halloween", "#f3e6f9"),
    "season-aurora": ((SEASON,), "aurora", "#0f0528"),
    "season-aurora-light": ((LIGHT, SEASON, SEASON_LIGHT), "aurora", "#c7fde4"),
    "season-oktoberfest": ((SEASON,), "oktoberfest", "#402712"),
    "season-oktoberfest-light": ((LIGHT, SEASON, SEASON_LIGHT), "oktoberfest", "#fbe9c6"),
    "season-birthday": ((SEASON,), "birthday", "#29050e"),
    "season-birthday-light": ((LIGHT, SEASON, SEASON_LIGHT), "birthday", "#d7eaff"),
}

# Chrome renders the oklch() surface through its own conversion, which lands a
# unit or two off the one in palette-check.py. 6 per channel is wide enough for
# that and far too narrow to accept a different palette. Dark and contrast share a
# surface on purpose. Every other pair must sit more than twice the tolerance apart, and
# main() refuses to run when one does not: light Christmas and the plain light surface
# are the closest pair, two warm creams 14 units apart, and a pair inside the tolerance
# would let the wrong palette pass.
TOLERANCE = 6


def find_chrome():
    """Whatever this machine calls Chrome. $CHROME wins, then PATH, then the mac app."""
    if env := os.environ.get("CHROME"):
        return env
    for name in ("google-chrome", "google-chrome-stable", "chromium", "chromium-browser"):
        if found := shutil.which(name):
            return found
    mac = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    if pathlib.Path(mac).exists():
        return mac
    sys.exit("No Chrome found. Set $CHROME to the binary.")


def first_pixel(png):
    """(r, g, b) of the top-left pixel of an 8-bit RGB or RGBA PNG."""
    if png[:8] != b"\x89PNG\r\n\x1a\n":
        sys.exit("Chrome did not write a PNG.")
    pos, depth, color, idat = 8, None, None, b""
    while pos < len(png):
        length = int.from_bytes(png[pos:pos + 4], "big")
        kind = png[pos + 4:pos + 8]
        body = png[pos + 8:pos + 8 + length]
        if kind == b"IHDR":
            depth, color = body[8], body[9]
        elif kind == b"IDAT":
            idat += body
        elif kind == b"IEND":
            break
        pos += 12 + length
    if (depth, color) not in ((8, 2), (8, 6)):
        sys.exit(f"Unsupported PNG: bit depth {depth}, color type {color}.")
    raw = zlib.decompress(idat)
    # raw[0] is row 0's filter byte. For the first pixel of row 0 the left and
    # above bytes are both zero, so every filter type is the identity there.
    return tuple(raw[1:4])


def strip_scripts(html):
    """Drop every <script>, so Chrome paints CSS alone: no CDN fetch, no diagram layout."""
    return re.sub(r"<script\b[^>]*>.*?</script>", "", html, flags=re.S)


# A Chromium launch with no profile of its own joins any running browser with the same
# name and exits 2 on --screenshot, so this gate failed whenever a browser window was
# open. One profile of its own keeps it independent of whatever the reader has running.
PROFILE = tempfile.TemporaryDirectory(prefix="render-modes-")


def render(chrome, source, outfile):
    subprocess.run(
        [chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars",
         f"--user-data-dir={PROFILE.name}",
         "--virtual-time-budget=8000", "--window-size=1400,1200",
         f"--screenshot={outfile}", source.as_uri()],
        check=True, capture_output=True,
    )
    if not outfile.exists():
        sys.exit(f"Chrome wrote no screenshot for {outfile.name}.")


def main():
    # outdir is optional and defaults to a temp dir, because the scratch HTML and the
    # PNGs are not tracked and must never land in the working tree. An earlier commit
    # here shipped ten stray files from an ad-hoc `render-modes.py modes2` run inside
    # the repo, half of them renders of deliberately broken states. CI passes
    # `mode-renders`, which .gitignore covers, so it can upload the artifact.
    if len(sys.argv) > 2:
        sys.exit("usage: render-modes.py [outdir]   (default: a temp dir)")
    outdir = pathlib.Path(sys.argv[1] if len(sys.argv) == 2 else tempfile.mkdtemp()).resolve()
    outdir.mkdir(parents=True, exist_ok=True)
    chrome = find_chrome()
    fail = 0

    hexes = {m: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) for m, (_, _, h) in MODES.items()}
    for a in hexes:
        for b in hexes:
            if a < b and hexes[a] != hexes[b] and max(abs(x - y) for x, y in zip(hexes[a], hexes[b])) <= 2 * TOLERANCE:
                sys.exit(f"{a} and {b} surfaces sit within twice the tolerance, so a wrong palette would pass")

    for name in FIXTURES:
        fixture = ROOT / name
        html = fixture.read_text()
        missing = [c for c in CONDITIONS if f"{c} {{" not in html]
        for c in missing:
            print(f"MISSING: {name} has no `{c} {{`, so that palette is unreachable")
            fail = 1
        if missing:
            continue
        stripped = strip_scripts(html)
        for mode, (on, seasonal, want_hex) in MODES.items():
            # Switch every mode off, then switch the target one on. `@media not all`
            # never matches, so what the host prefers stops mattering.
            body = stripped
            for c in CONDITIONS:
                body = body.replace(c, "@media all" if c in on else "@media not all")
            if seasonal:
                if '<html lang="en">' not in body:
                    print(f"MISSING: {name} has no bare `<html lang=\"en\">` to carry data-season")
                    fail = 1
                    continue
                body = body.replace('<html lang="en">', f'<html lang="en" data-season="{seasonal}">', 1)
            source = outdir / f"{fixture.stem}-in-{mode}.html"
            source.write_text(body)
            png = outdir / f"{fixture.stem}-in-{mode}.png"
            render(chrome, source, png)
            got = first_pixel(png.read_bytes())
            want = tuple(int(want_hex[i:i + 2], 16) for i in (1, 3, 5))
            if max(abs(a - b) for a, b in zip(got, want)) > TOLERANCE:
                got_hex = "#%02x%02x%02x" % got
                print(f"DRIFT: {name} in {mode} mode painted {got_hex}, expected {want_hex}")
                fail = 1
            else:
                print(f"  {name} {mode}: surface {want_hex} → {png.name}")

    print("Mode render drift." if fail else f"Mode renders OK ({len(FIXTURES) * len(MODES)} images).")
    sys.exit(fail)


if __name__ == "__main__":
    main()
