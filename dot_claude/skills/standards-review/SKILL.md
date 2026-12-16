---
name: standards-review
description: Review a diff, branch, or GitHub PR against our coding standards and the review checklist (its only copy lives here), verifying every finding before reporting it. Use after finishing any body of work to self-review and fix, whenever asked to review code, a branch, or a PR, and to post line-wise review comments on a PR.
argument-hint: "[pr-number | branch] [--fix] [--comment]"
---

# standards-review

Review a change against the coding standards and checklist below, verify each finding against the
real code, then report, fix, or post them. Read `~/.agents/rules/coding-standards.md` first if it isn't already in your context.

Arguments: `$ARGUMENTS`

- No target: review the current branch's work (commits since the default branch plus uncommitted
  and untracked files).
- A PR number or a branch name: review that.
- `--fix`: fix the confirmed findings after reporting them (section 5).
- `--comment`: post the confirmed findings to the PR as one line-wise review (section 6).

When you run this on work you just finished yourself, fix the confirmed findings even without
`--fix`. The point of the self-review is to not move on with known issues open.

## 1. Scope the diff

Shell variables do not survive between tool calls. Resolve each value below once, print it, and
paste the literal value into later commands. A git command run with an empty variable usually
succeeds and returns the wrong code instead of failing.

1. Run `git fetch origin` so the default branch is current.
2. Find the default branch with `git symbolic-ref --short refs/remotes/origin/HEAD` (prints e.g.
   `origin/main`). If that fails, use `origin/` plus the output of
   `gh repo view --json defaultBranchRef -q .defaultBranchRef.name`. If both fail or print
   nothing, stop and say so.
3. Resolve `<head>` and `<base>` (a merge-base SHA) for the target:

   | Target | `<head>` | `<base>` |
   |---|---|---|
   | PR `<n>` | `headRefOid` from `gh pr view <n> --json baseRefName,headRefOid,url`, then `git fetch origin pull/<n>/head` | `git merge-base origin/<baseRefName> <head>` |
   | Branch `<b>` | `<b>`, or `origin/<b>` if it only exists on the remote | `git merge-base <default-branch> <head>` |
   | Nothing | the working tree, so leave `<head>` out of the commands below | `git merge-base <default-branch> HEAD` |

   `--comment` needs a PR. Without a PR number, get the current branch's PR with
   `gh pr view --json number` and scope it as PR `<n>`.
4. List the changed files with `git diff --name-only <base> <head>`. With no target, also list
   untracked files with `git ls-files --others --exclude-standard --full-name -- ':/'`.
   Untracked files have no base version, so all of their contents are new.
5. Get the diff with `git diff <base> <head>`.

If any of these commands fail, stop and say which one. Do not guess a base.

Read every changed file in full, not only the hunks. Reuse, pattern, and dead-code findings need
the surrounding code. Skip lockfiles, generated files, and vendored code. For a PR or another
branch, the working tree is not that code: read files with `git show <head>:<path>`.

## 2. Review checklist

This checklist and section 3 are the only copy of the review rules. The shared "Code Review"
instructions point here. Cover every item in one pass. A review that only looks for bugs misses most
of what this checklist is for. The tag in parentheses is what each finding gets labeled with in
the report.

**Correctness and robustness** (`correctness`)
- Missing logic, wrong conditions, unhandled edge cases, broken error paths.
- How can it be more robust? Is it good enough for what it is meant to do?
- Fail fast: explicit errors beat silent failures. Flag swallowed errors, empty catches, and
  fallbacks or defaults that hide missing data.

**Data access** (`data-access`)
- Queries in loops or per-item fan-outs that should be one bulk read or write.
- Reads that pull more rows or columns than they use.
- Whether an index or sort key covers the filter.

**Tests** (`tests`)
- Is coverage good enough for high confidence in the change? Which paths are untested?
- Are any tests overkill (testing the framework, duplicating each other, asserting on
  implementation details)?

**Hardcoded or hacky** (`hacky`)
- Matching on error text, hand-kept lists that mirror a registry or enum, magic numbers,
  re-parsing strings the code itself built, workarounds instead of root-cause fixes.

**YAGNI and dead code** (`yagni`)
- Unused fields, params, branches, exports, or endpoints. Dead or commented-out code.
- Who consumes each new public surface (API route, export, config option)? Flag ones nothing
  uses yet.
- Delete aggressively: less code means fewer bugs. Point out code that can simply go.

**Reuse and DRY** (`reuse`)
- Search for prior art first, in the code the change lands on: the working tree for no target,
  `git grep -n <pattern> <default-branch>` for a PR or branch. Does the change copy an existing
  helper, query, or loader instead of extending it?
- Two copies are fine. Extract on the third copy. Also flag an abstraction that has only one
  caller.

**Simplicity** (`simplicity`)
- Simple first: the obvious solution, optimized only when there is a measured need.
- Is anything overkill? Where would readability beat a small perf gain?

**Conventions and structure** (`conventions`)
- Does it follow existing patterns? New patterns are only fine when no pattern exists yet.
- Would splitting into modules or namespacing help?

**Naming** (`naming`)
- Variables, parameters, and API endpoints get verbose, self-documenting names that read clearly
  to humans and LLMs. `wait_until_obs_is_saved=true`, not `wait=true`.

### Large diffs

If the diff is too big to read carefully in one pass, split the changed files across reviewer
subagents. Give each one the whole checklist and the verification rules (sections 2 and 3 of
`~/.agents/skills/standards-review/SKILL.md`), plus the literal `<base>` and `<head>` values. Do not hand out
one checklist category per subagent. Each reviewer needs every lens to judge the code it reads.

## 3. Verify every finding

Unverified findings waste the reader's time and teach them to ignore the review. Check each one
before it goes in the report:

- Check the file on the base (`git show <base>:<path>`) and only flag what the change introduced.
  A file missing on the base is new in this change. When the change inherited a problem from
  code it copied, say so instead of blaming the change.
- Count fan-outs from the arguments the call site actually passes, not the worst case the
  signature allows.
- Drop findings that go against repo convention or that cite code that doesn't exist.
- A guard on an impossible state is not dead code when the codebase prefers failing hard.
- For claims about an external library, CLI, or API, check its docs instead of relying on memory.
  If the docs don't settle it, drop the finding or mark it unverified.

Each finding that survives has a `file:line`, a concrete failure scenario or cost, and a fix.

## 4. Report

Rank findings most severe first, in the order of the section 2 categories (`correctness` first,
`naming` last), and use this shape:

```
1. [correctness] src/sync/runner.ts:88
   The retry loop returns [] after the last failed attempt, so callers treat a failed sync as
   "no rows".
   Fix: rethrow the last error after the final attempt.
```

If nothing survives verification, say so in one line. Do not pad the report with praise or with
findings you dropped.

## 5. Fix

With `--fix`, or when reviewing your own just-finished work:

1. Fix every confirmed finding.
2. Run the relevant tests, lint, and typecheck for the touched code.
3. Review the fixes with the same checklist. A fix can introduce its own issues.
4. Report what you fixed, and anything you skipped with the reason.

## 6. Post to a GitHub PR

`--comment` is the go-ahead to post. If the user asked for PR comments in plain words instead,
show the drafted review first unless they said to post it. Posting is visible to the whole team.

1. Confirm each anchor is an added line. In `git diff -U0 <base> <head> -- <path>`, a hunk header
   `@@ -a,b +c,d @@` marks new-file lines `c` through `c+d-1` as added (no `,d` means one line,
   `,0` means none). The finding's line must fall in one of those ranges. Findings without an
   added-line anchor go in the review body.
2. Start every comment body, and the review body, with the agent bubble (defined in
   the shared "Agent Bubble on Posted Comments" instructions) so humans know it was
   generated. In every inline finding comment the bubble text starts with `[<category>] ` using
   the finding's section 2 tag. The review body has no category tag.
3. Write the payload to a temp file outside the repo. In the example, `<agent bubble: ...>`
   stands for the bubble from your agent instructions file built around that text, plus any
   fallback markdown after its fence. The payload has this shape:

   ```json
   {
     "commit_id": "<head sha>",
     "event": "COMMENT",
     "body": "<agent bubble: summary of the review, plus findings that have no added-line anchor>",
     "comments": [
       { "path": "src/sync/runner.ts", "line": 88, "side": "RIGHT", "body": "<agent bubble: [correctness] ...>" }
     ]
   }
   ```

   Never type the bubble into the JSON by hand. Build each body file with the script from that
   section of your agent instructions file, then assemble the payload with `jq --rawfile` so
   backslashes, backticks, and newlines survive:

   ```bash
   jq -n --arg sha "<head sha>" \
     --rawfile review_body <review-body-file> \
     --rawfile comment_1 <comment-1-body-file> \
     '{commit_id: $sha, event: "COMMENT", body: $review_body,
       comments: [{path: "src/sync/runner.ts", line: 88, side: "RIGHT", body: $comment_1}]}' \
     > <payload-file>
   ```

   `event` stays `COMMENT`. Approving or requesting changes is the human's call.
4. Post all comments as one review, not one call per comment. `gh` fills `{owner}` and `{repo}`
   from the current repo:

   ```bash
   gh api --method POST repos/{owner}/{repo}/pulls/<n>/reviews --input <payload-file>
   ```

5. Report the review URL from the response (`html_url`).
