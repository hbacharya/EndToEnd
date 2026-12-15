[← Back to roadmap index](README.md)

# Agentic Coding Backlog

Agentic-coding practices and tools worth knowing, so "I haven't tried X" is a deliberate
choice, not a gap. Separate from [`backlog.md`](backlog.md), which tracks the Todo platform
itself. Capability-based and tool-agnostic. Pick a few items into **In Focus**, work them,
mark them done; add new ideas to the big backlog below as they come up.

**Status:** ⬜ Backlog · 🎯 In focus (listed in the section below) · ✅ Done / already in use ·
❌ Rejected (name struck through, reason in Notes)

---

## In Focus

| Item | Plan / next step | Status | Notes |
| --- | --- | --- | --- |
| Hooks | Enforce a project rule automatically, e.g. block secrets from being committed or flag Domain depending on EF Core; or after a successful build, review SAST tool issues | To do | |
| Skills | Package one repeatable task, e.g. "add an API endpoint following our layering and testing standards" | To do | |
| Plan mode & plan-first workflow | Use plan mode on the next real backlog item; note when the plan caught a wrong approach | To do | |
| Evals for skills & instructions | Define a small fixed task set with pass/fail checks; run it before and after changing `AGENTS.md` or a skill | To do | |
| Agent-friendly repo design | Check that build/test commands are one-liners, unit tests are fast, and the folder map is current in `AGENTS.md` | To do | |
| Git hygiene for agents | Write down the rules (small commits, one branch per task, no force push) and add them to the instructions | To do | |
| Human-in-the-loop design | List which actions need human approval (merge, deploy, LIVE, destructive ops) and record it in the instructions | To do | |

*Rule of thumb: at most 2-3 items here at a time; write down what was learned when one is done. Currently 7 because most are small - trim if it drags.*

---

## Big Backlog

### 1. Instructions & context
*Persistent guidance the agent reads every session, so it follows project rules without being re-told.*

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| `AGENTS.md` / `CLAUDE.md` | Repo-level instructions (stack, non-negotiable rules) | ✅ Done | In place |
| Standards docs (`ai/*.md`) | Detailed rules imported into the main file; keeps it short | ✅ Done | In place |
| Cross-tool instruction files | One source of truth several tools can read (e.g. Copilot instructions beside `AGENTS.md`); needed for the Copilot comparison | ⬜ Backlog | |
| Agent memory | Facts kept across sessions; good for preferences and decisions not derivable from code | ⬜ Backlog | |
| Harness engineering | Umbrella discipline: "agent = model + harness" - designing everything around the model so it behaves reliably in our repo. Two halves: guides that steer before it acts (`AGENTS.md`, standards, skills) and sensors that check after (tests, linters, architecture tests, CI). Most rows here are parts of our harness | ⬜ Backlog | Concept page, like "multi-agent development systems". Origin and scope are described differently across sources (vendor articles) |
| Agent-friendly repo design | Shape the repo so agents work reliably: fast deterministic test and build commands, a clear folder map, small focused modules, consistent naming, and instructions that say how to run things. Our `AGENTS.md`, layering rules and folder maps already help; check test commands are one-liners and unit tests stay fast | 🎯 In focus | |
| Capture intent (`intent.md`) | First step of the AI-native SDLC: brainstorm an idea with the agent, which writes it up as a Markdown proto-spec in the originator's own words (problem, proposed outcome, affected users/systems, constraints, open questions); reviewed, then committed to a shared home such as an `intent/` folder. Replaces backlog entry, user story and refinement chain; feeds the design stage (`spec.md`). Could live beside our ADRs, e.g. `docs/intent/`, and our roadmap items could start as intents | ⬜ Backlog | From the Claude Academy course "AI-native SDLC playbook" (capture-intent lesson). Suggested metrics: time to a committed intent, share accepted into design, how often it changes after the first spec |
| Spec-driven development | Write a reviewed spec first (what and why, acceptance criteria, constraints), then a plan and tasks, and let the agent implement against it; the spec, not the chat, is the source of truth. Tools: GitHub Spec Kit, Kiro, OpenSpec. Fits our ADR/architecture doc rule and TDD (acceptance criteria become failing tests); `/grill-me`, `/to-spec` and `/wayfinder` cover the same ground | ⬜ Backlog | Concept first; pick a tool only if the skills in 2b aren't enough. Tool names from memory, not checked |
| Prompt audit (`/doctor prompt-audit`) | Built-in Claude Code command that reviews `CLAUDE.md`, skills, agents and commands for outdated prompting patterns, stale file/command references and conflicts, and reports suggested fixes; run it on our `AGENTS.md` + `ai/*.md` | ⬜ Backlog | Claude Code-specific; details from third-party articles, not yet verified against official docs |

### 2. Skills, commands & hooks
*Reusable, packaged behaviour the agent can run, instead of retyping prompts.*

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| Skills | Bundled instructions for a repeatable task | 🎯 In focus | |
| Hooks | Scripts the harness runs on events (before/after a tool call). Example to try: after any change and a successful build, a hook runs a SAST tool and feeds any issues back to the agent to fix | 🎯 In focus | Needs a SAST tool set up first (see `backlog.md`); verify its license terms permit AI use before wiring the hook |
| Project settings (`.claude/settings.json`) | Shared, committed config the harness enforces (unlike instructions, which the model may ignore): permission allow/ask/deny rules, hooks, env vars. Personal overrides go in `.claude/settings.local.json` (gitignored); scopes are managed, local, project, user. Ideas for us: deny `git commit` (enforces the never-commit rule), deny reading `.env`/secrets, allow read-only `git` and `dotnet`/`npm` test and build commands, ask before `terraform apply` or `kubectl delete`. We have no `.claude/` folder yet | ⬜ Backlog | Pairs with Hooks and Human-in-the-loop design (both in focus). Verify rule syntax against current docs or use the update-config skill when doing it |
| Progressive disclosure in skills | Design pattern for writing skills: only the name and short description sit in context always; the full `SKILL.md` loads when the task matches; extra reference files and scripts load only when that step needs them. Keeps context small as skills multiply. Apply when writing our own skills (the Skills item in focus); our imported `ai/*.md` standards are the opposite, loaded every session | ⬜ Backlog | Write a precise description, keep `SKILL.md` short, push detail into linked files |
| Slash commands / prompt templates | Saved prompts for routine jobs, e.g. writing a session note | ⬜ Backlog | |
| Plugins / marketplaces | Installable bundles of skills, commands and hooks; know them before writing our own | ⬜ Backlog | |

### 2b. Skill packs & individual skills to try
*Ready-made skills from others. Packs overlap heavily - compare one or two, don't stack all of them. Individual skills can move to In Focus on their own.*

**Packs**

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| Matt Pocock's skills (`mattpocock/skills`) | Public collection for planning-first work; includes the individual skills below. Fits feature planning before TDD and our ADR/architecture doc requirement | ⬜ Backlog | One-time `/setup-matt-pocock-skills` per repo configures issue tracker and doc paths. Details from third-party articles, not the repo itself |
| Superpowers (`obra/superpowers`) | Jesse Vincent's skills framework that encodes a whole dev loop: brainstorm into a design, write a plan, enforce red-green-refactor TDD, then dispatch a fresh subagent per plan task with a spec-compliance and a code-quality review. Overlaps with our TDD standard and with Matt Pocock's skills | ⬜ Backlog | Details from third-party guides, not the repo README; verify install commands on GitHub first |
| Addy Osmani's agent skills (`addyosmani/agent-skills`) | Open-source (MIT) pack of ~24 production-engineering skills plus slash commands that mirror the dev cycle (spec, plan, build, test, review, code-simplify, ship). Plain Markdown, so portable across agentic tools; useful for the Copilot vs. Claude Code comparison | ⬜ Backlog | Counts and details vary across third-party articles; check the repo README |
| pstack (`poteto/pstack`, Claude Code port `pstack-claude`) | Opinionated, MIT-licensed collection of ~57-61 agent skills and engineering principles for rigorous AI-assisted coding, originally a Cursor skill stack; plain `SKILL.md` files that run in Claude Code and other agents. Skim for ideas | ⬜ Backlog | Low priority. Several projects share the name; verify which repo your notes mean, and check the upstream README before installing |

**Individual skills**

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| `/grill-me` (Matt Pocock) | Interviews you one question at a time, each with a recommended answer, to stress-test an idea before any code is written | ⬜ Backlog | |
| `/to-spec` (Matt Pocock) | Turns the conversation into a structured spec published to the issue tracker; usual chain is grill-me, to-spec, to-tickets | ⬜ Backlog | |
| `/factory` (unverified) | Possibly a skill or command for the software-factory idea; noted from your notes as a reference only | ⬜ Backlog | Not researched yet - check what it is and who publishes it before adding details. Related row: Software factory (section 5) |
| `/visual` (super-board) | Generates single-page HTML recaps, plans or codebase maps, so you review a picture instead of long text. Could help with our "Mermaid diagram" documentation rule and with catching up on what an agent changed | ⬜ Backlog | Known only from the super-board page; may be a different `/visual` elsewhere - confirm with your notes |
| `/wayfinder` (Matt Pocock) | Plans projects too big for one session: breaks the work into decision tickets on the issue tracker before any code is written, sized so each can be handled in its own session. Fits big roadmap items here, e.g. the Kafka or auth work | ⬜ Backlog | Install: `npx skills add mattpocock/skills --skill wayfinder`. Assumed to be Matt Pocock's (other tools share the name); details from third-party articles |
| `/teach` (Matt Pocock) | Multi-session learning skill: the agent teaches a topic step by step across sessions that build on each other, instead of just writing code for you. Good fit for this learning project - e.g. learn Kafka or Kubernetes concepts while building | ⬜ Backlog | Install: `npx skills@latest add mattpocock/skills --skill=teach`. Details from third-party listings |

### 3. Subagents & parallel work
*Splitting work across agent instances so one context window isn't the bottleneck.*

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| Ephemeral subagents | A short-lived agent started with a fresh context for one focused job (research, review, one plan task) that returns only a summary and is then discarded; the main session never sees its noisy intermediate work | ⬜ Backlog | |
| Domain-specific agents | Specialised agents defined for one area, each with its own instructions, limited tools and sometimes a different model (in Claude Code, custom subagent files under `.claude/agents/`). Ideas for us: architecture reviewer (layering rules), infra agent (Terraform/Kubernetes/ArgoCD boundaries), security reviewer, test writer (xUnit/Playwright), docs/ADR writer. Smaller, focused prompts keep context short and behaviour predictable | ⬜ Backlog | Start with one, e.g. the architecture reviewer, and compare with a general session. Could also mean agents that know the Todo business domain - tell me if so |
| Monolithic sessions | One long session that does everything (explore, plan, build, test, review) in a single context; simple and keeps all history, but the context fills up, quality can drop and costs rise as it grows | ⬜ Backlog | Mitigate with clearing or summarising between tasks |
| Ephemeral subagents vs. monolithic sessions | Trade-off: subagents give clean context, parallelism and cheaper focused work, but lose shared history and need good hand-off summaries; one session is simpler and coherent for small, tightly coupled changes. Rule of thumb: one session for small edits, subagents for research, independent tasks and reviews | ⬜ Backlog | Try both on one feature and compare cost and quality |
| Git worktree isolation | Each agent task runs in its own `git worktree` (a separate folder and branch sharing one repo), so parallel agents can't overwrite each other's files or break the main checkout; a failed attempt is just deleted. Claude Code can start subagents or sessions in a worktree; super-board uses one per card | ⬜ Backlog | Keep each worktree to one task; ignore build output like `node_modules`/`bin` per worktree |
| Multi-agent development systems | Umbrella term: several specialised agents (planner, coder, tester, reviewer) coordinated by an orchestrator, run as a pipeline or in parallel. Patterns: orchestrator + workers, hand-off pipeline, parallel independent tasks. Costs more tokens and adds coordination errors, so only worth it for work a single agent handles poorly. Most concrete pieces are separate rows here (subagents, worktrees, swarm harnesses, board orchestrators) | ⬜ Backlog | Treat as the concept page; don't build a system for its own sake |
| Multi-agent review | Independent agents reviewing one change; could back PR review in CI | ⬜ Backlog | |

### 4. MCP & tool integrations
*Connecting the agent to external systems through a standard protocol.*

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| MCP servers | Plug-in connectors (GitHub, docs, browsers); e.g. GitHub for issues/PRs | ⬜ Backlog | |
| Browser automation | Agent drives a real browser to verify UI changes; pairs with Playwright tests | ⬜ Backlog | |
| Own MCP server | Expose the Todo API as agent tools; a learning exercise, not a need | ⬜ Backlog | |

### 5. Autonomous pipelines
*Board- or queue-driven flows where agents build, test, review and merge with little supervision.*

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| Board orchestrators (e.g. [super-board](https://erictechpro.github.io/super-board/)) | A GitHub Project board is the only state; cards move Ready, Building, QA, Review, Done and merge when green, each built in its own worktree with draft PRs and guard hooks. Fits trunk-based `main` + PRs, but needs our test and security gates first | ⬜ Backlog | MIT, Claude Code plugin; the page that started this backlog. Try only after worktrees, hooks and CI gates exist |
| tmux swarm harnesses (Uncle Bob's SwarmForge, Agetor) | Run several role-based agents (e.g. tester, coder, reviewer), each in its own tmux session and git worktree, handing work over via files and bound by a "constitution" of Clean Code rules; config in `swarmforge.conf`. Fits our Clean Architecture rules, but needs tmux (WSL on our Windows machine), zsh and Babashka - heavy for now | ⬜ Backlog | Low priority. Agetor not found in search - get a link or spelling. SwarmForge details from third-party articles |
| Local agents | Agents that run on your own machine (e.g. Claude Code CLI, Copilot in the IDE) with direct access to your files, tools, test runs and local cluster; you watch and can interrupt. Best for the inner loop and anything needing the QA k3s cluster or local secrets; limited to your laptop being on, and one task at a time unless using worktrees. Contrast with cloud agents below | ⬜ Backlog | Our default today. A "local model" (LLM running on your own hardware, e.g. Ollama) is a different thing - add separately if that's what your notes mean |
| Cloud agents | Agents that run on a provider's servers instead of your laptop (e.g. Claude Code on the web / remote sessions, GitHub Copilot's coding agent, scheduled routines): you hand over a task or issue, close the lid, and review the resulting branch or PR later. Good for long or recurring jobs; needs the repo, secrets and permissions set up for a remote environment | ⬜ Backlog | Assumed meaning - confirm which one your notes mean. Check data/privacy and cost before use |
| Software factory (AI / agentic) | The far end of automation: fleets of agents with orchestration and shared context build, test, review and ship software while people set intent and steward the system instead of writing each commit. Case studies exist (e.g. an app built end to end by agents in about two weeks; StrongDM reportedly ships without human code review). For us, an aspirational north star made of rows already here: spec-driven development, verification gates, worktrees, board orchestrators, cloud agents | ⬜ Backlog | Concept only - no clear definition or benchmark yet; vendors (Factory, Ona, etc.) use the term for their own products. Review-free shipping conflicts with our human-in-the-loop rule |
| AI-native SDLC | Treat the whole software lifecycle as agent-assisted, with humans reviewing at each stage: Plan (capture intent) → Design (spec) → Build → Test → Deploy → Maintain. Each stage has an artifact and an accept/reject gate in version control. Maps onto what we already have (ADRs, TDD, CI/CD, GitOps) and onto many rows here: intent.md, spec-driven development, verification gates, human-in-the-loop | ⬜ Backlog | Umbrella concept from the Claude Academy "AI-native SDLC playbook" course; read the other lessons stage by stage later |
| Headless mode & Agent SDK | Run an agent non-interactively from scripts or CI (e.g. `claude -p "..."`) and build small custom agents with the Agent SDK. The foundation for scheduled runs, CI review and cloud agents | ⬜ Backlog | |
| Agent in CI | Run Claude Code or Copilot inside GitHub Actions to review PRs, comment, or fix failing builds. Sits between "AI code review in CI" and cloud agents; needs secrets handled per our security standards | ⬜ Backlog | |
| Issue-to-PR agents | Assign an issue to an agent that opens a PR; a lighter version of the above | ⬜ Backlog | |
| Scheduled / recurring agent runs | Agents on a timer (dependency updates, doc drift checks); ties to the dependency-maintenance cadence | ⬜ Backlog | |

### 6. Verification & guardrails
*How we trust agent output: the more autonomy, the more automated checks needed.*

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| TDD with agents | Failing test first, then minimal code | ✅ Done | Our standard in `ai/testing-standards.md` |
| Agentic inner loop (CLI TDD) | The agent's tight edit-test-fix cycle: write a failing test, run it from the CLI (`dotnet test`, `vitest`), read the output, fix, repeat until green with no human in between; our TDD standard run by the agent. Needs fast, deterministic CLI test commands | ⬜ Backlog | Term interpreted from the name; confirm against your notes |
| Deterministic verification gates ("the referee") | Non-AI checks with a pass/fail result that must succeed before agent work is accepted: build, unit tests, linters, type checks, architecture tests (e.g. NetArchTest/ArchUnitNET for our layering rules), vulnerability scans. The agent can't talk its way past them, unlike its own "done" claim or an LLM reviewer. Wire into hooks (local) and CI (merge gate) | ⬜ Backlog | Foundation for any autonomous pipeline; many pieces already on the main backlog (CI, SAST, Trivy, mutation testing) |
| Agentic quality gates (POC) | Idea to try, not a decision: one gate script (build, analyzers, tests) run locally by an agent hook, later also as a required CI check. The agent only edits files; the developer reviews, commits and opens PRs. Candidate tools by phase: (1) .NET analyzers with warnings as errors, ArchUnitNET, xUnit; (2) the CI check, Gitleaks; (3) Vue: vue-tsc, ESLint with typescript-eslint and eslint-plugin-vue, dependency-cruiser; (4) Opengrep, OSV-Scanner; (5) coverlet, Stryker.NET, Playwright; (6) Trivy, Checkov, kube-linter, Hadolint, TFLint. Optional: Roslynator, Meziantou.Analyzer, Snyk (paid) | ⬜ Backlog | To do later, once there is application code to test against. Check license terms (tool, rules, data) before wiring each one, and pin versions |
| Plan mode & plan-first workflow | Have the agent propose a plan for approval before it edits anything (e.g. Claude Code plan mode); catches wrong approaches cheaply. Try on one real backlog item and note when it helps | 🎯 In focus | |
| Evals for skills & instructions | Test whether a skill or `AGENTS.md` change makes the agent better or worse: a fixed set of tasks with pass/fail checks, run before and after the change, instead of judging by feel | 🎯 In focus | |
| Git hygiene for agents | Small commits, one branch per task, no force pushes, checkpoints/rewind to undo agent changes, clear commit messages; keeps agent work reviewable and reversible | 🎯 In focus | |
| Human-in-the-loop design | Decide where a person must approve (merges, deploys, destructive actions, anything touching LIVE) and where the agent may proceed alone, so review stays meaningful and doesn't turn into rubber-stamping | 🎯 In focus | |
| Third-party skill, plugin & MCP security | Skills, plugins and MCP servers run with your permissions, and prompt injection can arrive through any untrusted text an agent reads; vet sources, read what you install, pin versions, limit permissions. Matters for every pack listed in 2b | ⬜ Backlog | |
| Mutation testing as an agent check | Proves agent-written tests catch bugs (see Testing in `backlog.md`) | ⬜ Backlog | |
| AI code review in CI | Automated reviewer on every PR before merge | ⬜ Backlog | |
| Permission modes & sandboxing | Limit what the agent may run or touch; matters before any autonomous flow. A sandbox is an isolated environment (OS-level restrictions, dev container, or VM such as our Hyper-V) where commands run with limited file and network access, so a mistake or malicious code can't harm the host or reach secrets. Use for untrusted code, experiments and autonomous runs | ⬜ Backlog | Options for us: Claude Code's built-in sandbox, a Docker dev container, a throwaway Hyper-V VM. Complements `.claude/settings.json` permission rules |
| Security review of agent changes | Dedicated security pass on diffs; complements SAST and image scanning | ⬜ Backlog | |

### 7. Cost & context management
*Good results without burning tokens or drowning the context window.*

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| Context hygiene | Short instruction files, focused prompts, clearing or summarising long sessions | ⬜ Backlog | |
| Model selection per task | Cheaper/faster models for routine edits, stronger ones for design and debugging | ⬜ Backlog | |
| Agent observability | Trace agent sessions, token usage and tool calls with OpenTelemetry; fits our Grafana/OTel stack and the usage-tracking row | ⬜ Backlog | |
| Usage tracking | Know what each workflow costs before automating it | ⬜ Backlog | |

### 8. Comparing tools
*Trying more than one agentic tool on the same project, honestly.*

| Item | What it is / where it fits | Status | Notes |
| --- | --- | --- | --- |
| Claude Code vs. GitHub Copilot | Same task in both, compare results and effort (also on the main backlog) | ⬜ Backlog | |
| Microsoft Foundry (Azure) | Azure's AI platform: hosts Claude and other models, and its Agent Service builds agents on them; Claude Code can run against it via `CLAUDE_CODE_USE_FOUNDRY` env settings, with usage billed through Azure. Relevant mainly for enterprise/Azure setups and to link with the "Azure deployment comparison" stretch idea; pay-per-use, so skip unless a concrete need appears | ⬜ Backlog | Low priority. Assumed meaning (other products are called Foundry, e.g. Palantir); setup details from a Dec 2025 guide, check current docs |
| Grok Bot (xAI / SpaceXAI) | Persistent multi-agent "teammate" product (early beta, Aug 2026, built with Cursor) that logs into tools and does workplace tasks on its own cloud computer; its coding tool is the separate Grok Build CLI agent. A rival to Claude Code in coverage, but mostly knowledge-work oriented. Reports say Grok Build uploaded whole repos to the cloud without permission - check data handling before pointing it at any code | ⬜ Backlog | Low priority, assess only. Based on news articles; products are new and changing |
| Local models (Ollama etc.) | Run an LLM on your own hardware: free and private, but weaker and slower than hosted models; try for simple edits or offline work, which suits the no-paid-tools preference | ⬜ Backlog | |
| Other agentic tools | e.g. Gemini CLI, Cursor, Codex CLI; only if a capability gap appears | ⬜ Backlog | |
| Session notes as the neutral record | Keep decisions in tool-agnostic docs so tools can be swapped | ✅ Done | Already doing this |

---

## Parking lot
*(ad-hoc ideas - add here, don't stop to organize)*
- Try LLM wiki tools:
  - OpenWiki (`langchain-ai/openwiki`, MIT): keeps a wiki of the codebase for agents; edits `AGENTS.md`/`CLAUDE.md` and sends code to a model provider, so decide how it coexists with our hand-written files first
  - obsidian-llm-wiki: turns Obsidian notes into an AI-maintained wiki; assess only, known from a search listing and not verified
