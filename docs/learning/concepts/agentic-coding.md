[← Back to learning index](../README.md)

# Agentic coding concepts

Notes on how this project is set up to work with an AI coding agent (Claude
Code), and the practical constraints (context window, usage limits) that
shape a long agentic session.

---

## How a project instructs its agent

Most AI coding tools read one or more files automatically at the start of a
session in a repo, giving persistent project instructions without a human
needing to repeat them each time. A common pattern across tools:

- **A tool-specific entry-point file** (e.g. `CLAUDE.md`), read
  automatically by one particular assistant. Often kept deliberately small
  - just a list of includes pointing at other files - so it acts as an
  index rather than a copy of everything.
- **A tool-agnostic entry-point file**, following an emerging cross-tool
  convention (`AGENTS.md`) that multiple AI coding assistants are
  converging on reading for project instructions, independent of which
  specific tool is pointed at the repo.
- **Topic-specific standards files** (architecture, coding style, testing,
  security, deployment, etc.), one file per topic rather than one giant
  instructions file. Keeps the top-level entry point short while still
  giving the agent full detail on any topic, pulled in on demand.
- **Reusable prompt templates** for repeated tasks (e.g. a template
  defining a standard structure for writing a decision record) - a
  documented workflow living in the repo as a file, not tribal knowledge
  someone has to remember or retype.

**Agent** is the base concept underneath all of this: a model operating in
a loop over tools (deciding what to inspect or run next, observing the
result, deciding again) rather than answering in a single one-shot
prompt/response. A "code review agent," for example, is just that loop
pointed at one job - reading a diff, grepping for related code, checking
tests - with Skills supplying the reviewing instructions/checklist and,
often, a narrower Subagent that can read/search but not edit, so it stays
in an observe-and-report role.

Related mechanisms that also show up across agentic coding tools generally,
each usually under its own tool-specific name and behavior:
- **Memory** - an agent persisting standing lessons (corrections,
  preferences) across separate sessions, stored outside the repo.
- **Skills** - packaged, invokable instruction sets for a particular kind of
  task (e.g. a code-review checklist), triggered by name or by the task
  matching what the skill describes.
- **Subagents** - the ability to delegate a self-contained chunk of work to
  a separate agent instance, useful for research or parallel work that
  would otherwise fill up the main conversation with output that doesn't
  need to stay in context.

### Claude Code specifics, as used in this project

- **`CLAUDE.md`** - Claude Code's own entry-point file, read automatically
  at the start of every session in this repo. Deliberately tiny in this
  project - just a list of `@`-includes:
  ```
  @AGENTS.md
  @ai/architecture-standards.md
  @ai/coding-standards.md
  @ai/testing-standards.md
  @ai/security-standards.md
  @ai/deployment-standards.md
  ```
  `@path` is Claude Code's include syntax - it pulls the referenced file's
  actual content into context, so `CLAUDE.md` acts as an index rather than
  a copy of everything.

- **`AGENTS.md`** - the tool-agnostic file underneath it. This project
  keeps both files rather than just one: `CLAUDE.md` is the
  Claude-Code-specific entry point, and `AGENTS.md` is the more portable
  set of instructions - if a different AI coding tool were pointed at this
  repo, `AGENTS.md` is the file it would more likely pick up on its own.

- **`ai/*.md`** (`architecture-standards.md`, `coding-standards.md`,
  `testing-standards.md`, `security-standards.md`, `deployment-standards.md`)
  - this project's detailed standards, one topic per file rather than one
  giant `AGENTS.md`. Keeps `AGENTS.md` itself short (a high-level index
  plus non-negotiables) while still giving the agent full detail on any
  given topic, included on demand via the `@`-reference.

- **`ai/prompts/*.md`** - this project's reusable prompt templates (e.g.
  `create-adr.md`).

- **Memory** - stored as plain files in a per-project folder outside the
  repo. Claude Code decides what's worth saving (a standing correction or
  preference) and writes it there; a later session reads those files back
  in automatically, no manual re-explaining needed.
- **Skills** - invoked either by name (a `/skill-name` command) or
  automatically, when the task at hand matches what a skill's own
  description says it covers.
- **Subagents** - besides a fresh-context subagent (starts knowing
  nothing about the current conversation), Claude Code also has a "fork"
  variant that inherits the full conversation so far, useful when a
  sub-task needs that context but its own tool output shouldn't clutter
  the main conversation.

## Context window and usage limits - two different constraints

These get conflated but are genuinely separate mechanisms:

**Context window** = the technical limit on how much text the model can
consider at once, measured in **tokens**:

- Roughly 3/4 of a word per token for English text, so "1M tokens" is very
  roughly ~750,000 words - several long novels' worth.
- Covers the *entire* conversation so far, not just the latest message:
  every message, every tool call, every tool result, every file read counts
  against it.
- Some models support context windows up to roughly a million tokens; many
  tools surface the remaining budget directly, e.g. a running "N tokens
  left" counter that ticks down as the conversation grows.
- Once a conversation runs long enough to approach the limit, older parts
  get **summarized/compressed automatically** rather than the session
  simply failing - the model keeps working from a condensed version of
  earlier context plus whatever's recent, rather than losing the ability
  to continue.
- **Practical impact:** anything that pushes a lot of raw text through the
  conversation - long command output, large file reads, pasted error logs
  - burns through this budget far faster than a short, focused exchange.
  A single long debugging session is a common way to hit this quickly.

**Usage limits** are a completely different thing: a subscription/plan-level
cap on overall usage over a time period (e.g. messages or hours within a
session window), governed by billing/plan terms rather than the model's
technical context capacity. A conversation could hit a usage limit while
nowhere near its context window, or vice versa - they're independent
constraints, not two names for the same thing. (Specific current numbers
for usage limits depend on your plan and change over time, so worth
checking Anthropic's own current documentation rather than treating any
number here as fixed.)

**Practical implication for how we worked this session:** long, tool-heavy
debugging (running commands, reading file contents, pasting error output)
is exactly what consumes context fastest. That's part of why routing to
docs (runbook, learning notes) rather than re-explaining things from
scratch each time, and why forking off self-contained research rather than
doing it inline, are worth doing on a long-running project like this one -
they keep the working context focused on what's actually still relevant.
