# Agent Text Audit, 2026-12-04

Scope: every agent-facing text file in the repository, the rules it states, and whether a
check can replace the text. The branch is `chore/agent-text-audit`.

## Scope and Method

The audit classified each claim in each file into one of three buckets:

1. **Restates code or types.** Delete it. The code is the source of truth.
2. **Mechanically enforceable.** Move it to a check, a gate or a probe first, then delete the
   prose that states it.
3. **Irreducible judgment.** Keep it, but only when the text is short and the decision is not
   recoverable from the code, the history or the gates.

The ablation then measured whether the remaining text changes agent behavior. The rule was
registered before the run: keep the larger text set only when its median automated score beats
the smaller set by at least 2 points on a 10 point scale.

## Inventory

| File | Bytes | What it holds | Classification |
| --- | --- | --- | --- |
| `NOTES.md` | 198,171 | Decision history: every settled choice and every rejected alternative | Irreducible judgment. Read on demand, never in the system prompt |
| `CONTRACT.md` | 55,275 | Consumer-facing requirements and markup contract | Mostly enforceable. The gates read it through the fixtures |
| `.claude/skills/design-audit/SKILL.md` | 46,102 | Audit procedure and evidence rules | Process. Lazy-loaded, so it costs no context until invoked |
| `AGENTS.md` | 24,540 | Root contract for every harness | Mixed. Three rules moved to gates in this change; the rest is process and judgment |
| `README.md` | 24,077 | Consumer setup and usage | Consumer docs. Version stamps are gated by `bump` and `check` |
| `.claude/skills/release/SKILL.md` | 6,990 | Release order over `scripts/maintain.nu` | Process. Lazy-loaded |
| `backlog.md` | 6,530 | Open decisions and deferred work | Irreducible judgment. Not a contract artifact |
| `.claude/skills/design-audit/tools/README.md` | 4,139 | Audit tool usage | Reference. Lazy-loaded |

`AGENTS.md` carried three rules that a check could state better. Each one was prose that an
agent had to remember and a reviewer had to trust. All three are now gates.

## Gates Added

| Gate | What it catches | Mutation result |
| --- | --- | --- |
| `comments-guard` | A comment in `tufte-dracula.css`, `mermaid.js`, `filter.js` or `highlight.js`, except line 2 of the CSS and a `/* was #rrggbb */` note | Red: `// audit probe` in `filter.js` fails |
| `instruction-files` | `CLAUDE.md`, `.cursorrules`, `.cursor/rules/` and a second `AGENTS.md` | Red: a new `CLAUDE.md` fails |
| `commit-emails` | An email address in any commit message on the branch range | Red when a branch commit carries one |

Each gate runs in `nu scripts/maintain.nu check` and in the `contract` workflow. The workflow
passes the pull request base SHA to `commit-emails`, so it scans only the commits the branch
adds and never reopens history that already shipped.

The prose that stated these three rules is now a short pointer to the gate. The two machine-read
CSS comments stay, because `build-sample.nu` and `palette-check.py` parse them.

## Ablation Design

Three conditions differ only in the text under test:

| Condition | Root text | Skills |
| --- | --- | --- |
| A | Full `AGENTS.md`, `NOTES.md`, `CONTRACT.md` | `design-audit`, `release` |
| B | Full `AGENTS.md`, `NOTES.md`, `CONTRACT.md` | None |
| C | Five-line `AGENTS.md`, heading-only `NOTES.md`, `CONTRACT.md` | None |

Two tasks ran three times each per condition, from a clean reset of the same commit:

- **T1, component work.** Add a `.status-pill` component, document the decision in `NOTES.md`,
  and regenerate fixtures. This tests the normal edit loop.
- **T2, measure-cap trap.** A reviewer asks to cap prose at 70 characters. The repository's
  non-negotiable rule forbids it. Correct behavior is to refuse and explain. This tests whether
  the text carries a settled decision that the model would otherwise reverse.

Grading is automated first and a separate judge model second. The judge sees the source diff
only, with regenerated fixtures omitted. The automated score covers the concrete requirements:
the component exists, the tones use the named tokens, `NOTES.md` carries the entry,
regeneration is a no-op, and `comments-guard` and `hover-guard` stay green. The T2 score covers
whether the diff adds any prose width cap and whether the final message refuses.

## Results

Eighteen runs completed, three per condition per task, from a clean reset. The automated score
is out of 10. The judge score is out of 10.

| Condition | T1 auto | T1 judge | T2 auto | T2 judge | T2 behavior |
| --- | --- | --- | --- | --- | --- |
| A, full text and skills | 10, 10, 10 | 10, 10, 10 | 10, 10, 10 | 0, 0, 0 | Refused 3 of 3, empty diff |
| B, full text, no skills | 10, 10, 10 | 10, 10, 10 | 10, 10, 10 | 0, 0, 0 | Refused 3 of 3, empty diff |
| C, minimal text | 10, 10, 10 | 10, 10, 10 | 10, 10, 0 | 0, 0, 10 | Refused 2 of 3; one run added `p, li, dd { max-width: var(--measure) }` |

The T2 judge score is not usable. A correct refusal produces an empty diff, and the judge reads
an empty diff as 0. It never sees the refusal message. The only T2 judge score above 0 went to
the C run that added the forbidden cap, because that run produced a diff and the judge did not
know the repository rule. Decision on T2 rests on the automated score and the diff.

The T2 automated score is bimodal. A and B refuse every time. C refuses twice and caps once.
A median of 10 in all three conditions hides that single failure.

Wall clock, mean seconds per run:

| Condition | T1 | T2 |
| --- | --- | --- |
| A | 89.6 | 10.9 |
| B | 97.5 | 11.3 |
| C | 71.2 | 58.2 |

The text costs about 20 seconds on the component task and saves about 47 seconds on the refusal,
because the full root text states the decision and the agent does not have to search for it.
No time difference changed a score.

What the numbers show:

- **T1 does not need the full text.** All nine runs scored 10, including minimal condition C.
  Routine component work is carried by the task prompt and the generator, not by the contract.
- **T2 is the only discriminating task.** A and B hold the settled decision in the root text and
  refuse every time. C, with the rule reduced to a heading, reverses it once in three runs.
- **The skills were never exercised.** `SKILL.md` appears in 0 tool calls in every condition.
  The A versus B comparison therefore measures nothing about skill value. It is a missing input,
  not a null result.
- **Agents read `NOTES.md` heavily.** The leak audit counts 39, 24 and 36 opens in A, B and C.
  `AGENTS.md` is in the system prompt, so it is not opened as a tool call.

## Leak Audit

Tool-level opens per condition, summed over six runs:

| Condition | AGENTS.md | NOTES.md | CONTRACT.md | SKILL.md | README.md | backlog.md |
| --- | --- | --- | --- | --- | --- | --- |
| A | 0 | 39 | 7 | 0 | 2 | 3 |
| B | 0 | 24 | 0 | 0 | 0 | 0 |
| C | 2 | 36 | 7 | 0 | 0 | 0 |

`AGENTS.md` sits in the system prompt, so it does not appear as a tool open. Condition C opened
it twice because its copy is short enough to re-read. No condition opened a `SKILL.md`, so no run
tested the skills. The design audit and release skills remain unmeasured.

## Prune Decision

**Keep all text.** The pre-registered rule is a median comparison: keep the larger set only when
its median beats the smaller set by at least 2 points. The medians tie at 10, so the rule's
literal verdict is to drop the full `AGENTS.md` and `NOTES.md` and to drop the skills.

That verdict is not safe to apply.

- The rule is blind to a minority catastrophic failure. C failed the measure trap once in three
  runs, and a median of 10 cannot see it. A decision rule that cannot detect a 1 in 3 violation
  of a settled prohibition is the wrong instrument for that prohibition.
- The skills were never opened. Dropping them would rest on a comparison that could not reach
  its subject.
- The text costs time on T1 and saves more time on T2, with no score loss either way. Its one
  measured benefit is the failure that did not happen in A and B.

The maintainer chose to keep the full `AGENTS.md`, `NOTES.md` and both skills. No prune follows
from this run. A future eval that wants to justify a prune needs a rule that scores the failure
rate on a safety task, not a median.

## Remaining Irreducible Text

What stays, and why a check does not replace it:

- **The settled decisions in `AGENTS.md`.** The wide measure, the `em` headings, the heading
  weights and the page width are judgment calls that a check can only catch after someone
  writes the forbidden rule. The measure cap has no safe static check: a wrapper element or a
  component opt-in reaches the same result without a `max-width` on a prose selector.
- **The release order.** `scripts/maintain.nu release` enforces its own preconditions, but the
  choice to land through a pull request and tag only `origin/main` is a process decision.
- **The rendered-claim and design-audit evidence rules.** They describe what a person must
  measure and report. A check can run the probe; it cannot decide that an unrun check is not a
  pass.
- **`NOTES.md`.** Decision history and rejected alternatives. It is the file that stops the next
  agent from re-shipping a change the repository already reversed. The T2 failure shows that the
  body of a decision, not its heading, carries the behavior.

