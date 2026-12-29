#!/usr/bin/env python3
"""Prove the two inlined scripts still bind to the fixture, by driving them.

`samples/dark.html` shipped an inert `input.filter-box` from v1.16.0 to v1.21.0. The
handler walked forward looking for a `TABLE` the fixture never had, and returned. Six
releases passed. Nothing noticed, because the contract check counts `<script>` blocks
and compares bytes, and neither question is "does this handler attach to anything".
`mermaid.js` had the same blind spot from the other side: CI proved its hex matched the
palette, and never proved a click on a diagram opened the zoom. It did not, on any
fixture, for several releases (NOTES.md, Zoom, records that one).

So this loads the real fixture, drives the real inlined scripts, and asserts observable
behaviour. It is the only check in the repo that runs the payload rather than reading it.

  filter.js   a live query hides the rows that do not match and keeps every element
              outside the input's own sibling span untouched, the group count follows
              the query, the no-matches line appears and goes away again, the
              `[role="status"]` count tracks, and clearing the query restores the
              authored count and the authored open state
  highlight.js  a `pre > code.language-x` block gains `hljs` and token spans, and a `pre > code`
              with no `language-` class stays plain
  mermaid.js  every `pre.mermaid` renders an `<svg>` and gains its own zoom button, a
              click on the live diagram opens the `<dialog>`, and the pre carries no
              `role="region"` at a width where it cannot scroll
  mermaid.js  (seasons) in dark, light and each season's dark and light palettes, the
              `--mermaid-scheme` token resolves to the mode's name, and the rendered diagram
              paints that mode's own palette: node fill and border, edge line and label text
              from `mermaid-palette.json`, and the xychart line on the charts fixture
  layout      `nav.toc` respects its 38rem cap on wide screens and clears a floated
              note stack placed before it, so the panel stays compact and avoids overlap
              (NOTES.md, Progressive disclosure)

Run: python3 .github/script-probe.py

ponytail: no node, no jsdom, no playwright. The same headless Chrome
`.github/render-modes.py` already shells out to, with `--dump-dom` instead of
`--screenshot`, and a driver script appended to a scratch copy of the fixture. The
driver writes its results into the DOM, so reading them back is one regex.

The mermaid and highlight halves need the pinned CDN, which is the one thing here that can be
unavailable rather than broken. Reachability is probed first and reported as a SKIP,
never folded into a pass: a gate that goes quiet when the network does is worse than no
gate, so the skip is loud and the exit code stays honest about what ran.
"""
import importlib.util
import json
import pathlib
import re
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request

# render-modes.py already knows how to find Chrome on this machine, and a second copy of
# that search is a second thing to keep in step. The hyphen in the filename is why this
# is a loader rather than an import.
_spec = importlib.util.spec_from_file_location(
    "render_modes", pathlib.Path(__file__).resolve().parent / "render-modes.py"
)
_rm = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_rm)
find_chrome = _rm.find_chrome

ROOT = pathlib.Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "samples/dark.html"
CHARTS = ROOT / "samples/dark-charts.html"

# The width the driver runs at. Above the (max-width: 600px) block, so `pre.mermaid` is
# `overflow: visible` and mermaid.js must NOT have made it a region: that is the
# assertion, not an incidental setting.
WINDOW = "1400,1200"

# A browser launched with no profile joins any running window with the same name and
# never finishes --dump-dom. One profile of its own keeps this probe independent of any
# browser the reader has open.
PROFILE = tempfile.TemporaryDirectory(prefix="script-probe-")

DRIVER = """
  <script type="module">
    const out = [];
    const t = (name, cond) => out.push(name + '=' + (cond ? 'PASS' : 'FAIL'));
    const publish = () => {
      const el = document.createElement('pre');
      el.id = 'script-probe';
      el.textContent = out.join('\\n');
      document.body.append(el);
    };

    // filter.js: synchronous, no network, and the half that shipped the defect.
    const input = document.querySelector('input.filter-box');
    const status = input && input.parentElement.querySelector('[role="status"]');
    const empty = input && input.parentElement.querySelector('.filter-empty');
    const group = document.querySelector('details.nav-group');
    const count = group && group.querySelector('summary .count');
    const authored = count && count.textContent;
    const wasOpen = group && group.open;
    const type = q => {
      input.value = q;
      input.dispatchEvent(new Event('input', { bubbles: true }));
    };
    const hidden = () => document.querySelectorAll('.filter-hidden').length;

    t('filter-wired', Boolean(input && status && empty && group && count));
    if (input) {
      type('grouped');
      t('filter-hides-nonmatching', hidden() === 3);
      t('filter-keeps-group-open', group.open === true);
      t('filter-status-tracks', status.textContent === '1 entry');
      t('filter-empty-stays-hidden', empty.hidden === true);

      type('no such entry anywhere');
      // Four rows plus the group itself, and nothing else on the page: an element
      // outside the input's sibling span must never be touched.
      t('filter-scope-holds', hidden() === 5);
      t('filter-empty-shows', empty.hidden === false);
      t('filter-count-follows', count.textContent === '0');
      t('filter-status-zero', status.textContent === '0 entries');

      type('');
      t('filter-restores-rows', hidden() === 0);
      t('filter-restores-count', count.textContent === authored);
      t('filter-restores-open', group.open === wasOpen);
      t('filter-restores-status', status.textContent === '4 entries');
    }

    // Decorative pseudo-element text carries empty alternative text. The `/ ""` twin
    // only wins when it sits after its base rule, and two of them once sat above it.
    const alt = (sel, pseudo) => {
      const el = document.querySelector(sel);
      return Boolean(el) && getComputedStyle(el, pseudo).content.endsWith('/ ""');
    };
    t('alt-outbound-arrow', alt('a[href^="http"]', '::after'));
    t('alt-tree-arrow', alt('table.tree [data-depth="1"] td:first-child', '::before'));
    t('alt-pull-quote', alt('blockquote.pull', '::before'));
    t('alt-summary-triangle', alt('details.deep > summary', '::before'));

    // nav.toc paints a full-width ground, and a floated note stack that outgrows its
    // paragraph must not paint under it (NOTES.md, Progressive disclosure). A float
    // shortens the line boxes of a block it overlaps, never its box, so the index has
    // to clear the stack explicitly. This is a layout claim a screenshot cannot check.
    const toc = document.querySelector('nav.toc');
    const precedesToc = (n) => Boolean(toc) &&
      Boolean(n.compareDocumentPosition(toc) & Node.DOCUMENT_POSITION_FOLLOWING);
    const notes = [...document.querySelectorAll('.sidenote, .marginnote')].filter(precedesToc);
    t('toc-note-stack-present', notes.length >= 3);
    const tr = toc ? toc.getBoundingClientRect() : { left: 0, top: 0, right: 0, bottom: 0 };
    const maxTocWidth = 38 * parseFloat(getComputedStyle(document.documentElement).fontSize);
    t('toc-width-capped', Boolean(toc) && window.innerWidth > maxTocWidth && tr.width <= maxTocWidth + 1);
    t('toc-clears-note-stack', notes.every((n) => {
      const r = n.getBoundingClientRect();
      return !(r.left < tr.right && r.right > tr.left && r.top < tr.bottom && r.bottom > tr.top);
    }));

    // The index rail's stickiness is the one claim about it a byte compare cannot see:
    // a grid item that stretches to its row has no room to stick and scrolls away with
    // the entries, and the page looks identical either way from the top. Scroll the
    // shell's top above the viewport and the rail must still sit at `top: 1rem`.
    const rail = document.querySelector('.index-rail');
    const shell = document.querySelector('.index-shell');
    if (rail && shell) {
      const back = window.scrollY;
      window.scrollTo(0, Math.round(shell.getBoundingClientRect().top + back + 120));
      const top = rail.getBoundingClientRect().top;
      t('index-rail-sticks', top >= 12 && top <= 20);
      window.scrollTo(0, back);
    } else {
      t('index-rail-sticks', false);
    }

    if (!window.__probeMermaid) {
      out.push('mermaid=SKIP');
      publish();
    } else {
      const deadline = Date.now() + 20000;
      const poll = () => {
        const pres = [...document.querySelectorAll('pre.mermaid')];
        const ready = pres.length > 0 && pres.every(
          p => p.querySelector('svg') && p.querySelector('.mermaid-zoom')
        );
        const hlReady = Boolean(document.querySelector('code.language-python .hljs-keyword'));
        if (!(ready && hlReady) && Date.now() < deadline) {
          setTimeout(poll, 250);
          return;
        }
        t('mermaid-rendered', ready);
        const hl = document.querySelector('code.language-python');
        t('highlight-runtime', Boolean(hl && hl.classList.contains('hljs') && hl.querySelector('.hljs-keyword')));
        t('highlight-plain-untouched', Boolean(document.querySelector('pre > code:not([class])') && !document.querySelector('pre > code:not([class]) .hljs-keyword')));
        t('copy-button-on-code', Boolean(hl && hl.parentElement.firstElementChild.matches('button.copy-code') && hl.parentElement.querySelector('.copy-code svg')));
        t('copy-button-not-on-mermaid', !document.querySelector('pre.mermaid .copy-code'));
        const meets44 = e => { const r = e.getBoundingClientRect(); return r.width >= 44 && r.height >= 44; };
        const copies = [...document.querySelectorAll('.copy-code')];
        t('copy-buttons-meet-44', copies.length > 0 && copies.every(meets44));
        t('zoom-buttons-meet-44', pres.every(p => { const b = p.querySelector('.mermaid-zoom'); return Boolean(b) && meets44(b); }));
        t('mermaid-no-region-when-wide', pres.every(p => !p.hasAttribute('role')));
        t('mermaid-no-tabstop-when-wide', pres.every(p => !p.hasAttribute('tabindex')));
        const canvas = document.createElement('canvas');
        canvas.width = canvas.height = 1;
        const ctx = canvas.getContext('2d');
        const rgb = value => {
          ctx.fillStyle = '#000';
          ctx.fillStyle = value;
          ctx.fillRect(0, 0, 1, 1);
          return [...ctx.getImageData(0, 0, 1, 1).data].slice(0, 3).join(',');
        };
        const clusterLabel = document.querySelector('pre.mermaid .cluster-label .nodeLabel');
        const root = document.documentElement;
        const previous = root.style.getPropertyValue('--on-surface');
        root.style.setProperty('--on-surface', '#010203');
        const clusterForced = Boolean(clusterLabel) && rgb(getComputedStyle(clusterLabel).color) === '1,2,3';
        if (previous) root.style.setProperty('--on-surface', previous);
        else root.style.removeProperty('--on-surface');
        t('mermaid-cluster-label-color', clusterForced);
        const svg = pres[0] && pres[0].querySelector('svg');
        const overlay = document.getElementById('mermaid-zoom');
        if (svg && overlay) {
          svg.dispatchEvent(new MouseEvent('click', { bubbles: true }));
          // A listener bound to a discarded clone leaves the live element with none,
          // so dispatching on the live svg is exactly the case that used to fail.
          t('mermaid-click-zooms', overlay.hasAttribute('open'));
          t('mermaid-overlay-named', Boolean(overlay.getAttribute('aria-label')));
          overlay.close();
        } else {
          t('mermaid-click-zooms', false);
        }
        publish();
      };
      poll();
    }
  </script>
"""


COPY_DRIVER = """
  <script type="module">
    const out = [];
    const t = (name, cond) => out.push(name + '=' + (cond ? 'PASS' : 'FAIL'));
    const publish = () => {
      const el = document.createElement('pre');
      el.id = 'script-probe';
      el.textContent = out.join('\\n');
      document.body.append(el);
    };
    const region = () => document.querySelector('body > span[role="status"]');
    const fake = { writeText: () => Promise.resolve() };
    try {
      Object.defineProperty(navigator, 'clipboard', { value: fake, configurable: true });
    } catch {}
    try {
      navigator.clipboard.writeText = fake.writeText;
    } catch {}
    const button = document.querySelector('.copy-code');
    t('copy-status-region', Boolean(region()));
    const hidden = region() && (() => {
      const r = region().getBoundingClientRect();
      return r.width <= 2 && r.height <= 2;
    })();
    t('copy-status-hidden', Boolean(hidden));
    if (button && region()) {
      button.click();
      setTimeout(() => {
        t('copy-status-announces', region().textContent === 'Copied');
        setTimeout(() => {
          t('copy-status-resets', region().textContent === '');
          publish();
        }, 1700);
      }, 80);
    } else {
      publish();
    }
  </script>
"""

CDN = re.search(r"from '(https://[^']+)'", (ROOT / "mermaid.js").read_text()).group(1)


# The forced-colors block had no coverage of any kind. render-modes.py renders dark,
# light and contrast, and its assertion is that the page paints that mode's --surface,
# which cannot transfer here: the whole point of forced colors is that the user agent
# repaints and the sheet's own colors stop deciding anything. So this asserts the block's
# STRUCTURE instead, which is what an edit actually breaks. The condition is forced on in
# a scratch copy, the same rewrite render-modes.py uses, so the rules apply without the
# host being in forced-colors mode.
#
# It exists because a real defect shipped here: `code` took a chip border, `pre > code` is
# `display: inline`, and the border therefore fragmented across every line of a code
# block as three broken boxes. It read as a rendering fault, and nothing rendered the mode
# to notice.
FORCED_DRIVER = """
  <script type="module">
    const out = [];
    const t = (name, cond) => out.push(name + '=' + (cond ? 'PASS' : 'FAIL'));
    const border = (el) => el && getComputedStyle(el).borderTopStyle;
    // A chip outlines itself, because forced colors drops the fill that bounded it.
    t('fc-inline-code-outlined', border(document.querySelector('p code')) === 'solid');
    t('fc-kbd-outlined', border(document.querySelector('kbd')) === 'solid');
    t('fc-verdict-outlined', border(document.querySelector('.verdict')) === 'solid');
    t('fc-table-outlined', border(document.querySelector('table')) === 'solid');
    t('fc-cell-outlined', border(document.querySelector('td')) === 'solid');
    // A code BLOCK is not a chip. Its `pre` keeps a real border-inline-start, so the
    // block stays bounded, and a border on the inline `code` inside it only fragments.
    t('fc-block-code-not-outlined', border(document.querySelector('pre > code')) === 'none');
    t('fc-pre-keeps-its-bar',
      getComputedStyle(document.querySelector('pre')).borderInlineStartStyle === 'solid');
    const el = document.createElement('pre');
    el.id = 'script-probe';
    el.textContent = out.join('\\n');
    document.body.append(el);
  </script>
"""

# A bar that disagrees with its own number is a lie factor above 1, and nothing else in this
# repo reads the pair. A cell ending in `%` states its bar outright. A bare count states a share
# of the column maximum. A `td.dot` states its value in the following `td.num` on the same scale,
# and its own cell must hold no text. A `dl.meter` states the same percent in `dd.v` that its
# `--bar` carries, and its band must actually paint at that width. A sparkline states its whole series in `data-values`, every column must
# draw its own value on one shared scale, and a row's first and latest cells must match the label's ends. This reaches the
# fixture only: a consumer's page is never read here.
FIDELITY_DRIVER = """
  <script type="module">
    const out = [];
    const t = (name, cond) => out.push(name + '=' + (cond ? 'PASS' : 'FAIL'));
    const series = el => el.getAttribute('data-values').split(',').map(parseFloat);
    const pct = el => parseFloat(el.style.getPropertyValue('--bar') || el.style.getPropertyValue('--h'));
    let bars = 0, sparks = 0, dots = 0, bad = [];
    for (const table of document.querySelectorAll('table.bar-chart')) {
      const cells = [...table.querySelectorAll('td.bar')];
      const nums = cells.map(c => parseFloat(c.textContent));
      const max = Math.max(...nums);
      cells.forEach((c, i) => {
        bars++;
        const want = c.textContent.trim().endsWith('%') ? nums[i] : nums[i] / max * 100;
        if (Math.abs(pct(c) - want) > 1) bad.push(c.textContent.trim() + ' drew ' + pct(c) + '%');
      });
      const dotCells = [...table.querySelectorAll('td.dot')];
      if (dotCells.length) {
        const dnums = dotCells.map(c => parseFloat(c.nextElementSibling && c.nextElementSibling.textContent));
        const dmax = Math.max(...dnums);
        dotCells.forEach((c, i) => {
          dots++;
          if (c.textContent.trim() !== '') bad.push('dot cell carries text');
          const num = c.nextElementSibling;
          if (!num || !num.classList.contains('num')) { bad.push('dot without a following td.num'); return; }
          const want = num.textContent.trim().endsWith('%') ? dnums[i] : dnums[i] / dmax * 100;
          if (isNaN(dnums[i])) bad.push('dot value cell is not a number');
          else if (Math.abs(pct(c) - want) > 1) bad.push('dot at ' + pct(c) + '% vs value ' + num.textContent.trim());
        });
      }
      for (const row of table.querySelectorAll('tr')) {
        const spark = row.querySelector('.spark');
        const nn = [...row.querySelectorAll('td.num')].map(c => parseFloat(c.textContent));
        if (!spark || nn.length !== 2) continue;
        const v = series(spark);
        if (v[0] !== nn[0] || v[v.length - 1] !== nn[1]) bad.push('spark ends ' + nn.join('->') + ' vs label ' + v.join(','));
      }
    }
    let meters = 0;
    for (const meter of document.querySelectorAll('dl.meter')) {
      meters++;
      const bar = parseFloat(meter.style.getPropertyValue('--bar'));
      const v = meter.querySelector('.v');
      if (isNaN(bar)) bad.push('meter without --bar');
      else if (!v || !v.textContent.includes('%')) bad.push('meter value missing a percent');
      else if (Math.abs(parseFloat(v.textContent) - bar) > 1) bad.push('meter value ' + v.textContent.trim() + ' vs --bar ' + bar + '%');
      const size = getComputedStyle(meter, '::after').backgroundSize.split(' ')[0];
      if (size.endsWith('%')) {
        if (Math.abs(parseFloat(size) - bar) > 1) bad.push('meter band ' + size + ' vs --bar ' + bar + '%');
      } else {
        const box = meter.clientWidth - 2;
        if (Math.abs(parseFloat(size) - box * bar / 100) > 2) bad.push('meter band ' + size + 'px vs --bar ' + bar + '%');
      }
    }
    t('fidelity-meters-found', meters >= 3);
    t('fidelity-meter-band-paints', meters >= 3 && !bad.some(b => b.startsWith('meter band')));
    const groups = new Map();
    for (const meter of document.querySelectorAll('dl.meter')) {
      const key = meter.parentElement;
      if (!groups.has(key)) groups.set(key, []);
      groups.get(key).push(meter);
    }
    t('fidelity-meter-columns-align', [...groups.values()].every(group => {
      const xs = group.map(m => m.querySelector('.v')).filter(Boolean)
        .map(v => Math.round(v.getBoundingClientRect().right));
      return xs.length < 2 || new Set(xs).size === 1;
    }));
    t('fidelity-dots-found', dots >= 3);
    let scale = 0, inline = 0;
    for (const spark of document.querySelectorAll('.spark')) {
      sparks++;
      const v = series(spark), h = [...spark.children].map(pct);
      if (v.length !== h.length) { bad.push('spark values'); continue; }
      const fit = spark.classList.contains('fit');
      if (fit && spark.closest('table.bar-chart')) bad.push('fit spark inside a shared-scale table');
      const lo = Math.min(...v), hi = Math.max(...v);
      h.forEach((x, i) => {
        if (!(x >= 0 && x <= 100)) bad.push('spark column outside 0-100');
        if (fit) {
          if (Math.abs(x - (10 + 90 * (v[i] - lo) / (hi - lo))) > 1) bad.push('fit column ' + v[i] + ' drew ' + x + '%');
          return;
        }
        scale ||= x / v[i];
        if (Math.abs(x - v[i] * scale) > 1) bad.push('spark column ' + v[i] + ' drew ' + x + '%');
      });
      if (!spark.closest('td')) {
        inline++;
        const lh = parseFloat(getComputedStyle(spark.parentElement).lineHeight);
        if (spark.getBoundingClientRect().height > lh) bad.push('inline spark taller than its line');
      }
    }
    t('fidelity-spark-inline', inline >= 2);
    t('fidelity-bars-found', bars >= 20 && sparks >= 4);
    t('fidelity-bars-match-numbers', bad.length === 0);
    if (bad.length) console.error(bad.join('; '));
    if (window.__probeMermaid) {
      const stop = Date.now() + 20000;
      const xy = await new Promise(done => {
        (function poll() {
          const found = document.querySelector('svg[aria-roledescription="xychart"]');
          if (found || Date.now() > stop) done(found); else setTimeout(poll, 250);
        })();
      });
      const line = xy && xy.querySelector('path[stroke]');
      t('fidelity-xychart-themed', Boolean(line) && __XY__.includes(line.getAttribute('stroke').toLowerCase()));
      // Mermaid renders the fences asynchronously. The first chart does not prove
      // that later diagrams or their accessibility metadata have finished rendering.
      const named = await new Promise(done => {
        (function poll() {
          const pres = [...document.querySelectorAll('pre.mermaid')];
          const ready = pres.length > 0 && pres.every(p => {
            const s = p.querySelector('svg');
            return Boolean(s && s.querySelector('title'));
          });
          if (ready || Date.now() > stop) done(ready); else setTimeout(poll, 250);
        })();
      });
      t('fidelity-diagrams-named', named);
    }
    const el = document.createElement('pre');
    el.id = 'script-probe';
    el.textContent = out.join('\\n');
    document.body.append(el);
  </script>
"""

# mermaid.js reads --mermaid-scheme once, at init, and picks one of the twenty-four hex maps.
# The base driver proves a diagram renders and zooms, and says nothing about WHICH palette it
# painted, so a seasonal token that fell through to the dark map would pass every assertion
# above. This renders the fixture in each listed mode with the same condition rewrite
# render-modes.py uses, and reads the painted result back out of the live SVG instead of
# trusting the source: the computed stroke and fill of a flowchart node, the edge line, the
# label text, and the xychart line, each against the hex `mermaid-palette.json` declares for
# that mode. The scheme token is asserted first, so a mode that resolves the wrong token
# fails there with its real cause.
SEASON_DRIVER = """
  <script type="module">
    const out = [];
    const want = __WANT__;
    const t = (name, cond) => out.push('palette-' + want.mode + '-' + name + '=' + (cond ? 'PASS' : 'FAIL'));
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = 1;
    const ctx = canvas.getContext('2d');
    const rgb = value => {
      ctx.fillStyle = '#000';
      ctx.fillStyle = value;
      ctx.fillRect(0, 0, 1, 1);
      return [...ctx.getImageData(0, 0, 1, 1).data].slice(0, 3).join(',');
    };
    t('token', getComputedStyle(document.documentElement).getPropertyValue('--mermaid-scheme').trim() === want.scheme);
    const stop = Date.now() + 20000;
    const kind = want.plot ? 'svg[aria-roledescription="xychart"]' : 'svg[aria-roledescription="flowchart"]';
    const svg = await new Promise(done => {
      (function poll() {
        const found = document.querySelector('pre.mermaid ' + kind);
        const kanban = document.querySelector('pre.mermaid svg[aria-roledescription="kanban"]');
        if ((found && (!want.plot || kanban)) || Date.now() > stop) done(found); else setTimeout(poll, 250);
      })();
    });
    t('rendered', Boolean(svg));
    if (svg && want.plot) {
      const line = svg.querySelector('path[stroke]');
      t('line', Boolean(line) && line.getAttribute('stroke').toLowerCase() === want.plot.toLowerCase());
      const kanban = document.querySelector('pre.mermaid svg[aria-roledescription="kanban"]');
      const darkModeStyle = kanban ? kanban.getAttribute('style') || '' : '';
      t('dark-mode', darkModeStyle.includes(want.dark ? 'clamp(0, l - 10' : 'clamp(0, l + 10'));
    } else if (svg) {
      const paint = (sel, prop) => { const el = svg.querySelector(sel); return el ? getComputedStyle(el)[prop] : ''; };
      t('node-border', rgb(paint('.node rect', 'stroke')) === rgb(want.nodeBorder));
      t('node-fill', rgb(paint('.node rect', 'fill')) === rgb(want.mainBkg));
      t('edge-line', rgb(paint('.flowchart-link', 'stroke')) === rgb(want.lineColor));
      t('label-text', rgb(paint('.nodeLabel', 'color')) === rgb(want.text));
    }
    const el = document.createElement('pre');
    el.id = 'script-probe';
    el.textContent = out.join('\\n');
    document.body.append(el);
  </script>
"""

# mode: (the token mermaid.js must read, the mermaid-palette.json section it must paint).
SEASON_MODES = {
    "dark": ("dark", "init"),
    "light": ("light", "initLight"),
    "season": ("christmas", "initChristmas"),
    "season-light": ("light-christmas", "initChristmasLight"),
    "season-thanksgiving": ("thanksgiving", "initThanksgiving"),
    "season-thanksgiving-light": ("light-thanksgiving", "initThanksgivingLight"),
    "season-chartreuse": ("chartreuse", "initChartreuse"),
    "season-chartreuse-light": ("light-chartreuse", "initChartreuseLight"),
    "season-st-patrick": ("st-patrick", "initStPatrick"),
    "season-st-patrick-light": ("light-st-patrick", "initStPatrickLight"),
    "season-independence-day": ("independence-day", "initIndependenceDay"),
    "season-independence-day-light": ("light-independence-day", "initIndependenceDayLight"),
    "season-poland": ("poland", "initPoland"),
    "season-poland-light": ("light-poland", "initPolandLight"),
    "season-bois-jacques": ("bois-jacques", "initBoisJacques"),
    "season-bois-jacques-light": ("light-bois-jacques", "initBoisJacquesLight"),
    "season-halloween": ("halloween", "initHalloween"),
    "season-halloween-light": ("light-halloween", "initHalloweenLight"),
    "season-aurora": ("aurora", "initAurora"),
    "season-aurora-light": ("light-aurora", "initAuroraLight"),
    "season-oktoberfest": ("oktoberfest", "initOktoberfest"),
    "season-oktoberfest-light": ("light-oktoberfest", "initOktoberfestLight"),
    "season-birthday": ("birthday", "initBirthday"),
    "season-birthday-light": ("light-birthday", "initBirthdayLight"),
    "season-spring-thaw": ("spring-thaw", "initSpringThaw"),
    "season-spring-thaw-light": ("light-spring-thaw", "initSpringThawLight"),
    "season-april-rain": ("april-rain", "initAprilRain"),
    "season-april-rain-light": ("light-april-rain", "initAprilRainLight"),
    "season-dogwood": ("dogwood", "initDogwood"),
    "season-dogwood-light": ("light-dogwood", "initDogwoodLight"),
}


def dateless(page):
    """The page without its seasonal head snippet, so no assertion here reads the clock."""
    out, n = re.subn(r"[ \t]*<script>(?:(?!</script>).)*data-season(?:(?!</script>).)*</script>\n",
                     "", page, count=1, flags=re.S)
    if n != 1:
        sys.exit("The fixture carries no seasonal head snippet to remove. Regenerate the fixtures.")
    return out


def in_mode(html, mode, name):
    """The fixture with exactly `mode`'s conditions on, as render-modes.py rewrites them."""
    on, seasonal, _ = _rm.MODES[mode]
    for c in _rm.CONDITIONS:
        if f"{c} {{" not in html:
            sys.exit(f"{name} has no `{c} {{`, so the season palettes are unreachable. "
                     f"Regenerate the fixtures.")
        html = html.replace(c, "@media all" if c in on else "@media not all")
    if seasonal:
        if '<html lang="en">' not in html:
            sys.exit(f'{name} has no bare `<html lang="en">` to carry data-season.')
        html = html.replace('<html lang="en">', f'<html lang="en" data-season="{seasonal}">', 1)
    return html


def season_want(mode, plots, charts):
    scheme, section = SEASON_MODES[mode]
    hexes = {k: v["hex"] for k, v in plots[section].items() if k != "_comment"}
    want = {"mode": mode + ("-xychart" if charts else ""), "scheme": scheme, "dark": not scheme.startswith("light"),
            "nodeBorder": hexes["nodeBorder"], "mainBkg": hexes["mainBkg"],
            "lineColor": hexes["lineColor"], "text": hexes["textColor"]}
    if charts:
        want["plot"] = hexes["plotColorPalette"]
    return want


FORCED_CONDITION = "@media (forced-colors: active)"


def cdn_reachable():
    try:
        with urllib.request.urlopen(CDN, timeout=10) as r:
            return r.status == 200
    except (urllib.error.URLError, OSError) as error:
        print(f"SKIP: CDN precheck failed: {error}")
        return False


def run(body, floor, what):
    """Render `body` in headless Chrome and read the driver's published results back."""
    with tempfile.TemporaryDirectory() as tmp:
        source = pathlib.Path(tmp) / "probe.html"
        source.write_text(body)
        dump = subprocess.run(
            [find_chrome(), "--headless=new", "--disable-gpu", "--hide-scrollbars",
             f"--user-data-dir={PROFILE.name}",
             "--virtual-time-budget=25000", f"--window-size={WINDOW}",
             "--dump-dom", source.as_uri()],
            check=True, capture_output=True, text=True,
        ).stdout

    found = re.search(r'<pre id="script-probe">(.*?)</pre>', dump, re.S)
    if not found:
        sys.exit(
            f"The {what} probe never published a result. Either an inlined script threw "
            f"before the driver ran, or the driver itself did not reach its append."
        )
    results = [line.strip() for line in found.group(1).splitlines() if line.strip()]
    if len(results) < floor:
        sys.exit(f"Only {len(results)} {what} assertions reported, refusing to pass vacuously.")
    return results


def main():
    mermaid = cdn_reachable()
    if not mermaid:
        print(f"SKIP: The precheck for {CDN} did not pass. Mermaid and Highlight.js checks did not run.")

    html = dateless(FIXTURE.read_text())
    if "</body>" not in html:
        sys.exit(f"{FIXTURE.name} has no </body> to append the driver to.")
    flag = f"  <script>window.__probeMermaid = {'true' if mermaid else 'false'};</script>\n"
    results = run(html.replace("</body>", flag + DRIVER + "\n</body>", 1), 20, "binding")
    results += run(html.replace("</body>", flag + COPY_DRIVER + "\n</body>", 1), 4, "copy status")

    # Same page, forced-colors switched on by rewriting the condition. Checked as a
    # string in the real fixture first, so a renamed or deleted query fails loudly here
    # instead of leaving the rewrite a silent no-op and the assertions vacuous.
    if f"{FORCED_CONDITION} {{" not in html:
        sys.exit(f"{FIXTURE.name} has no `{FORCED_CONDITION} {{`, so that block is unreachable.")
    forced = html.replace(FORCED_CONDITION, "@media all", 1)
    results += run(forced.replace("</body>", FORCED_DRIVER + "\n</body>", 1), 7, "forced-colors")

    charts = dateless(CHARTS.read_text())
    plots = json.loads((ROOT / "mermaid-palette.json").read_text())
    xy = json.dumps([plots[k]["plotColorPalette"]["hex"] for k in ("init", "initLight")])
    driver = FIDELITY_DRIVER.replace("__XY__", xy)
    results += run(charts.replace("</body>", flag + driver + "\n</body>", 1), 9 if mermaid else 7, "fidelity")

    if mermaid:
        # Palettes that were never distinct would pass every per-mode check below, so
        # the maps are required to differ on the colors the driver reads before they are used.
        sections = [plots[section] for _, section in SEASON_MODES.values()]
        keys = ("nodeBorder", "mainBkg", "lineColor", "textColor")
        if len({tuple(section[key]["hex"] for key in keys) for section in sections}) != len(sections):
            sys.exit("mermaid-palette.json season palettes do not have distinct colour tuples, "
                     "so a wrong palette would pass the season probe.")
        for mode in SEASON_MODES:
            want = json.dumps(season_want(mode, plots, False))
            body = in_mode(html, mode, FIXTURE.name).replace("</body>", flag + SEASON_DRIVER.replace("__WANT__", want) + "\n</body>", 1)
            results += run(body, 6, f"{mode} palette")
        for mode in SEASON_MODES:
            want = json.dumps(season_want(mode, plots, True))
            body = in_mode(charts, mode, CHARTS.name).replace("</body>", flag + SEASON_DRIVER.replace("__WANT__", want) + "\n</body>", 1)
            results += run(body, 3, f"{mode} xychart")

    fail = 0
    for line in results:
        name, _, verdict = line.partition("=")
        if verdict == "FAIL":
            print(f"BINDING: {name} failed. The inlined script did not behave as the "
                  f"contract says it does.")
            fail = 1
        else:
            print(f"  {name}: {verdict}")

    print("Script binding broken." if fail else f"Script binding OK ({len(results)} assertions).")
    sys.exit(fail)


if __name__ == "__main__":
    main()
