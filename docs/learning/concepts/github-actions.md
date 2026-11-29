[← Back to learning index](../README.md)

# GitHub Actions concepts

GitHub Actions runs automated tasks, such as testing and building, when something
happens in a repository.

---

## Workflow and trigger

A workflow is a YAML file describing what to run, and its triggers say when.

- Workflow files live in `.github/workflows/` and end in `.yml` or `.yaml`. A file ending
  in `.disabled` is ignored.
- The `on:` block lists the triggers. Ours are a pull request to `main` and a push to
  `main`, which includes merges.
- **Path filters skip irrelevant changes:** a `paths:` list starts the workflow only
  when a listed file changed. Ours lists the two app folders, the workflow and its
  scripts, so a documentation change runs nothing.
- **A skipped workflow reports no result:** if a branch rule ever requires its checks,
  such a pull request would stay waiting.

## Job, step and runner

A workflow holds jobs, a job holds steps, and a runner is the machine a job runs on.

- A step either runs a command (`run:`) or reuses an action (`uses:`).
- Steps run in order. Jobs run in parallel unless `needs:` makes one wait.
- **Every job starts on a clean machine:** jobs don't share files, which is why one job
  builds, scans and pushes an image.

## Matrix

A matrix runs the same job once for each value in a list.

- Our `image` job runs for `api` and for `ui`.
- **One failure cancels the other:** by default, a failing matrix job stops the rest.

## Concurrency

Concurrency controls what happens when a new run starts while an earlier one is busy.

- Runs in the same group don't overlap. Ours has one group per branch or pull request.
- On a pull request, a new push cancels the older run.
- On `main`, the running job is allowed to finish.
- **Only one run waits:** if several are queued, the newest replaces the older waiting
  one.

## Permissions and secrets

A run gets only the access you grant it.

- GitHub creates a `GITHUB_TOKEN` for each run. The `permissions:` block limits it: ours
  is read-only, except that image jobs may also push packages.
- Secrets are stored in the repository settings and hidden in logs.
- **The token stops at its own repository:** writing to `todo-gitops` needs a separate
  deploy key, stored as `GITOPS_DEPLOY_KEY`.

## Actions and pinning

An action is a reusable step published in another repository.

- We pin each one to a full commit SHA, with the version in a comment.
- **A version tag can be moved:** pointing it at different code would change what our
  pipeline runs. A commit SHA can't be moved.

## Vulnerability scanning

Scanning compares what we ship against databases of known security flaws.

- Grype scans each image. The build fails on a high or critical finding that has a fix
  available.
- `npm audit` checks the frontend packages and fails on high or critical findings.
- **A build can fail without a code change:** a vulnerability published today applies to
  yesterday's code.

## Dependabot

Dependabot opens pull requests when newer versions of our dependencies appear.

- Configured in `.github/dependabot.yml` for actions, base images, NuGet and npm
  packages.
- **Paused for now:** `open-pull-requests-limit: 0` stops the version update pull
  requests. Removing it resumes the weekly checks.
- Minor and patch updates for NuGet and npm are grouped into fewer pull requests.
- Its pull requests run the same checks as yours. You still decide whether to merge.

## When a run fails

The log of the failed step normally shows the cause.

1. Open the repository's **Actions** tab and select the run.
2. Select the failed job, then expand the step marked with a red cross.
3. After fixing a setting outside the code, such as a secret, use **Re-run failed jobs**.
4. After fixing code, push a new commit; a re-run uses the old code.
