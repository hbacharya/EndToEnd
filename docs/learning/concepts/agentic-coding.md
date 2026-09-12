[← Back to learning index](../README.md)

# Agentic coding concepts

Notes on how this project is set up to work with an AI coding agent (Claude
Code), and the practical constraints (context window, usage limits) that
shape a long agentic session like the one that built
`infrastructure/terraform/environments/qa`.

---

## How the project instructs its agent: `CLAUDE.md`, `AGENTS.md`, `ai/*.md`

**`CLAUDE.md`** is Claude Code-specific: it's read automatically at the
start of every session in this repo, giving persistent project instructions
without you needing to repeat them each time. In this project it's
deliberately tiny - just a list of `@`-includes:
```
@AGENTS.md
@ai/architecture-standards.md
@ai/coding-standards.md
@ai/testing-standards.md
@ai/security-standards.md
@ai/deployment-standards.md
```
`@path` is Claude Code's include syntax - it pulls the referenced file's
actual content into context, so `CLAUDE.md` acts as an index rather than a
copy of everything.

**`AGENTS.md`** is *not* Claude-specific - it's an emerging cross-tool
convention that multiple AI coding assistants (not just Claude Code) are
converging on reading for project instructions. That's why this project has
both files rather than just one: `CLAUDE.md` is the Claude-Code-specific
entry point, and `AGENTS.md` is the more portable, tool-agnostic set of
instructions underneath it - if you ever pointed a different AI coding tool
at this repo, `AGENTS.md` is the file it would more likely pick up on its
own.

**`ai/*.md`** (`architecture-standards.md`, `coding-standards.md`,
`testing-standards.md`, `security-standards.md`, `deployment-standards.md`)
- the detailed standards live here, one topic per file, rather than as one
giant `AGENTS.md`. This keeps `AGENTS.md` itself short (a high-level index
plus non-negotiables) while still giving the agent full detail on any given
topic, included on demand via the `@`-reference rather than requiring a
human to re-explain project conventions every session.

**`ai/prompts/*.md`** - reusable prompt templates for repeated tasks (e.g.
`create-adr.md`, which defined the ADR structure used for
[`docs/adr/ADR-003-qa-golden-image-source.md`](../../adr/ADR-003-qa-golden-image-source.md)). This is a documented
*workflow* living in the repo as a file, not tribal knowledge someone has to
remember or retype.

**Related mechanisms worth knowing about, not deeply used this session:**
- **Memory** - Claude Code can persist standing lessons (corrections,
  preferences) across separate sessions, stored outside the repo. The
  "keep every tool's maintenance cadence in mind from adoption, not as an
  afterthought" principle from this session's backlog discussion is an
  example of exactly this kind of saved lesson.
- **Skills** - packaged, invokable instruction sets for a particular kind of
  task (e.g. a code-review checklist), triggered by name or by the task
  matching what the skill describes.
- **Subagents** - the ability to delegate a self-contained chunk of work to
  a separate agent instance (fresh context, or a "fork" that inherits the
  current conversation), useful for research or parallel work that would
  otherwise fill up the main conversation with output you don't need kept.

## Context window and usage limits - two different constraints

These get conflated but are genuinely separate mechanisms:

**Context window** = the technical limit on how much text the model can
consider at once, measured in **tokens** (roughly 3/4 of a word each for
English text - so "1M tokens" is very roughly ~750,000 words, several long
novels' worth). This isn't just the current message - it's the *entire*
conversation so far: every message, every tool call, every tool result,
every file read. Some Claude models support up to a 1 million token context
window. You can see this budget directly in this project's sessions - a
`<total_tokens>N tokens left</total_tokens>` marker appears and counts down
as the conversation grows; a single long debugging session with lots of
command output and file reads (like the one that diagnosed the Azure
cloud-init issue) consumes this meaningfully faster than a short
conversation would.

When a conversation runs long enough to approach this limit, older parts
get **summarized/compressed automatically** rather than the session simply
failing - the model keeps working from a condensed version of earlier
context plus whatever's recent, rather than losing the ability to continue.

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
