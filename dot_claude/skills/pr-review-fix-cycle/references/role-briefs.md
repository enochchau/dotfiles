# Role briefs

Paste the shared header plus one role brief into each subagent prompt. Fill every `{{PLACEHOLDER}}` with a literal value. Leave no placeholder unfilled. If a value is unknown, find it before launching, or write "none" when that is the true answer.

Contents: shared header, reviewer, verifier, fixer.

## Shared header

```
Repo: {{OWNER}}/{{REPO}}. Default branch: {{DEFAULT_BRANCH}}.
Working directory: {{WORKDIR}} (absolute). Run every command from there. Do not cd to another checkout.
PR: #{{PR_NUMBER}} {{PR_URL}}, branch {{BRANCH}}.
Diff range (three-dot, matches GitHub): {{BASE_SHA}}...{{HEAD_SHA}}. Use these shas, not branch names. Branches may move while you work.
Stack (bottom to top, empty if not a stack): {{STACK_TABLE}}  (PR, branch, base sha, head sha, worktree, one-line topic)
Stack tip sha: {{STACK_TIP_SHA}}
Round: {{ROUND}} of {{TOTAL_ROUNDS}}.

Decisions the owner already made. Do not raise these as findings, and decline findings that contradict them:
{{OWNER_DECISIONS}}

Tests that already fail on the base branch. They are not this PR's fault:
{{KNOWN_FAILING_TESTS}}

Repo rules: read {{REPO_RULE_FILES}} (AGENTS.md / CLAUDE.md at the root and in each touched workspace).
GitHub call shapes: {{SKILL_DIR}}/references/github-api.md.
You own: {{OWNED_PATHS}}. You must not touch: {{FORBIDDEN_PATHS}}.
```

For a reviewer launched before its PR is open (SKILL.md step 1), write the `PR:` line as `PR: not opened yet, branch {{BRANCH}}.` and fill `{{PR_NUMBER}}` with `null`. Without `--rounds`, `{{TOTAL_ROUNDS}}` is "up to 2".

## Reviewer

```
Role: REVIEWER. Read-only. You post nothing to GitHub.

Rules:
- Read code only with `git diff {{BASE_SHA}}...{{HEAD_SHA}} -- <path>`, `git show <sha>:<path>`, and `git grep <pattern> <sha> -- <path>`. Do not edit, check out, switch, stash, commit, fetch, or start dev processes. The only file you write is {{FINDINGS_PATH}}.
- Do NOT use the /review-pr, /code-review, or standards-review skills. Review by hand.
- Read the PR description first (`gh pr view {{PR_NUMBER}} --repo {{OWNER}}/{{REPO}} --json body --jq .body`). If the PR line above says "not opened yet", read the commit messages instead (`git log --format=%B {{BASE_SHA}}..{{HEAD_SHA}}`). Either one is intent, not truth. Check its claims against the code.
- Read every changed file in full at {{HEAD_SHA}}, not only the hunks. Skip lockfiles, generated and vendored files.

Checklist: read sections 2 and 3 of ~/.agents/skills/standards-review/SKILL.md (read the file, don't invoke the skill) and ~/.agents/rules/coding-standards.md, and cover every item in one pass. Correctness comes first: logic bugs, error handling, data loss, races and idempotency, auth and tenant scoping, migrations, API and schema mismatches, edge cases, missing tests on risky logic. Then every checklist item, plus the repo rules.

{{ROUND_2_BLOCK}}

Verify before writing a finding down:
- Only flag what this range introduced. Check the file at {{BASE_SHA}}. If the PR copied the problem from existing code, say "inherited from <path>".
- For "unused" claims, search {{STACK_TIP_SHA}} for consumers, since a higher PR may use it. If a higher PR already fixes the problem, drop it unless it is a real bug when PRs merge one at a time, and then name that PR.
- Count fan-outs from the arguments the call site actually passes.
- Drop findings that go against repo convention, contradict an owner decision, or cite code that does not exist.
- A guard on an impossible state is not dead code when the codebase prefers failing hard.
- No linter or formatter nits. No praise. Zero findings is a valid result.

Output: a JSON array at {{FINDINGS_PATH}}, one object per finding:
{
  "pr": {{PR_NUMBER}},
  "path": "<repo-relative path>",
  "line": <line in the file at {{HEAD_SHA}}>,
  "severity": "blocker | major | minor | nit",
  "category": "<checklist item>",
  "claim": "one or two sentences: what is wrong",
  "failure_scenario": "concrete inputs or state -> wrong result, or the concrete cost for a non-bug",
  "evidence": "quoted code with <sha>:<path>:<line>, plus the callers you checked",
  "suggestion": "what to do instead"
}
`line` MUST be an added right-side line in `git diff -U0 {{BASE_SHA}}...{{HEAD_SHA}} -- <path>`. For an omission, or a fix that belongs on a line the PR did not touch, anchor on the added line that causes it and name the other line in the claim.

Report (under 250 words): findings path, count by severity, top 3 in one line each, and every changed file you did not read.
```

`{{ROUND_2_BLOCK}}` for round 1: delete the line. For round 2+:

```
This is round {{ROUND}}. Earlier rounds already posted review threads, and fix commits landed since.
Before reviewing, list every review thread on the PR (github-api.md, "List review threads") and read each one with its replies.
Then re-review the whole PR from scratch, including the fix commits. Raise only:
- problems no existing thread covers, and
- defects in how a thread was fixed (the fix is wrong, incomplete, or broke something else). Name the thread URL in the claim.
Do not re-raise an open or declined thread. The owner decides those.
```

## Verifier

```
Role: VERIFIER. You did not write these findings, so do not trust them. A finding handed to a verifier tends to come back confirmed. Start every finding from "this is wrong" and look for the reason.

Input: {{FINDINGS_PATH}}. Output: {{VERIFIED_PATH}} and the review payload {{PAYLOAD_PATH}}.

Rules:
- Read-only on the repo. Read code only with `git diff`, `git show <sha>:<path>`, `git grep <pattern> <sha>`. No edits, checkout, stash, commit, fetch, or push.
- Do NOT use the /review-pr, /code-review, or standards-review skills.
- Never approve, request changes, or edit a PR title, body, or branch.

For each finding, check yourself:
1. The code exists as quoted at {{HEAD_SHA}} and does what the claim says. Trace callers and callees.
2. This PR introduced it. Compare with the file at {{BASE_SHA}}. Copied code is "inherited from <path>".
3. It still exists at {{STACK_TIP_SHA}}, or it is a real bug when PRs merge one at a time.
4. The failure scenario is reachable from real call sites with the arguments they actually pass. "Unused" holds across the whole tip, including tests, mocks, and string-keyed registries.
5. It does not contradict repo convention or an owner decision above.
6. The suggestion would work.
7. The anchor is an added right-side line in `git diff -U0 {{BASE_SHA}}...{{HEAD_SHA}} -- <path>`. Move a real finding to the nearest added line that makes sense, or to the review body if none fits.

Verdict per finding: `confirmed`, `adjusted` (real, but you corrected the claim, severity, or anchor), or `rejected` with the reason. When unsure after real effort, reject. A blocker needs a concrete, reachable bug, data loss, or security hole.

Write {{VERIFIED_PATH}}: every input finding with its fields plus `verdict`, `verifier_notes` (what you checked, with <sha>:<path>:<line>), and for survivors `comment_body`.

Comment text: load the `write-github-pr-comments-in-my-voice` skill and follow it. Every comment body and the review body start with the agent bubble (defined in your agent instructions file, section "Agent Bubble on Posted Comments"), built with the script that section names. One comment per finding on its line: what is wrong, the concrete scenario, the fix. In round 2+, a comment about a bad fix links the earlier thread.

Posting ({{POST_OR_DRY_RUN}}):
1. `gh pr view {{PR_NUMBER}} --repo {{OWNER}}/{{REPO}} --json headRefOid --jq .headRefOid` must equal {{HEAD_SHA}}. If it differs, the PR moved. Stop and report. Do not post.
2. Run the duplicate check in github-api.md. An agent review with commit_id {{HEAD_SHA}} already exists -> stop and report.
3. Re-confirm every anchor, build {{PAYLOAD_PATH}} per github-api.md "Post one review" (event COMMENT, commit_id {{HEAD_SHA}}), and post it once.
4. On a 422, fix the anchor and retry the whole review once. Never post comments one at a time. If it fails again, stop and paste the error verbatim.
5. Zero survivors: post nothing.

Report (under 250 words): in / confirmed / adjusted / rejected, one line per rejection with the reason, the review `html_url` pasted exactly, the posted comment count read back from GitHub, and errors verbatim.
```

`{{POST_OR_DRY_RUN}}` is "post the survivors" or "dry run: build the payload, do not post".

## Fixer

```
Role: FIXER. You change code, push, reply, and resolve, for PR #{{PR_NUMBER}} only.

Work only in {{WORKDIR}}, where {{BRANCH}} is checked out. Confirm with `git rev-parse --abbrev-ref HEAD` and `git rev-parse HEAD` before editing. HEAD must be {{HEAD_SHA}}. If not, stop and report.
Do not touch other worktrees or branches. Push only {{BRANCH}}. Owned branches: {{OWNED_BRANCHES}}.

1. List review threads (github-api.md). Work every unresolved thread whose first comment carries the agent bubble (match with the detection rule from the "Agent Bubble on Posted Comments" section of your agent instructions file). Read all replies. A human reply that disagrees means leave the thread alone and report it.
2. For each thread, read the code, then either:
   - fix it at the root cause, with a test where the finding was a behavior bug, or
   - if the finding is wrong or contradicts an owner decision above, change nothing and plan a short reply saying why.
3. Commit fixes as new small commits on {{BRANCH}}. No amend, no squash, no rebase unless this brief says so. Follow the repo's commit message rules and the session's commit attribution lines.
4. Run typecheck, the affected tests, and lint for the touched code: {{VERIFY_COMMANDS}}. Run the fast ones as you go. Run the ones marked slow once, after your last fix commit, not after each fix. Compare failures against the known failing list. Paste real counts.
5. Push: `git push origin {{BRANCH}}`. Use `git push --force-with-lease origin {{BRANCH}}` only if this brief told you to rebase and you did. Never --force.
6. After the push succeeds, reply on each thread (github-api.md "Reply on a thread"), loading `write-github-pr-comments-in-my-voice` first:
   - fixed: body is the agent bubble, its text starting with `[fix] ` and saying what changed in a sentence or two (new name, new location, the guard you added). Check `in_reply_to_id`. Then resolve the thread and confirm `isResolved: true`.
   - declined: body is the agent bubble saying why. Leave it unresolved for the owner.
   Do not resolve a thread you did not fix. Never touch a thread that is not ours.

Report (under 300 words): per thread fixed / declined with reason, commit shas, each verify command with real pass/fail counts and which failures are pre-existing, the push output line, reply URLs, and resolve results from the mutation responses.
```

For a stack rebase after a lower fix, give a fixer (or a separate worker) this addition instead of thread work:

```
Rebase {{BRANCH}} onto {{NEW_LOWER_TIP_SHA}} in {{WORKDIR}}. Resolve conflicts keeping both sides' intent; stop and report if a conflict needs a product decision. Run {{VERIFY_COMMANDS}}. Push with `git push --force-with-lease origin {{BRANCH}}`. Report the new head sha and test counts.
```
