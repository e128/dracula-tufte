# Security Policy

## Supported Versions

Only the latest release receives security fixes. A fix ships in a new tagged release, never as a
backport to an older tag. Consumers pin a tag through a git submodule, so to pick up a fix, run
`git submodule update --remote external/dracula-tufte` after the release lands.

## Reporting a Vulnerability

To report a vulnerability, use
[GitHub private vulnerability reporting](https://github.com/e128/dracula-tufte/security/advisories/new).
Do not open a public issue or pull request for a security problem.

Include the affected file and release tag, the steps that reproduce the problem, and the impact you
expect. A minimal HTML page that shows the problem helps most.

## Scope

These parts of the repository are in scope:

- The inlined payload: `tufte-dracula.css`, `mermaid.js`, `filter.js`, and `highlight.js`. Every
  consumer page inlines these files, so a script injection or unsafe DOM write there reaches every
  consumer.
- The pinned CDN dependencies that the payload loads, such as Mermaid, highlight.js, and the
  webfonts.
- The published release assets: the Rider plugin zip, the VS Code vsix, and the themes zip.
- The GitHub Actions workflows and the scripts in `scripts/` that build and release them.

A vulnerability in Mermaid or another upstream project belongs with that project. If the payload
pins an affected version, report that here as well, so the pin moves.
