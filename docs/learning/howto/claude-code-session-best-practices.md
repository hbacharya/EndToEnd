[← Back to learning index](../README.md)

# How to run an effective Claude Code session

Distilled from feedback after the first real agentic session (building
`infrastructure/terraform/environments/qa`). A working checklist, not a
finished doctrine - expect this to grow/change as more sessions happen.

## Before starting something consequential
- For any choice that's expensive to reverse (a base image, a schema, a
  protocol), spend a few minutes verifying it doesn't have a hidden
  assumption *before* building on top of it - not after hours of debugging
  symptoms three layers downstream.
- If a long-running/unattended operation is about to start, check the
  environment won't interrupt itself (sleep settings, pending restarts).

## While working
- **Paste full, unedited error output**, always - not a paraphrase. This is
  the single highest-leverage habit; a summary loses the exact detail that
  usually matters.
- **Push back and ask "why" when an answer feels hand-wavy.** Don't accept
  the first explanation if it doesn't add up - asking "why not X?" has
  directly led to better decisions.
- **When something silently fails, prefer inspecting real state over
  iterating on guesses.** Reaching for direct evidence (logs, a disk
  image's actual contents, `Get-VM`) earlier shortens debugging loops that
  guessing draws out.
- **Narrate manual/out-of-band actions.** If you do something outside the
  conversation that touches the same system (stop a VM by hand, edit a
  file directly), say so - it keeps the agent's understanding of current
  state accurate instead of quietly diverging from it.
- **Set a time cap on debugging, out loud, and mean it.** "We've spent 2
  hours chasing this, let's cap it and consider a clean-slate restart" is
  better applied early in a hard bug than after it's already expensive.
- **Ask the agent to "recheck" claims that matter**, especially specifics
  like URLs, version numbers, or "this is the standard approach" - cheap to
  verify, expensive to build on top of if wrong.

## Session hygiene
- Keep one consistent (correctly elevated, correct working directory)
  terminal session for a given task rather than switching windows - saves
  round-trips diagnosing "why didn't that take effect."
- Decide upfront which categories of action need your review before the
  agent takes them (destructive/infra changes) versus which are fine to
  delegate fully (routine file edits, docs) - rather than re-deciding it ad
  hoc each time.

## Wrapping up
- Consolidate what got learned into durable artifacts before the session
  ends - runbooks, ADRs, a backlog - not just a working result. A working
  result without the "why" behind it decays into tribal knowledge fast.
- Standing preferences (not just technical standards) belong in
  `AGENTS.md`/`CLAUDE.md` so they don't need re-establishing every session.

---
*Started small on 2026-09-09 after the first agentic session - add to this
as patterns repeat across future sessions.*
