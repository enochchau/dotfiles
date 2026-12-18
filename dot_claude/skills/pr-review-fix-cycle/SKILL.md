---
name: pr-review-fix-cycle
description: Multi-agent review-and-fix cycle on one GitHub PR or a stack. Opens finished branches as draft PRs, then per round a reviewer subagent, an independent verifier that posts the survivors as one line-wise review, and a fixer that fixes, replies "[fix] ...", and resolves each thread. One round, a second when round 1 calls for it, or --rounds N. Use when asked for review cycles or rounds, review-and-fix, or to review, post, fix and resolve in one go. Not for a one-off review or self-review (standards-review).
argument-hint: "[pr-numbers | branches] [--rounds N]"
---

# pr-review-fix-cycle

Run review -> verify -> post -> fix as separate subagents, for one round plus a second when round 1 calls for it, on one PR or a stack.

Arguments: `$ARGUMENTS`. PR numbers or branch names, plus optional `--rounds N`. Without it, run one round and a second only when step 6 says so. `--rounds N` runs exactly N rounds. Branches with no PR yet go through step 1 first.

The session running this skill is the orchestrator. It writes briefs, launches subagents, checks their output against GitHub, and reports to the owner. It does not review or fix code itself. When your agent instructions file's Orchestrator Mode section applies, launch every role below as one of its workers, picked by its tiers (reviewer and verifier are code review, so `xhigh`, `opus-xhigh` for Claude), and follow its other requirements.

## Source of truth, not copies

- Review checklist: `~/.agents/skills/standards-review/SKILL.md` sections 2 and 3, plus `~/.agents/rules/coding-standards.md`. Reviewers and verifiers read those. Do not paraphrase them into briefs.
- Comment wording: the `write-github-pr-comments-in-my-voice` skill. Every role that writes text for GitHub loads it.
- Repo rules: the repo's `AGENTS.md` / `CLAUDE.md` files, PR title and body guidelines, PR creation tooling, and stack tooling. Repo rules win over this skill on how to open PRs and manage the stack.
- Role briefs: [references/role-briefs.md](references/role-briefs.md). GitHub calls: [references/github-api.md](references/github-api.md). Paste the role brief into the subagent prompt with placeholders filled, and give it the absolute path of `github-api.md` (`~/.agents/skills/pr-review-fix-cycle/references/github-api.md`).

## When not to use

- A single review with no fixing or posting: use `standards-review`.
- Someone else's PR you were only asked to comment on: no fixer round. Run review, verify and post once, and stop.
- Do not use `/review-pr`, `/code-review`, or `standards-review` inside this cycle. Reviewers work by hand from the checklist.
- Round 1 of this cycle is the code review that the "Code Review" section of your agent instructions file asks for after a body of work. When the cycle will run on that work, do not also run `standards-review` or a self-review pass before opening the PR. Tests, typecheck, and lint still run before the push.

## Before round 1

Collect these once and put them in every brief:

1. **Repo** as `<owner>/<repo>` and the default branch.
2. **Per PR**: number, branch, the worktree where that branch is checked out (absolute path), base sha, head sha. Use shas for diff ranges (`<base_sha>...<head_sha>`), never branch names, since a lower branch can move mid-round. Resolve with `gh pr view <n> --json number,headRefName,headRefOid,baseRefName,url` and `git merge-base <base> <head>`. For a branch whose reviewer starts before its PR is open (step 1), the number is "not opened yet", the head sha is `git rev-parse <branch>`, and artifact files use the branch name in place of `<pr>`.
3. **Owner decisions** already made in the conversation, the plan, or PR descriptions. Reviewers must not re-raise them, and fixers decline findings that contradict them.
4. **Known failing tests** on the base branch. Ask the owner or run the affected suites on the base once. List them so nobody blames the PR for them.
5. **Verify commands** (`{{VERIFY_COMMANDS}}` in the fixer brief): typecheck, lint, and tests scoped to the code the PR touches, not the whole suite. Mark which commands are slow. Fixers run the fast ones as they go and the slow ones once, after their last fix commit. Example: an integration suite like `pnpm --filter <backend package> test:integration <touched test directory>` is slow when its first run rebuilds a test database and takes about 10 minutes, so run it once and pass only the touched test directory.
6. **Owned branches**: which branches belong to the owner. Only these get pushed, rebased, or force-pushed.
7. **Artifact directory**: findings, verified, and payload files go in the session scratchpad or another directory outside every repo, one file per PR per round (`findings-<pr>-r<round>.json`, `verified-<pr>-r<round>.json`, `review-<pr>-r<round>.json`).
8. **Go-ahead**. Opening PRs, pushing, and posting comments are visible to others. Unless the owner already asked for this cycle or for those actions in this session, confirm once before the first push, PR creation, or post.

## The cycle

### 1. Open (only for branches without a PR)

When a branch of work is finished and committed:

1. If you want an independent re-run of its checks (for example your agent instructions file says not to take a worker's "tests pass" on faith), launch that re-run and the round 1 reviewer (step 2) at the same time, on the committed head sha. The reviewer reads from shas and needs neither the push nor the test results. If the re-run fails, stop the reviewer or discard its findings, fix, recommit, and restart both on the new head sha.
2. Once the tests pass (the re-run, when there is one), push it (`git push -u origin <branch>`, plain push).
3. Open it as a draft against the branch below it in the stack, or the default branch for the bottom PR. Use the repo's own PR tool or guidelines when they exist. Otherwise `gh pr create --draft --base <below> --head <branch> --title <title> --body-file <file>`.
4. If the repo uses stacked PRs, add it to the stack with the repo's stack tool. Never use a stack command that force-pushes, rebases, or re-submits branches or PRs you do not own.
5. Never rewrite other people's branches. Never edit an existing PR's title or body except through the repo's own tool and guidelines.

Start each branch's round 1 review without waiting for the rest of the stack: alongside its re-run, or as soon as its PR is open when there is no re-run.

### 2. Review

Launch one **reviewer** per PR (template in role-briefs.md). PRs review in parallel. Read-only, posts nothing, writes `findings-<pr>-r<round>.json`. Zero findings is valid.

For a large diff, split files across several reviewers. Each gets the whole checklist, never one category each.

### 3. Verify

Launch a **different** subagent as **verifier** for each findings file, once the PR is open, since it posts. It starts from "this finding is wrong" and keeps only what survives, marking each `confirmed`, `adjusted`, or `rejected`, rejecting when unsure. It writes `verified-<pr>-r<round>.json` and the review payload.

Do not tell the verifier what the reviewer or author thinks of a finding. A verifier told "the author says it is fixed" agrees.

### 4. Post

The verifier posts the survivors as one review with event `COMMENT` (calls in github-api.md), after:

- confirming the PR head still equals the head sha it verified. If the head moved, stop and report instead of posting;
- confirming every anchor is an added right-side line in `git diff -U0 <base_sha>...<head_sha> -- <path>`;
- checking for an existing agent review from this round, one whose body carries the agent bubble (defined in your agent instructions file, section "Agent Bubble on Posted Comments"), to avoid a duplicate.

Each comment body starts with the agent bubble. On a 422, fix the anchor and retry the whole review once. Never fall back to posting comments one at a time. Zero survivors: post nothing.

### 5. Fix

Launch a **fixer** per PR that has posted findings. It works only in that PR's worktree, fixes each finding at the root cause (with a test for behavior bugs), commits new commits (no amend, no squash), runs typecheck, affected tests, and lint, pushes, then replies on each fixed thread with the agent bubble, its text starting with `[fix] <what changed>`, and resolves it. A finding it believes is wrong, or that contradicts an owner decision, gets an agent bubble reply saying why, and stays unresolved for the owner.

In a stack, fixers run bottom-up, one at a time. See "Stacks".

### 6. Repeat

With `--rounds N`, run steps 2-5 again until N rounds are done. Without it, decide per PR after round 1's fixer whether to run one more round. Run round 2 if either holds:

- round 1 had at least one `confirmed` or `adjusted` finding at severity `major` or `blocker`;
- round 1's fix commits changed more than 200 lines: insertions plus deletions from `git diff --shortstat <the fixer's starting head sha>...<its pushed head sha>`.

Otherwise stop after round 1 and report both checks and that neither held. Never run more than one automatic extra round. Round 2+ reviewers are fresh subagents. They re-review the whole PR from scratch, including the fix commits, read the existing review threads first, and only raise what no thread covers or a defect in how a thread was fixed. Stop early for a PR whose round produced zero confirmed findings, and say so.

## Stacks

- Review and verify PRs in parallel. Fix bottom-up: fix PR 1, rebase PR 2 and above onto it, fix PR 2, rebase PR 3 and above, and so on.
- A rebase happens in each branch's own worktree: rebase onto the new lower tip, re-run its tests, and push with `git push --force-with-lease origin <branch>`. Owned branches only. A branch someone else owns gets reported to the owner instead.
- Do not rebase or push a branch while a reviewer or verifier for it is still running. Finish verify and post for the whole stack in a round before the first fixer starts.
- After any rebase, re-resolve base and head shas before the next brief.
- A finding that a higher PR in the stack already fixes is dropped, unless it is a real bug when PRs merge one at a time. Then the comment names the PR that fixes it.

## Checking results

Read results back from GitHub instead of trusting a subagent's summary where it is cheap:

- the review exists and its comment count matches the survivors (`gh api repos/<owner>/<repo>/pulls/<n>/reviews/<review_id>/comments --jq length`);
- after a fixer, list review threads and confirm which agent threads (first comment carries the agent bubble) are resolved, and that each has a fix reply (an agent comment whose bubble text starts with `[fix] `);
- the pushed head sha matches the fixer's reported commit.

A suspiciously clean result deserves a spot check: every finding confirmed, every thread resolved, or zero findings on a big diff. Read two or three of them yourself or send a second verifier.

Check that test counts in reports are quoted from real output, not summarized.

## Reporting

After each stage, tell the owner per PR, in the session's normal tone:

```
#<n> round <r> <stage>
findings: <in> in, <confirmed> confirmed, <adjusted> adjusted, <rejected> rejected
rejected: <one line each: finding -> why>
review: <html_url>
fixes: <fixed> fixed, <declined> declined (<one line each>), commits <short shas>
replies: <reply urls>, resolved <k>/<m> (from GitHub)
round 2: <runs | skipped>, major/blocker confirmed or adjusted <k>, fix diff <insertions>+<deletions> lines
tests: <command> -> <passed>/<total>, failures: <names, marked pre-existing or new>
not run: <what and why>
```

Leave out lines that do not apply to the stage. Never report a count you did not see in real output.

## Hard rules

- Never approve or request changes. Review event is always `COMMENT`.
- Never push, rebase, or force-push a branch the owner does not own. `--force-with-lease` only on an owned branch and only after a rebase. Never `--force`.
- Never edit PR titles or bodies outside the repo's own tool and guidelines.
- Agent bubble on every review body, review comment, fix reply, and decline reply. Fix replies start their bubble text with `[fix] `.
- Every brief gives the absolute working directory, the files or worktree the subagent owns, what it must not touch, and what to verify.
- Readers (reviewer, verifier) never edit, check out, stash, or fetch. Only the fixer for a PR writes to that PR's worktree.
