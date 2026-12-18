---
name: review-artifact
description: Build a private Artifact page that walks a human reviewer through one PR or stack layer - e2e screenshots or a trace, its abstractions and data models, SVG diagrams of hard concepts, and the changed code grouped by them. Use when asked for a review artifact, a PR walkthrough, a reviewer's guide or map of a PR, e2e screenshots for a PR or stack, or "generate artifacts for the review". Can run alongside standards-review or pr-review-fix-cycle. Not the findings review itself, and not a PR description.
argument-hint: "[pr-numbers | pr-urls | branches]"
---

# review-artifact

One private page per PR that lets a human reviewer understand the change before reading it line by line. It explains. It does not judge.

Arguments: `$ARGUMENTS`. PR numbers, PR URLs, or branch names. Nothing means the current branch. A stack gets one page per layer.

## What this is not

- Not the review. Findings go through `standards-review` or `pr-review-fix-cycle`, and this can run alongside them. If you spot a likely bug while building the page, keep it off the page and put it in your report, so it goes through review.
- Not the PR description. Don't edit the PR title or body. Don't post the link on the PR unless the user asks. If they do, write the comment with `write-github-pr-comments-in-my-voice`.

## 1. Scope

Resolve each value once, print it, and paste the literal sha into later commands. A git command with an empty variable usually succeeds and describes the wrong code. `standards-review` section 1 (`~/.agents/skills/standards-review/SKILL.md`) has the full commands. The short version:

- **PR number or URL:** `gh pr view <n> --json number,url,title,body,headRefName,headRefOid,baseRefName`, then `git fetch origin pull/<n>/head`. Head is `headRefOid`. Base is `git merge-base origin/<baseRefName> <head>`.
- **Branch, or nothing:** head is the branch tip. Base is the merge-base with the branch it targets: its PR's base if it has a PR, otherwise the default branch. Uncommitted work is not on the host, so it can't be linked. Say the page covers committed work only.
- **Stacked PRs:** each layer's base is its own PR base, the branch below it. The page covers that layer's own diff only. Never diff the whole stack against the default branch.

Then:

- Diff with `git diff <base>...<head>`. List files with `git diff --name-only <base>...<head>`.
- Read code at head with `git show <head>:<path>` and search it with `git grep -n <pattern> <head>`. The working tree is not that code.
- Read the PR description and commit messages as intent, not truth. Check their claims against the code.
- Read the repo's `AGENTS.md` / `CLAUDE.md` at the root and in each touched directory. They say how to run the app, take screenshots, seed data, run tests, and tear down.

## 2. The page

Exactly five sections, in this order. Every section appears even when it has nothing to show, and then says so in one line with the reason. Page skeleton, section templates, and the highlighting snippet: [references/page-skeleton.md](references/page-skeleton.md) (`~/.agents/skills/review-artifact/references/page-skeleton.md`).

The header carries the PR title and link, the layer position for a stack, the base and head shas, the date built, a two-sentence summary of what the change does, and the "Not verified" list.

### 2.1 End-to-end walkthrough

- Pick the main user flows the change adds or changes, usually one to three. Not every screen it touches.
- Each flow is numbered steps. Each step is one screenshot plus a one-line caption: what the user did and what they see now.
- Images are published with the page as supporting files and referenced by relative path. No local paths, no hotlinks.
- No UI: walk the flow as a trace instead. API calls with trimmed request and response, events or jobs fired, rows written, in order. Use real output from a test run or a local run, and name the command. Open the section with a plain line: this change has no UI, so there is nothing to screenshot.
- A change with some UI gets screenshots for the UI part and a trace for the rest.
- If the app can't run (lock not yours yet, broken environment), ship sections 2-5 anyway, say in this section what blocked it, list it under "Not verified", and republish once the screenshots exist.

### 2.2 Abstractions

Three groups:

- **New:** types, classes, modules, hooks, endpoints, config options the change introduces.
- **Extended:** existing ones the change adds to, such as a new method, field, variant, or option. Say what was added.
- **Used:** existing ones the change relies on unchanged that a reader needs to follow the diff. Only those, not every import.

For each: where it is defined (link to the line at head), what it is for in one or two sentences, and who consumes it (linked call sites at head, found with `git grep`). A new surface with no consumers at head says so as a plain fact. A short highlighted code block of the signature or type helps when the shape is the point.

Each card also has a data-models row showing what it touches, in place, so the reader sees the code and its tables together instead of matching two lists up by hand. 2.3 says which card holds each data model in full. A card that touches none says "No persisted state." instead of dropping the row, so a missing row never reads as an oversight. If the change has no data-model changes at all, leave the row off every card; the one line in 2.3 covers the page.

### 2.3 Data models

Anything the change saves in the database. Each one is shown in full exactly once, as a card nested directly under the abstraction card that owns it in 2.2. This section is a compact index of them for a reader who starts from the database. Per table or collection, the card shows:

- the migration file, linked;
- columns with type, nullability, and default. For a changed table, only the added, changed, or dropped columns, marked as such;
- indexes, constraints, and foreign keys;
- jsonb or document shapes, from the type or validator that defines them, linked;
- which code writes it and which code reads it, linked. An abstraction on the page links to its card.

Which card holds it:

- **Owner:** the abstraction that writes it. When several write it, the one that defines its schema or store owns it.
- **Other abstractions** that touch it get a one-line reference on their own card instead of a second copy: the relationship (writes, reads, or migrates) and links to the data model and its owner. One full copy keeps them from drifting apart.
- **No owner:** no abstraction in 2.2 writes it, such as a migration-only table or a column nothing sets yet. Its full card sits in this section under "No owner in this diff". That is a plain fact and a useful review signal, so don't invent an abstraction to host it.

The index has one row per data model: its name linked to the card, new or changed, the owner (linked, or "No owner in this diff"), the other abstractions with their relationship, and a link to its code group in 2.5.

The migration SQL and the schema definition at head are the source of truth, not ORM types alone. If they disagree, show both and mention it in your report. No persisted changes: one line saying so, and no index.

### 2.4 Diagrams

SVG diagrams for any novel concept that is hard to understand from the code and easier to see drawn. These are often domain concepts, not software ones: timeline scheduling, a state machine, how a run moves through steps, version pinning, proration, a hand-off between systems.

- Load `artifact-diagramming` before drawing.
- Draw from the code. Every box and arrow maps to something in the diff and uses its real name. Each diagram gets a one-line caption and a link to the code it models.
- Interactive is optional. It earns its place when time or state is the point, like stepping through a schedule.
- Skip diagrams that only restate file structure or a call graph. A list says that as well.
- Nothing novel: say so in one line.

### 2.5 Code by group

The changed code grouped by the items from 2.2 and 2.3, so the reader sees how code intersects and can review one group at a time.

- One group per new or extended abstraction and per data model that has changed code. The heading links back to its card, and a data model's heading also names its owner. Use the skeleton's shared anchors (`abs-`, `dm-`, `code-abs-`, `code-dm-` with the same slug per item) so an abstraction, its data models, and their code groups all link to each other.
- Each entry is a file and line range, linked to the blob at the head sha with a line anchor, plus a one-line note on what that range does. On GitHub: `https://github.com/<owner>/<repo>/blob/<head_sha>/<path>#L<start>-L<end>`. Other hosts: their permalink format.
- Take ranges from the added-line hunks in `git diff -U0 <base>...<head> -- <path>`: `+c,d` means lines `c` through `c+d-1`. Merge hunks that sit close together. A deleted file or a pure deletion links the blob at the base and says "deleted".
- A file can sit in several groups. Tests go in the group they test.
- Whatever fits no group goes under "Other changes": config, docs, generated files, lockfiles.
- Every changed file appears at least once. The coverage check in section 7 proves it.
- Order groups the way a reviewer should read them: data models, then abstractions from the lowest level up, then their consumers and UI, then other changes.

## 3. Accuracy

- Every claim comes from the diff, the code at head, or running the thing.
- Mark anything you did not verify inline with "(unverified)" and list it under "Not verified" in the header. A short honest page beats a confident wrong one.
- Quote real output (test runs, responses, rows), trimmed, never retyped or made up. Name the command it came from.
- Look at every screenshot before it goes in (Read the PNG). Retake anything showing a loading state, a skeleton, an error boundary, a toast over the content, a half-open menu, a dev overlay, or an empty state that is not the point of the step.
- Pick one fixed viewport and keep it for every shot, disable animations, and use seeded or deterministic data where the project supports it, so retakes are comparable.
- The shas on the page are the shas you described. If the head moves, re-scope before you change anything else.

## 4. Running the app

Screenshots usually need a running app, which is heavy. Sections 2-5 are read-only, so build them first, before the app is available.

- Work in your own worktree checked out at the head sha: the repo's worktree tooling if it documents one, otherwise `git worktree add --detach <path> <head>`. Never the user's checkout. Don't commit, push, or edit the branch.
- Run and screenshot the way the project documents it: a repo screenshot skill, a mock or frontend-only dev mode, a Playwright setup. Check `AGENTS.md` / `CLAUDE.md`. Prefer a mock or frontend-only mode over a full stack when it can show the flow. When the shots come from mock data, say so in the section.
- If the session told you about a lock or turn-taking for dev stacks, browsers, or ports, follow it. Wait your turn. Don't start a second stack to get around it.
- Tear down what you started when you finish or get blocked: dev processes through the project's documented teardown, browser sessions, background jobs, and the worktree you created.

## 5. Build and publish

- Start a new page the way the Artifact tool's description says. It may ask for a quickstart call first. Load `artifact-design` before writing the page and `artifact-diagramming` before drawing. The Artifact tool's contract covers libraries, theming, size, and supporting files. Follow it there, this skill does not restate it.
- Keep the page and its images together in the scratchpad: `<scratchpad>/review-artifact/<repo>-pr<n>/index.html` with screenshots in `shots/NN-<flow>-<step>.png`, published through the `files` map.
- Every code block gets syntax highlighting. The snippet is in the skeleton file.
- The page is private by default. Give the user the link.
- When the PR head moves or fixes change the UI: re-resolve the shas, update the sections the new commits touch, retake the affected screenshots, and republish to the same artifact. Same file path in the same session. From another session or worker, pass its URL, per the Artifact tool's update rules. Never make a second page for the same PR or layer.

## 6. Orchestrated sessions

When your agent instructions file puts the session in orchestrator mode, follow its rules for picking workers and writing briefs. This section only says what goes in the brief.

Give the worker:

- this skill's path and the skeleton's path, with "build the five sections in SKILL.md section 2";
- the repo, PR number and URL, the layer position, and the literal base and head shas;
- the absolute path of the worktree to use or create, and the output directory;
- how to run and screenshot the app if the repo docs say, plus any lock or turn rules the session has;
- what it must not touch: the user's checkout, the branch, the PR;
- what to report: artifact URL, local page path, head sha covered, the section 7 checklist with real command output, and the "Not verified" list.

Sections 2-5 can start right away. Section 1 waits for the app. One worker per page, and layers of a stack can run in parallel as far as the app lock allows.

Before sharing the link, the main session checks the result: read the artifact back with the Artifact tool's `read`, confirm the five sections and the shas, read the coverage-check output the worker quoted, and open two links and one screenshot. Then give the user the link.

## 7. Definition of done

- [ ] All five sections are present, in order. Empty ones say why.
- [ ] Every changed file is placed in section 5. This prints nothing:

  ```bash
  git diff --name-only <base>...<head> | sort -u > <scratch>/changed.txt
  rg --only-matching --no-filename --replace '$1' 'data-path="([^"]+)"' <page> | sort -u > <scratch>/placed.txt
  comm -23 <scratch>/changed.txt <scratch>/placed.txt
  ```

- [ ] Every data model has exactly one full card and one index row, and every in-page link resolves. Both of these print nothing:

  ```bash
  rg --only-matching --no-filename --replace '$1' ' id="dm-([^"]+)"' <page> | sort > <scratch>/dm-cards.txt
  rg --only-matching --no-filename --replace '$1' ' id="dmi-([^"]+)"' <page> | sort > <scratch>/dm-index.txt
  diff <scratch>/dm-cards.txt <scratch>/dm-index.txt
  rg --only-matching --no-filename --replace '$1' 'href="#([^"]+)"' <page> | sort -u > <scratch>/anchors-linked.txt
  rg --only-matching --no-filename --replace '$1' ' id="([^"]+)"' <page> | sort -u > <scratch>/anchors-defined.txt
  comm -23 <scratch>/anchors-linked.txt <scratch>/anchors-defined.txt
  ```

- [ ] Every index row names its owner abstraction or says "No owner in this diff", and every abstraction card has a data-models row or the change has no data models.
- [ ] Links resolve at the head sha: the head is pushed and equals the PR's current `headRefOid`, and you opened a few links.
- [ ] Images load. Open the local page in a browser (serve its directory over a local HTTP server if file URLs are blocked) and check no `<img>` has `naturalWidth` 0. After publishing, read the page back.
- [ ] Light and dark themes are both readable: text, code highlighting, and diagrams. Emulate both color schemes and look.
- [ ] Unverified items are listed under "Not verified".
- [ ] Everything you started is torn down.
- [ ] The link is reported.

## Report

Tell the user, in the session's normal tone:

- the artifact link and the local page path;
- PR, layer, and the head sha the page covers;
- how section 1 was produced (screenshots from which mode, or a trace from which command);
- the "Not verified" list, and anything not run with the reason;
- likely bugs you noticed, for the review, not the page.
