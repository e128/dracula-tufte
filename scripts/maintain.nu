#!/usr/bin/env nu
# maintain.nu does regular upkeep: local contract check (mirrors CI without a
# push round-trip), release-gate selftest, template-version bump across the
# version stamps, CI-gated release tagging, mermaid and highlight.js CDN pin bumps.
# Run: `nu maintain.nu check|selftest|bump <version>|release <version>|mermaid <version>|highlight <version>`
#
# ponytail: wraps existing build-sample.nu + string replace, no new build
# system. bump/mermaid stop short of commit, and that stays manual. `release` does
# push and tag, because the ordering between them is the whole point: a tag
# pushed beside its commit claims the contract held before anything checked it.

# path self is this file, so its dirname is scripts/ and ROOT is the repo above it.
# Everything resolves from ROOT, never from cwd, so this runs from anywhere in the tree.
# SCRIPTS is kept separate because the verbs below spawn sibling scripts by path.
const SCRIPTS = path self | path dirname
const ROOT = $SCRIPTS | path dirname

# The fixtures are the dark pages and the light pages generated from them. Every
# loop below names this list instead of repeating it, so a new fixture is added once.
const DARK_FIXTURES = [samples/dark.html samples/dark-conn-map.html samples/dark-timeline.html samples/dark-charts.html]
const LIGHT_FIXTURES = [samples/light.html samples/light-conn-map.html samples/light-timeline.html samples/light-charts.html]
const SEASON_PREVIEWS = [samples/april-rain-dark.html samples/april-rain-light.html samples/aurora-dark.html samples/aurora-light.html samples/birthday-dark.html samples/birthday-light.html samples/bois-jacques-dark.html samples/bois-jacques-light.html samples/chartreuse-dark.html samples/chartreuse-light.html samples/christmas-dark.html samples/christmas-light.html samples/dogwood-dark.html samples/dogwood-light.html samples/halloween-dark.html samples/halloween-light.html samples/independence-day-dark.html samples/independence-day-light.html samples/oktoberfest-dark.html samples/oktoberfest-light.html samples/poland-dark.html samples/poland-light.html samples/spring-thaw-dark.html samples/spring-thaw-light.html samples/st-patrick-dark.html samples/st-patrick-light.html samples/thanksgiving-dark.html samples/thanksgiving-light.html]
const FIXTURES = $DARK_FIXTURES ++ $LIGHT_FIXTURES ++ $SEASON_PREVIEWS

# `dark` -> init, `light` -> initLight, `christmas` -> initChristmas, and
# `light-christmas` -> initChristmasLight. Derived from palette-check.py's `--dump`
# keys so a new season needs no second list here.
def palette-section [mode: string] {
  if $mode == "dark" { return "init" }
  if $mode == "light" { return "initLight" }
  let light = ($mode | str starts-with "light-")
  let name = (if $light { $mode | str substring 6.. } else { $mode })
  let title = ($name | split row "-" | each {|word| $word | str capitalize } | str join "")
  let suffix = (if $light { "Light" } else { "" })
  $"init($title)($suffix)"
}

def read-root [file: string] {
  open --raw ($ROOT | path join $file)
}

# The version the stylesheet stamps on its line 2, which is the one the release tags.
def stamped-version [] {
  read-root tufte-dracula.css | lines | get 1 | parse --regex 'v(?<v>[\d.]+)' | get v.0
}

# bump, release and mermaid all take a version and rewrite files or push a tag from it,
# so a typo such as `v1.57` is refused before anything is touched.
def require-semver [version: string] {
  if not ($version =~ '^\d+\.\d+\.\d+$') {
    error make { msg: $"($version) is not a MAJOR.MINOR.PATCH version, for example 1.57.0" }
  }
}

# This Nushell build has no version type, so the release-table gate compares the three
# numbers itself. It only ever asks "is this row newer than the newest tag".
def semver-gt [a: string, b: string] {
  let x = ($a | str substring 1.. | split row "." | each {|n| $n | into int })
  let y = ($b | str substring 1.. | split row "." | each {|n| $n | into int })
  if $x.0 != $y.0 { return ($x.0 > $y.0) }
  if $x.1 != $y.1 { return ($x.1 > $y.1) }
  ($x.2 > $y.2)
}

# A count in words for the house style, 0 to 99, capitalised. Null outside that range, so a
# caller fails loudly rather than comparing against a word it cannot read.
def count-word [n: int] {
  let ones = [zero one two three four five six seven eight nine ten eleven twelve thirteen
              fourteen fifteen sixteen seventeen eighteen nineteen]
  let tens = [null null twenty thirty forty fifty sixty seventy eighty ninety]
  if $n < 0 or $n > 99 { return null }
  let word = if $n < 20 {
    $ones | get $n
  } else if ($n mod 10) == 0 {
    $tens | get ($n // 10)
  } else {
    $"($tens | get ($n // 10))-($ones | get ($n mod 10))"
  }
  $word | str capitalize
}

# Tracked files that carry an em-dash or an en-dash, with how many lines. The patterns are
# `\u{...}` escapes because this file is tracked and a literal character would trip the
# gate it implements. rg exits 1 on no match, which is the passing case, so the exit code
# is read rather than trusted.
#
# One rg over every tracked file, not one per file: the per-file form spawned a process
# for each of the ~300 tracked files on every `check` and every `bump`, which dominated
# the runtime of both. `--with-filename` is explicit because rg prints a bare count when
# it is handed a single path, and the parse below expects the `path:count` shape.
def dash-files [] {
  let files = (^git -C $ROOT ls-files | lines)
  if ($files | is-empty) { return [] }
  let hits = (^rg -c --with-filename --no-messages -e '\u{2014}' -e '\u{2013}'
    ...($files | each {|f| $ROOT | path join $f }) | complete)
  if $hits.exit_code != 0 { return [] }
  $hits.stdout | lines | parse --regex '^(?<file>.+):(?<count>\d+)$'
    | each {|r| {file: ($r.file | path relative-to $ROOT), count: $r.count} }
}

def main [] {
  print "usage: nu scripts/maintain.nu <check|selftest|contract-markup|release-table|markdown-links|cdn-pins|hover-guard|comments-guard|instruction-files|commit-emails [base]|bump <version>|release <version>|mermaid <version>|highlight <version>>"
}

# CONTRACT.md section 3 promises the last ten releases, including the ones whose answer
# is `nothing`. Nothing checked it, so by v1.72.0 the table held ten rows spread over
# thirteen tags and omitted v1.71.0, and a skipped row read exactly like a release that
# changed nothing. The table is written in the release commit, before `release` creates
# the tag, so a first row with no tag yet is the prospective release and is allowed;
# every row after it must equal the latest nine tags.
#
# CI checks out with full history so tags exist. A shallow checkout cannot answer the
# question, so it fails loudly here rather than passing on an empty list.
def release-table-ok [] {
  let contract = (read-root CONTRACT.md)
  let section = ($contract | split row "## 3. What changed" | get 1 | split row "## 4." | get 0)
  let rows = ($section | lines | parse --regex '^\| (?<v>v\d+\.\d+\.\d+) ' | get v)
  let tags = (^git -C $ROOT tag --sort=-v:refname | lines | where {|t| $t =~ '^v\d+\.\d+\.\d+$' })
  if ($tags | length) < 10 {
    print $"CONTRACT: section 3 cannot be checked against ($tags | length) version tags. Run `git fetch --tags` or use a full clone."
    return false
  }
  if ($rows | length) != 10 {
    print $"CONTRACT: section 3 has ($rows | length) release rows, not ten."
    return false
  }
  let stamped = $"v(stamped-version)"
  if ($rows | first) != $stamped {
    print $"CONTRACT: section 3 starts at ($rows | first), but the stylesheet stamps ($stamped). The newest row must name the release being cut."
    return false
  }
  let want = ($tags | first 10)
  if $rows == $want { return true }
  let head = ($rows | first)
  let rest = ($rows | skip 1)
  if ($head in $tags) {
    print $"CONTRACT: section 3 starts at ($head), which is already tagged, but its rows do not match the latest ten tags (($want | str join ', '))."
    return false
  }
  if $rest != ($tags | first 9) {
    print $"CONTRACT: section 3 rows after ($head) must be the latest nine tags (($tags | first 9 | str join ', ')), but they are (($rest | str join ', '))."
    return false
  }
  if not (semver-gt $head ($tags | first)) {
    print $"CONTRACT: section 3 starts at ($head), which is not newer than the newest tag ($tags | first)."
    return false
  }
  true
}

# CONTRACT.md section 2 points at a fixture for most of its requirements, so a reader
# gets a working example instead of only a sentence. Those pointers used to be line
# numbers into a generated file, and all 22 of them were wrong by v1.38.1 with every
# check green: a fixture is regenerated on every payload edit, so a line number rots on
# a change that has nothing to do with the requirement it names. They are search strings
# now, and this keeps them true. A pointer that stops matching sends a consumer's
# generator to markup which does not demonstrate the requirement, and looks
# authoritative doing it.
#
# It lives in its own definition, not inline in `check`, because CI mirrors `check` step
# by step and a step that exists only locally is a step that does not gate a merge.
# `main contract-markup` is the CI entry point and `check` calls the same function. Every
# check below is one of CONTRACT.md section 2 obligations measured against the repo own
# fixtures, plus section 2 claims about itself.
def contract-markup-ok [] {
  mut ok = true
  let contract = (open --raw ($ROOT | path join "CONTRACT.md"))
  # Whitespace-tolerant on purpose: a pointer wraps wherever the 100-column prose puts
  # it, so `(in`, the filename, `search` and the string can each land on a new line.
  let pointers = ($contract | parse --regex '\(in\s+`(?<file>samples/[\w.-]+)`,\s+search\s+`(?<needle>[^`]+)`\)')
  if ($pointers | length) < 20 {
    print $"CONTRACT.md section 2 has only ($pointers | length) fixture pointers, refusing to pass vacuously"
    $ok = false
  }
  for p in $pointers {
    let target = ($ROOT | path join $p.file)
    if not ($target | path exists) {
      print $"CONTRACT: pointer names ($p.file), which does not exist"
      $ok = false
    } else if not ((open --raw $target) | str contains $p.needle) {
      print $"CONTRACT: ($p.file) no longer contains `($p.needle)`, so that requirement points at nothing"
      $ok = false
    }
  }

  # Section 2 claims two countable things about itself, and both had gone false. It says
  # every requirement either points at a fixture or says it has no fixture yet: five
  # bullets did neither, so a generator was told to read an example that was never
  # named. And it states the requirement count in prose, which read "Sixteen" against
  # 21 bullets before v1.39.0 and is exactly the drift a spelled-out number invites.
  # Both are derived from the bullets now rather than trusted.
  let section2 = ($contract | split row "## 2. Emit this markup" | get 1 | split row "## 3." | get 0)
  let bullets = ($section2 | split row "\n- [ ] " | skip 1)
  if ($bullets | length) < 20 {
    print $"CONTRACT.md section 2 parsed only ($bullets | length) requirement bullets, refusing to pass vacuously"
    $ok = false
  }
  for b in $bullets {
    let has_pointer = ($b =~ '\(in\s+`samples/[\w.-]+`,\s+search\s+`[^`]+`\)')
    let says_none = ($b | str contains "No fixture demonstrates this yet")
    if not ($has_pointer or $says_none) {
      let first = ($b | str replace --all --regex '\s+' ' ' | str substring 0..70)
      print $"CONTRACT: this requirement neither points at a fixture nor says it has none: ($first)"
      $ok = false
    }
  }

  # Spelled out, because the house style writes a count in words. `count-word` returns null
  # outside 0 to 99 and this fails loudly there rather than passing on a word it cannot read.
  let want = (count-word ($bullets | length))
  if $want == null {
    print $"CONTRACT: ($bullets | length) requirements is outside the 0 to 99 range `count-word` spells out."
    $ok = false
  } else if not ($section2 | str starts-with $"\n\n($want) requirements.") {
    print $"CONTRACT: section 2 has ($bullets | length) bullets, so it must open `($want) requirements.`"
    $ok = false
  } else if not ((open --raw ($ROOT | path join "README.md")) | str contains $"The ($want | str lowercase) markup requirements") {
    print $"CONTRACT: README.md does not say `The ($want | str lowercase) markup requirements`, so the two counts disagree"
    $ok = false
  }

  # The stylesheet hands every unwrapped table its own sideways-scroll axis below
  # 1000px, so a table with no tab stop is a scroll container no keyboard can reach.
  # CONTRACT.md section 2 has required `tabindex="0"` plus a `<caption>` there since
  # v1.27.0, and two fixture tables still drifted past it, because nothing checked.
  # A wrapped table is exempt: `.table-scroll` owns the tab stop and the role, which
  # is why the wrapper case is deleted before the scan rather than special-cased in
  # the predicate. `role="region"` on the table itself is the separate defect the same
  # contract line bans: it overrides `role="table"` and takes the row and column
  # semantics with it.
  for f in $FIXTURES {
    let body = (read-root $f)
    let unwrapped = ($body | str replace --all --regex '(?s)<div class="table-scroll"[^>]*>\s*<table[^>]*>' '')
    for t in ($unwrapped | parse --regex '<table(?<attrs>[^>]*)>') {
      if not ($t.attrs =~ 'tabindex="0"') {
        print $"($f): <table($t.attrs)> is unwrapped with no tabindex=\"0\", so its scroll axis is keyboard-unreachable below 1000px"
        $ok = false
      }
    }
    for t in ($body | parse --regex '<table(?<attrs>[^>]*)>') {
      if ($t.attrs =~ 'role="region"') {
        print $"($f): <table($t.attrs)> carries role=\"region\", which overrides role=\"table\""
        $ok = false
      }
    }
  }

  # `--icon-color` on a `.step-node` arrives in an inline style attribute, so no CSS
  # rule and no palette check can see it. CONTRACT.md section 2 bans the `--data-*`
  # ramp there: the node fills at full strength and its letter is `--surface` painted
  # on that fill, which measures 3.45 to 3.53:1 in light mode, under the text floor.
  # This catches the repo's own fixtures only. It cannot reach a consumer, and that is
  # stated in CONTRACT.md rather than pretended away here.
  for f in $FIXTURES {
    let body = (read-root $f)
    for n in ($body | parse --regex '<span class="step-node"(?<attrs>[^>]*)>') {
      if ($n.attrs =~ '--icon-color:\s*var\(--data-') {
        print $"($f): a .step-node takes --icon-color from the --data-* ramp, which CONTRACT.md section 2 bans"
        $ok = false
      }
    }
  }

  if $ok { print $"CONTRACT pointers resolve \(($pointers | length) search strings, ($bullets | length) requirements)." }
  $ok
}

# The CI entry point for the function above. contract-check.yml runs this as its own
# step, so the gate holds a merge rather than only a local run.
def "main contract-markup" [] {
  if not (contract-markup-ok) { exit 1 }
}

# The CI entry point for the release table. contract-check.yml checks out full history
# so `git tag` can answer it, and runs this as its own step.
def "main release-table" [] {
  if not (release-table-ok) { exit 1 }
}

# GitHub's heading id: lowercase, punctuation dropped, spaces to hyphens. Derived from the
# file rather than trusted, which is the point: a heading renamed in NOTES.md has to fail
# the link that named it, and a stored id list would be a second thing to keep in step.
def md-slugs [body: string] {
  $body | lines | where {|l| $l =~ '^#{1,6} ' } | each {|l|
    $l | str trim | str replace --regex '^#+\s+' '' | str lowercase
      | str replace --all --regex '[^\p{L}\p{N} _-]' '' | str replace --all ' ' '-'
  }
}

# A link of the form `[text](NOTES.md#a-heading)` is a promise that the heading exists, and
# the heading set changes on every prose edit. Nothing checked it, so backlog.md pointed at
# `NOTES.md#the-backlog-this-closed` for every release after a NOTES rewrite removed that
# section, and read as authoritative the whole time. Only the markdown this repo tracks is
# in scope: a consumer's own docs are not here to check, and a link out to another site is
# not this repo's to keep alive.
#
# It resolves the target against the linking file's own directory, so `../../NOTES.md` from
# themes/rider/ is the same file as `NOTES.md` from the root. A fragment-only link is checked
# against its own file.
def markdown-links-ok [] {
  mut ok = true
  let files = (^git -C $ROOT ls-files '*.md' | lines)
  if ($files | length) < 15 {
    print $"only ($files | length) tracked markdown files, refusing to pass vacuously"
    return false
  }
  # Read each tracked file once: the heading pass and the link pass both need the same
  # text, and the earlier form opened every markdown file twice.
  let contents = ($files | reduce --fold {} {|f, acc|
    $acc | insert $f (open --raw ($ROOT | path join $f))
  })
  let slugs = ($files | reduce --fold {} {|f, acc|
    $acc | insert ($ROOT | path join $f | path relative-to $ROOT) (md-slugs ($contents | get $f))
  })
  let links = ($files | each {|f|
    let dir = ($ROOT | path join $f | path dirname)
    ($contents | get $f)
      # Inline code is stripped first, because a link inside backticks is an example and not
      # a link. Without this the gate fails on the paragraph that documents it, which is a
      # poor way to learn that it works.
      | str replace --all --regex '`[^`]*`' ''
      # The file group is optional, so a fragment-only link is a link too. `://` is filtered
      # out rather than excluded in the pattern: a URL happens to end in `.md` rarely enough
      # that the pattern is the cheaper half, and a match there would fail loudly.
      | parse --regex '\]\((?<file>[\w./-]+\.md)?#(?<anchor>[\w-]+)\)'
      | where {|m| not (($m.file | default '') | str contains '://') }
      | each {|m| {from: $f, file: $m.file, anchor: $m.anchor, dir: $dir} }
  } | flatten)
  if ($links | length) < 30 {
    print $"found only ($links | length) intramarkdown anchor links, refusing to pass vacuously"
    $ok = false
  }
  # `path expand` resolves symlinks, so a checkout under /tmp makes the expanded target
  # live under /private/tmp while ROOT keeps the /tmp spelling, and the gate aborts with
  # "not a parent of the input path". Resolve ROOT once and compare against that.
  let root = ($ROOT | path expand)
  for l in $links {
    let target = ((if $l.file == null { $ROOT | path join $l.from } else { $l.dir | path join $l.file }) | path expand)
    let want = ($target | path relative-to $root)
    if not ($target | path exists) {
      print $"LINK: ($l.from) points at ($l.file), which does not exist"
      $ok = false
    } else if not (($slugs | get -o $want | default []) | any {|s| $s == $l.anchor }) {
      print $"LINK: ($l.from) points at `($want)#($l.anchor)`, and ($want) has no heading with that id"
      $ok = false
    }
  }
  if $ok { print $"Markdown anchors resolve \(($links | length) links across ($files | length) files)." }
  $ok
}

# The CI entry point, same shape as `main contract-markup`: this holds a merge only if
# contract-check.yml runs it as its own step, so the two move together.
def "main markdown-links" [] {
  if not (markdown-links-ok) { exit 1 }
}

# A :hover rule outside the guarded block applies on tap and sticks on touch (NOTES.md,
# Interaction states). The block is one run from its opener to the next four-space close.
def hover-guard-ok [] {
  let css = (read-root tufte-dracula.css | lines | enumerate)
  let opener = ($css | where {|r| $r.item =~ '@media \(hover: hover\) \{'})
  if ($opener | is-empty) {
    print "tufte-dracula.css has no `@media (hover: hover) {` block."
    return false
  }
  let first = ($opener | first | get index)
  let last = ($css | skip $first | where {|r| $r.item == "    }"} | first | get index)
  let loose = ($css | where {|r| ($r.item | str contains ":hover") and ($r.index < $first or $r.index > $last)})
  if ($loose | is-not-empty) {
    $loose | each {|r| print $"HOVER: tufte-dracula.css line ($r.index + 1) is outside @media \(hover: hover\)" }
    return false
  }
  print "Every :hover rule sits inside @media (hover: hover)."
  true
}

def "main hover-guard" [] {
  if not (hover-guard-ok) { exit 1 }
}

# Every dependency that loads from a CDN, and the package each one is. AGENTS.md pins each to
# an exact version, never a range, and a bump that leaves one behind or loosens it is the
# drift this keeps visible. Add a package here when an inlined file starts loading one.
const CDN_FILES = [tufte-dracula.css mermaid.js filter.js highlight.js]
const CDN_PACKAGES = [@mermaid-js/mermaid-max @highlightjs/cdn-assets @fontsource-variable/source-serif-4 @fontsource-variable/jetbrains-mono]

def cdn-pins-ok [] {
  mut ok = true
  let urls = ($CDN_FILES | each {|f|
    read-root $f | parse --regex r#'(?<url>https://cdn\.jsdelivr\.net/npm/[^\s'")]+)'# | get url
      | each {|u| {file: $f, url: $u} }
  } | flatten)
  for u in $urls {
    if not ($u.url =~ '/npm/(@[\w-]+/)?[\w.-]+@\d+\.\d+\.\d+/') {
      print $"PIN: ($u.file) loads ($u.url), which is not pinned to an exact MAJOR.MINOR.PATCH"
      $ok = false
    }
  }
  for pkg in $CDN_PACKAGES {
    if not ($urls | any {|u| $u.url | str contains $"/npm/($pkg)@" }) {
      print $"PIN: no inlined file loads ($pkg), so its pin is not tracked. Update CDN_PACKAGES in scripts/maintain.nu."
      $ok = false
    }
  }
  if $ok { print $"CDN pins are exact \(($urls | length) URLs, ($CDN_PACKAGES | length) packages)." }
  $ok
}

def "main cdn-pins" [] {
  if not (cdn-pins-ok) { exit 1 }
}

# A comment in an inlined payload is copied into every page every consumer renders.
# Two CSS comments are load-bearing and machine-read: the version on line 2, and the
# `/* was #rrggbb */` note that palette-check.py checks. Everything else fails.
const CSS_COMMENT_ALLOWED = '^.*/\* was #[0-9a-fA-F]{6} \*/.*$'

def comments-guard-ok [] {
  mut ok = true
  let css = (read-root tufte-dracula.css | lines | enumerate)
  let bad_css = ($css | where {|r|
    ($r.item | str contains '/*') and ($r.index != 1) and not ($r.item =~ $CSS_COMMENT_ALLOWED)
  })
  for r in $bad_css {
    print $"COMMENT: tufte-dracula.css line ($r.index + 1) carries a comment. Only line 2 and a `/* was #rrggbb */` note are read by a machine."
    $ok = false
  }
  for f in [mermaid.js filter.js highlight.js] {
    let hits = (read-root $f | lines | enumerate | where {|r|
      ($r.item | str contains '/*') or ($r.item =~ '(^|[^:])//')
    })
    for r in $hits {
      print $"COMMENT: ($f) line ($r.index + 1) carries a comment, and it is inlined verbatim."
      $ok = false
    }
  }
  if $ok { print "No comments in inlined payload files." }
  $ok
}

def "main comments-guard" [] {
  if not (comments-guard-ok) { exit 1 }
}

# AGENTS.md is the only instruction file. Claude Code skips AGENTS.md altogether when a
# CLAUDE.md sits beside it, and a cursor rules file is a second contract nobody updates.
def instruction-files-ok [] {
  let tracked = (^git -C $ROOT ls-files --cached --others --exclude-standard | lines)
  let agents = ($tracked | where {|f| ($f | path basename) == "AGENTS.md" })
  let others = ($tracked | where {|f| (($f | path basename) == "CLAUDE.md") or (($f | path basename) == ".cursorrules") or ($f =~ '(^|/)\.cursor/rules/') })
  mut ok = true
  if ($agents | length) != 1 {
    print $"INSTRUCTION: expected exactly one AGENTS.md, found ($agents | length): ($agents | str join ', ')"
    $ok = false
  }
  for f in $others {
    print $"INSTRUCTION: ($f) is a second instruction file. AGENTS.md is the contract."
    $ok = false
  }
  if $ok { print "One instruction file only (AGENTS.md)." }
  $ok
}

def "main instruction-files" [] {
  if not (instruction-files-ok) { exit 1 }
}

# The no-email rule covers commit messages as well as files. It scans the commits a
# branch adds to main, so it never re-opens history that already shipped.
def commit-emails-ok [base: string] {
  let range = if ($base | is-empty) { "origin/main..HEAD" } else { $"($base)..HEAD" }
  let log = (^git -C $ROOT log --format='%h%x09%B' $range | complete)
  if $log.exit_code != 0 {
    print $"EMAIL: cannot read ($range), so commit messages were not scanned."
    return false
  }
  let hits = ($log.stdout | lines | where {|l| $l =~ '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' })
  if ($hits | is-not-empty) {
    $hits | each {|l| print $"EMAIL: a commit message carries an email address: ($l)" }
    return false
  }
  print $"No email address in ($range | split row '..' | first)..HEAD commit messages."
  true
}

def "main commit-emails" [base?: string] {
  if not (commit-emails-ok ($base | default "")) { exit 1 }
}

# Mirrors .github/workflows/contract-check.yml locally, step for step: the payload
# files exist, the wrapper is one line at each end, mermaid.js agrees with
# mermaid-palette.json key by key, the hex projections still match the oklch
# source, every palette holds its contrast floor, exactly one <style> and three
# <script> per fixture, each appearance mode paints its own surface, generated
# files match the current CSS/JS, no inlined payload carries a comment, AGENTS.md is
# the only instruction file, and no commit message adds an email address.
#
# "Step for step" is the whole point of the verb: a local pass that CI would fail
# is worse than no local check, because it is trusted. Add a step here whenever
# contract-check.yml gains one.
def "main check" [] {
  mut ok = true

  for f in ([tufte-dracula.css mermaid.js filter.js highlight.js mermaid-palette.json tokens.css scripts/build-sample.nu README.md CONTRACT.md AGENTS.md NOTES.md .github/season-probe.py] ++ $FIXTURES) {
    if not ($ROOT | path join $f | path exists) {
      print $"MISSING: ($f)"
      $ok = false
    }
  }

  # Wrapper must stay one line at each end, because consumers slice the bare body with
  # `sed '1d;$d'` and that is a promise, not an accident.
  let css_lines = (read-root tufte-dracula.css | str trim --right | lines)
  if ($css_lines | first) != "  <style>" { print "tufte-dracula.css line 1 must be exactly '  <style>'"; $ok = false }
  if ($css_lines | last) != "  </style>" { print "tufte-dracula.css last line must be exactly '  </style>'"; $ok = false }

  let palette = (^python3 ($ROOT | path join ".github/palette-check.py") | complete)
  print ($palette.stdout | str trim)
  if $palette.exit_code != 0 {
    # stderr carries the parse-guard message and any traceback; `complete` swallows
    # it, so an unprinted stderr means "failed for no stated reason".
    print ($palette.stderr | str trim)
    $ok = false
  }

  # mermaid.js is inlined verbatim, so it carries its own hex and can drift from
  # the palette that documents it. palette-check.py only asks whether a hex is *a*
  # palette colour; it cannot see that a key points at the wrong one. That pairing
  # gate lived only in CI, which meant a themeVariable set to some other palette
  # colour passed here and failed on the push.
  let palette_json = (open ($ROOT | path join "mermaid-palette.json"))
  let js = (read-root mermaid.js)
  let dump = (^python3 ($ROOT | path join ".github/palette-check.py") --dump | complete)
  if $dump.exit_code != 0 {
    print ($dump.stderr | str trim)
    $ok = false
  }
  for section in ($dump.stdout | from json | columns | each {|mode| palette-section $mode }) {
    let entries = ($palette_json | get $section | transpose key entry | where key != "_comment")
    if ($entries | length) < 20 {
      print $"mermaid-palette.json .($section) has only ($entries | length) keys, refusing to pass vacuously"
      $ok = false
    }
    for e in $entries {
      if not ($js =~ $"($e.key):\\s*'($e.entry.hex)'") {
        print $"DRIFT: mermaid.js ($section) ($e.key) is not '($e.entry.hex)' \(mermaid-palette.json)"
        $ok = false
      }
    }
  }
  if not ($js =~ "theme: 'base'") { print "mermaid.js must use theme:'base', not 'dark'"; $ok = false }
  if not ($js =~ "htmlLabels: true") { print "mermaid.js must set htmlLabels: true for the v13 HTML labels plugin"; $ok = false }
  if ($js =~ "look:") { print "mermaid.js must not pass look:; Mermaid 13 removed it"; $ok = false }

  # Count occurrences, not matching lines. `grep -c` reports lines, so a second
  # block opened on a line that already has one reads as 1 and passes.
  for f in $FIXTURES {
    let body = (read-root $f)
    let styles = (($body | split row "<style" | length) - 1)
    let scripts = (($body | split row "<script" | length) - 1)
    if $styles != 1 { print $"($f): expected 1 <style>, found ($styles)"; $ok = false }
    # The dark fixtures carry the three payload scripts plus the seasonal head snippet
    # (CONTRACT.md section 1). The previews are generated without it: a light page is never
    # seasonal and a seasonal preview forces the attribute in markup.
    let want = (if ($f in $DARK_FIXTURES) { 4 } else { 3 })
    if $scripts != $want { print $"($f): expected ($want) <script> blocks, found ($scripts)"; $ok = false }
  }

  if not (contract-markup-ok) { $ok = false }
  if not (release-table-ok) { $ok = false }

  # Documentation is part of the payload here: CONTRACT.md is what a consumer's generator
  # is written against, and it is read through the same anchors an agent follows. A dead
  # one sends the reader to the top of a file instead of the paragraph that answers the
  # question, and looks the same as a working link.
  if not (markdown-links-ok) { $ok = false }

  # samples/light*.html are the dark pages with the light condition forced on and the
  # contrast condition forced off. If the stylesheet renames either one,
  # `str replace` no-ops and the preview ships the default palette while still
  # regenerating cleanly, so Pages would serve a dark page called light. The
  # generator raises on that, and this asserts the same property on the committed
  # file, which is what a hand-edit would get past the generator. It matters more now
  # that the filename says `light` instead of `preview-`: nothing but this check and
  # the in-page banner distinguishes it from its dark twin in the same folder.
  for f in $LIGHT_FIXTURES {
    let body = (read-root $f)
    if not ($body =~ '@media all \{') { print $"($f): no forced `@media all {`: the light palette is not on"; $ok = false }
    if not ($body =~ '@media not all \{') { print $"($f): no `@media not all {`: the contrast block is still live"; $ok = false }
    if ($body | str replace --all --regex '(?s)<p>This page forces.*?</p>' '') =~ 'prefers-color-scheme' {
      print $"($f): a prefers-color-scheme condition survived the rewrite"
      $ok = false
    }
  }

  # The season previews force the season in markup (data-season on <html>) and rewrite the
  # season conditions to `@media screen`, so the date and the contrast setting stop mattering.
  # Both carry that attribute and a dead contrast block. Only the light one turns the plain
  # light block on. A rename in the stylesheet makes the generator's rewrite a no-op, and then
  # Pages would serve the default palette under a season name.
  for f in $SEASON_PREVIEWS {
    let body = (read-root $f)
    let base = ($f | path basename)
    let season = ($base | str replace --regex '-(dark|light)\.html$' '')
    let light = ($base | str ends-with "-light.html")
    if not ($body =~ $"<html lang=\"en\" data-season=\"($season)\">") { print $"($f): no data-season=\"($season)\" on <html>"; $ok = false }
    if not ($body =~ '@media screen \{') { print $"($f): no forced `@media screen {`: the season block is not on"; $ok = false }
    if not ($body =~ '@media not all \{') { print $"($f): no `@media not all {`: the contrast block is still live"; $ok = false }
    if $light and not ($body =~ '@media all \{') {
      print $"($f): no forced `@media all {`: the light palette is not on"
      $ok = false
    }
    if ($body | str replace --all --regex '(?s)<p>This page forces.*?</p>' '') =~ 'prefers-color-scheme' {
      print $"($f): a prefers-color-scheme condition survived the rewrite"
      $ok = false
    }
  }

  # Light and high-contrast mode are media queries, so nothing else here proves they
  # reach the page. No outdir argument: render-modes.py then writes its scratch HTML
  # and PNGs to a temp dir of its own, so a local check cannot leave anything in the
  # tree. CI passes `mode-renders` because it uploads the images as an artifact.
  let modes = (^python3 ($ROOT | path join ".github/render-modes.py") | complete)
  print ($modes.stdout | str trim)
  if $modes.exit_code != 0 {
    print ($modes.stderr | str trim)
    $ok = false
  }

  # The only check that runs the payload instead of reading it. Everything above
  # counts blocks, compares bytes and measures colors, and none of that asks whether
  # an inlined handler attaches to anything: `samples/dark.html` shipped an inert
  # filter box for six releases, and a click on a diagram opened nothing for several
  # more. script-probe.py drives both scripts in the real fixture and asserts what a
  # reader would see. It skips its mermaid half loudly when the pinned CDN is
  # unreachable, rather than passing quietly.
  let probe = (^python3 ($ROOT | path join ".github/script-probe.py") | complete)
  for warning in ($probe.stdout | lines | where {|l| $l | str starts-with "SKIP:" }) {
    print $warning
  }
  print ($probe.stdout | lines | last 1 | str join)
  if $probe.exit_code != 0 {
    print ($probe.stdout | lines | where {|l| $l | str starts-with "BINDING" } | str join "\n")
    print ($probe.stderr | str trim)
    $ok = false
  }

  # The seasonal head snippet picks the days. season-probe.py runs the verbatim snippet in
  # headless Chrome against a mocked Date at the window edges, in three time zones, so an
  # off-by-one bound or a UTC getter fails here and not on the first of November.
  let season = (^python3 ($ROOT | path join ".github/season-probe.py") | complete)
  for warning in ($season.stdout | lines | where {|l| $l | str starts-with "SKIP:" }) {
    print $warning
  }
  print ($season.stdout | lines | last 1 | str join)
  if $season.exit_code != 0 {
    print ($season.stdout | lines | where {|l| $l | str starts-with "SEASON" } | str join "\n")
    print ($season.stderr | str trim)
    $ok = false
  }

  # Regeneration must be a no-op. Compare bytes across the regen rather than ask
  # git: build-sample.nu git-adds what it writes, so `git diff` is always empty
  # (the gate never fires), and `git diff HEAD` would flag work-in-progress edits
  # that are legitimately uncommitted. CI, with a clean tree, uses `git diff HEAD`.
  let generated = ($FIXTURES ++ [tokens.css])
  let before = ($generated | each {|f| read-root $f })
  nu ($SCRIPTS | path join "build-sample.nu")
  let after = ($generated | each {|f| read-root $f })
  let stale = ($generated | enumerate
    | where {|e| ($before | get $e.index) != ($after | get $e.index) }
    | get item)
  if ($stale | is-not-empty) {
    print $"STALE: regen rewrote ($stale | str join ', '). Commit the result."
    $ok = false
  } else {
    print "Generated files fresh."
  }

  # themes/ is generated too, from the same :root palette. A stale theme is worse
  # than a stale fixture: `release` attaches the Rider jar to the tag, so drift
  # here ships to whoever installs it. The jar is tracked and covered by this
  # gate. create-themes.nu freezes the zip's entry timestamps precisely so its
  # bytes can be compared rather than assumed.
  let themes = (^nu ($SCRIPTS | path join "create-themes.nu") --check | complete)
  print ($themes.stdout | str trim)
  if $themes.exit_code != 0 { $ok = false }

  # AGENTS.md bans the em-dash and the en-dash outright. A prose rule with no gate
  # decays, and this one governs a repo where most edits arrive from an agent that
  # reaches for the character by default. `git ls-files` rather than a glob, so the
  # scan covers exactly what ships and never a scratch file. rg exits 1 on no match,
  # which is the passing case, so the exit code is read rather than trusted.
  let dashes = (dash-files)
  if ($dashes | is-not-empty) {
    $dashes | each {|d| print $"DASH: ($d.file) carries ($d.count) em-dash or en-dash line\(s\)" }
    print "AGENTS.md bans both. Use a period, comma, colon, parentheses or a plain hyphen."
    $ok = false
  } else {
    print "No em-dash or en-dash."
  }

  if not (hover-guard-ok) { $ok = false }
  if not (cdn-pins-ok) { $ok = false }
  if not (comments-guard-ok) { $ok = false }
  if not (instruction-files-ok) { $ok = false }
  if not (commit-emails-ok "") { $ok = false }

  if $ok {
    print "Contract OK."
  } else {
    exit 1
  }
}

# Bump the template version in the two files that are hand-written: the
# tufte-dracula.css header comment and README's two current-version stamps. Then
# regenerate, which carries the new version into tokens.css and both fixtures.
#
# Each stamp is rewritten through its own anchored pattern. A blanket
# `str replace --all v<current> v<new>` was the original implementation, and it
# corrupted documentation history on every release: prose that says a feature
# landed "as of v1.21.0" is a historical claim, not a stamp, and the blanket
# replace walked all of those forward one version at a time. v1.22.0 shipped with
# five such claims reattributed to a release that had not happened. CONTRACT.md's
# per-version delta table is the same shape of data and would rot the same way.
#
# STAMPS is therefore the whole contract: a stamp is a place that names the
# CURRENT version, and nothing else in these files may be touched. Every pattern
# must match, or the bump fails, because a silent no-op leaves the tree claiming the old
# version while the release process believes it was stamped.
const STAMPS = [
  [file pattern template]; # pattern is a regex; template takes {v}
  [tufte-dracula.css '/\* Dracula-Tufte \(muted\) v[\d.]+ \*/' '/* Dracula-Tufte (muted) v{v} */']
  [README.md '\(template v[\d.]+, oklch palette\)' '(template v{v}, oklch palette)']
  [README.md 'is \*\*`v[\d.]+`\*\*' 'is **`v{v}`**']
]

def "main bump" [version: string] {
  # Refuse before stamping, not after. A release stamps four files, rebuilds the
  # fixtures, the themes and the plugin zip, so a dash caught at `check` time means
  # unwinding all of it. AGENTS.md bans the character; this is the point in the flow
  # where it is cheapest to enforce. Patterns are `\u{...}` escapes because this file
  # is tracked and a literal one would trip the gate it implements.
  require-semver $version
  let dashes = (dash-files | get file)
  if ($dashes | is-not-empty) {
    error make { msg: $"bump refuses: ($dashes | str join ', ') carry an em-dash or en-dash, which AGENTS.md bans. Fix them, then bump." }
  }

  let current = (stamped-version)
  print $"Bumping v($current) -> v($version)"

  for stamp in $STAMPS {
    let path = ($ROOT | path join $stamp.file)
    let before = (open --raw $path)
    let after = ($before | str replace --all --regex $stamp.pattern ($stamp.template | str replace "{v}" $version))
    if $after == $before {
      error make { msg: $"bump found no match for ($stamp.pattern) in ($stamp.file): stamp moved or already current, and a silent no-op would ship the wrong version" }
    }
    $after | save -f $path
    print $"  stamped ($stamp.file)"
  }

  nu ($SCRIPTS | path join "build-sample.nu")
  # The plugin zip's filename carries the version and META-INF/plugin.xml reads it
  # off the stylesheet header, which is what just changed, so this writes a new
  # artefact and leaves the old one behind. Deleting it is the point: a stale
  # dracula-tufte-rider-<old>.zip in the tree is installable, and nothing
  # regenerates or checks it.
  #
  # Globs .jar as well, to sweep up the bare-jar artefact this repo shipped
  # through v1.18.0. That shape loads when copied into plugins/ by hand but
  # Install Plugin from Disk refuses it, so leaving one behind hands someone the
  # exact file that already failed.
  let old = (glob ($ROOT | path join "themes" "rider" "dist" "dracula-tufte-rider-*.{jar,zip}"))
  if ($old | is-not-empty) { rm --force ...$old }
  # Same reasoning, same shape, for the VS Code .vsix: a stale one is installable
  # and nothing regenerates or checks it once its own version has moved on.
  let old_vsix = (glob ($ROOT | path join "themes" "vscode" "dist" "dracula-tufte-vscode-*.vsix"))
  if ($old_vsix | is-not-empty) { rm --force ...$old_vsix }
  nu ($SCRIPTS | path join "create-themes.nu")
  print $"Bumped. Review the diff, then:"
  print $"  git add -A && git commit -m 'feat: v($version) - <summary>'"
  print $"  nu maintain.nu release ($version)"
}

# Tag a release only after CI has gone green on the exact commit being tagged.
#
# This verb does NOT push. `main` requires the `contract` status check, and a
# required check can only be satisfied by a pull request, because the check runs after
# a push, so a direct push to main can never have satisfied it and is recorded
# as `Bypassed rule violations`. The work lands through a PR; this runs once it
# has, confirms the check really is green on what merged, and tags that.
#
# ponytail: polls the check-runs API rather than adding a release workflow.
# The gate belongs where a human or an agent tags, not in another YAML file.
#
# Only REQUIRED_CHECKS decide. GitHub attaches a check run to a commit for every
# workflow that fires, including ones it generates itself. pages-build-deployment
# contributes build/deploy/report-build-status. Those say nothing about the payload,
# and gating on "every check green" meant a stalled Pages deploy could block, or
# permanently refuse, a tag whose contract CI had already verified in 14 seconds.
# Keep this list in step with the required checks on `main`.
const REQUIRED_CHECKS = [contract]

# The row shape `gh api` returns for one check run. Declared once because the three
# predicates below and the poll loop in `release` all pass the same list, and a typo in a
# column name is otherwise a silent `null` rather than a signature error.
type Check = record<name: string, status: string, conclusion: string>

# Split out of the poll loop so `main selftest` can drive it with the check shapes
# GitHub actually produces, including the two that got this wrong. Waiting on the
# live API to exercise a gate is how the Pages bug survived in the first place.
#
# Per name, not by row count: a re-run, or two workflows sharing a job name, can
# put more than one run under one name, and counting rows against REQUIRED_CHECKS
# would then never match and would time out on a green commit.
def check-ready [checks: list<Check>] {
  $REQUIRED_CHECKS | all {|n|
    let runs = ($checks | where name == $n)
    ($runs | is-not-empty) and ($runs | all {|c| $c.status == "completed" })
  }
}

def check-failures [checks: list<Check>] {
  $checks | where {|c| $c.name in $REQUIRED_CHECKS and $c.conclusion != "success" }
}

def check-missing [checks: list<Check>] {
  $REQUIRED_CHECKS | where {|n| not ($checks | any {|c| $c.name == $n }) }
}

def "main release" [version: string] {
  require-semver $version
  let tag = $"v($version)"
  # Every git call is pinned to $ROOT and gh to the slug read from its origin.
  # Bare `git` and gh's {owner}/{repo} both resolve against the cwd, so running
  # this script by absolute path from inside another repo would read that repo's
  # HEAD and push a tag there, while validating this one's version stamp.
  let sha = (^git -C $ROOT rev-parse HEAD | str trim)
  let slug = (^git -C $ROOT remote get-url origin | str trim
    | parse --regex '[:/](?<owner>[^/:]+)/(?<repo>[^/]+?)(?:\.git)?$'
    | get 0 | $"($in.owner)/($in.repo)")

  if (^git -C $ROOT status --porcelain | str trim) != "" {
    print "Working tree is dirty. Commit or stash before releasing."
    exit 1
  }
  # The commit must already be what origin/main points at. That is what proves
  # it arrived through the PR gate rather than around it, and it stops a tag
  # ever naming a commit no one else can fetch.
  ^git -C $ROOT fetch --quiet origin main
  let remote = (^git -C $ROOT rev-parse origin/main | str trim)
  if $sha != $remote {
    print $"HEAD ($sha | str substring 0..7) is not origin/main ($remote | str substring 0..7)."
    print "  Land the change through a pull request first, then pull and re-run."
    exit 1
  }
  # The tag has to name what the stylesheet says it is, or consumers pin a
  # version that disagrees with the payload they inline.
  let stamped = (stamped-version)
  if $stamped != $version {
    print $"tufte-dracula.css is stamped v($stamped), not v($version)."
    print $"  Run `nu maintain.nu bump ($version)` and commit first."
    exit 1
  }
  if (^git -C $ROOT tag --list $tag | str trim) != "" {
    print $"($tag) already exists locally. Delete it or pick the next version."
    exit 1
  }
  # Checked before the poll, not after the tag: this verb builds the Rider jar
  # from the theme files on disk and attaches it to the release. Stale files
  # here would ship a jar that disagrees with the tag, and regenerating after
  # the clean-tree check would dirty the tree behind our own gate.
  let themes = (^nu ($SCRIPTS | path join "create-themes.nu") --check | complete)
  if $themes.exit_code != 0 {
    print ($themes.stdout | str trim)
    print "  Run `nu create-themes.nu` and commit the result first."
    exit 1
  }

  print $"Waiting for ($REQUIRED_CHECKS | str join ', ') on ($sha) in ($slug)…"
  mut checks = []
  mut waited = 0
  loop {
    let raw = (^gh api $"repos/($slug)/commits/($sha)/check-runs"
      --jq '.check_runs[] | [.name, .status, (.conclusion // "pending")] | @tsv' | complete)
    if $raw.exit_code != 0 {
      print $"gh api failed: ($raw.stderr | str trim)"
      exit 1
    }
    $checks = ($raw.stdout | str trim | lines | where {|l| $l != "" }
      | each {|l|
          let f = ($l | split row "\t")
          {name: $f.0, status: $f.1, conclusion: $f.2}
        })

    # Absent is not passing. A required check that never appeared means a commit CI
    # never saw, which is exactly the thing this verb exists to refuse to tag, so
    # wait for every name in REQUIRED_CHECKS to be present *and* completed.
    if (check-ready $checks) { break }
    if $waited >= 600 {
      let missing = (check-missing $checks)
      if ($missing | is-not-empty) {
        print $"No ($missing | str join ', ') check run ever appeared for ($sha) after 600s. Not tagging."
      } else {
        print $"($REQUIRED_CHECKS | str join ', ') still running after 600s. Not tagging."
      }
      exit 1
    }
    sleep 10sec
    $waited = $waited + 10
  }

  for c in $checks {
    let note = if $c.name in $REQUIRED_CHECKS { "" } else { " (advisory)" }
    print $"  ($c.name): ($c.conclusion)($note)"
  }
  let failed = (check-failures $checks)
  if ($failed | is-not-empty) {
    print $"NOT TAGGING: ($failed | length) required check\(s\) did not pass on ($sha)."
    exit 1
  }

  # Annotated, never lightweight: a lightweight tag is just a second name for a
  # commit, with no tagger, no date and nothing `git tag -v` can even look at.
  let subject = (^git -C $ROOT log -1 --pretty=%s | str trim)
  ^git -C $ROOT tag -a $tag -m $"($tag): ($subject)"
  # A failed push used to still print "Tagged … verified green", leaving a tag that
  # exists only on this machine while the message says consumers can pin it.
  let pushed = (^git -C $ROOT push origin $tag | complete)
  if $pushed.exit_code != 0 {
    print $"($tag) was created locally but the push failed:"
    print ($pushed.stderr | str trim)
    print $"  Nothing is released yet. Fix the remote, then: git push origin ($tag)"
    exit 1
  }
  print $"Tagged ($tag) on ($sha), verified green."
  publish-plugin $tag $slug $version
}

# The Rider theme and the VS Code theme are the two artefacts that most benefit
# from a packaged asset. Rider cannot load a UI theme without a plugin at all;
# VS Code can load this one unpacked from the source tree, but `code
# --install-extension`, drag-and-drop, and a second machine that just wants the
# theme all want a `.vsix`, not a folder. `create-themes.nu` packages both, and
# attaching them to the release is what makes a tag something a person can
# install rather than something they have to build.
#
# The other editor themes go up as one themes zip alongside them. They are plain
# files in the tree, so GitHub's own source zip already carries them, but only
# for someone willing to download the whole template and find themes/. An asset
# named for the job is what a person on a second machine actually wants, and
# v1.17.0 shipped with neither: the tag landed on a commit before themes/ existed
# and no release was ever cut, so there was nothing to download at all.
#
# Runs after the tag is pushed, on purpose: the tag is the gated claim, and a
# failed upload must not be able to un-say it. If this half fails the tag stands
# and the retry is one command.
def publish-plugin [tag: string, slug: string, version: string] {
  nu ($SCRIPTS | path join "create-themes.nu")
  let plugin = ($ROOT | path join "themes" "rider" "dist" $"dracula-tufte-rider-($version).zip")
  if not ($plugin | path exists) {
    print $"create-themes.nu produced no ($plugin | path basename). ($tag) is tagged with no plugin attached."
    exit 1
  }
  let vsix = ($ROOT | path join "themes" "vscode" "dist" $"dracula-tufte-vscode-($version).vsix")
  if not ($vsix | path exists) {
    print $"create-themes.nu produced no ($vsix | path basename). ($tag) is tagged with no vsix attached."
    exit 1
  }
  let themes = (theme-bundle $version)

  let rel = (^gh release create $tag --repo $slug --title $tag --generate-notes $plugin $vsix $themes | complete)
  if $rel.exit_code != 0 {
    print $"($tag) is tagged and pushed, but publishing the release failed:"
    print ($rel.stderr | str trim)
    print $"  The tag stands. Retry with:"
    print $"  gh release create ($tag) --repo ($slug) --title ($tag) --generate-notes ($plugin) ($vsix) ($themes)"
    exit 1
  }
  print $"Released ($tag) with ($plugin | path basename), ($vsix | path basename) and ($themes | path basename) attached."
}

# Zip the editor themes for the release. The exclusions are the whole content
# decision:
#   - dist/*: the jar and the vsix are each their own asset, and either one
#     nested inside a zip is a thing people install by mistake.
#   - *.in: the generation templates. They carry `{{token}}` placeholders, so a
#     consumer who installs one gets a theme with literal braces for colours.
#   - .DS_Store: gitignored, so git never sees it, but zip walks the real disk.
# Written to dist/, which .gitignore covers for *.zip, so this leaves no
# untracked artefact behind to go stale.
def theme-bundle [version: string]: nothing -> path {
  let out = ($ROOT | path join "themes" "rider" "dist" $"dracula-tufte-themes-($version).zip")
  rm --force $out
  cd $ROOT
  let z = (^zip -q -r -X $out LICENSE themes -x 'themes/rider/dist/*' 'themes/vscode/dist/*' '*.in' '*.DS_Store' | complete)
  if $z.exit_code != 0 or (not ($out | path exists)) {
    print $"zip failed building ($out | path basename): ($z.stderr | str trim)"
    exit 1
  }
  $out
}

# Drive the release gate with the check shapes GitHub really produces. No network,
# no repo state, and it exists because the gate cannot otherwise be exercised without
# waiting on a live commit, and the two cases marked below are bugs that shipped.
def "main selftest" [] {
  let cases = [
    # [label, checks, ready, missing, failures]
    ["required green, advisory still running" [[name status conclusion]; [contract completed success] [build completed success] [deploy in_progress pending]] true [] 0]
    ["required green, advisory failed"        [[name status conclusion]; [contract completed success] [deploy completed failure]] true [] 0]
    ["required failed"                        [[name status conclusion]; [contract completed failure] [deploy completed success]] true [] 1]
    ["no checks at all"                       [] false [contract] 0]
    ["required absent, others present"        [[name status conclusion]; [deploy completed success]] false [contract] 0]
    ["required still running"                 [[name status conclusion]; [contract in_progress pending]] false [] 1]
    ["required re-run, both green"            [[name status conclusion]; [contract completed success] [contract completed success]] true [] 0]
    ["required re-run, one still going"       [[name status conclusion]; [contract completed success] [contract in_progress pending]] false [] 1]
    ["required re-run, one failed"            [[name status conclusion]; [contract completed success] [contract completed failure]] true [] 1]
  ]
  mut ok = true
  for c in $cases {
    let checks = ($c.1 | default [])
    let got = {ready: (check-ready $checks), missing: (check-missing $checks), failures: (check-failures $checks | length)}
    let want = {ready: $c.2, missing: $c.3, failures: $c.4}
    if $got != $want {
      print $"FAIL ($c.0): got ($got | to nuon), want ($want | to nuon)"
      $ok = false
    }
  }
  if $ok {
    print $"Release gate OK \(($cases | length) cases)."
  } else {
    exit 1
  }
}

# Bump a CDN pin in one inlined file to an exact version, then regenerate the fixtures so
# the pin lands in the samples/ pages too. A pin that is not there to rewrite is an error:
# a silent no-op would leave the old version in place while the caller believes it moved.
def bump-pin [file: string, pkg: string, version: string] {
  require-semver $version
  let path = ($ROOT | path join $file)
  let before = (open --raw $path)
  let pattern = $"($pkg)@[\\d.]+"
  if not ($before =~ $pattern) {
    error make { msg: $"($file) carries no `($pkg)@<version>` pin to rewrite" }
  }
  $before | str replace --regex $pattern $"($pkg)@($version)" | save -f $path
  nu ($SCRIPTS | path join "build-sample.nu")
  print $"($file) pinned to ($pkg)@($version). Review + commit."
}

def "main mermaid" [version: string] {
  bump-pin mermaid.js @mermaid-js/mermaid-max $version
}

def "main highlight" [version: string] {
  bump-pin highlight.js @highlightjs/cdn-assets $version
}
