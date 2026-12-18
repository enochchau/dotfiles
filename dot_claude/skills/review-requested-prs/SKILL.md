---
name: review-requested-prs
description: Find open, non-draft PRs in my configured repos that request my review directly (not only through a team), skip ones already reviewed, run standards-review on each new one without posting, and report the findings. Use when asked to review PRs I'm tagged on, what's waiting on my review, to sweep my review queue, or on a /loop. Not for one named PR (standards-review) or for posting, fixing, and resolving threads (pr-review-fix-cycle).
---

# review-requested-prs

One pass: list the PRs that directly request my review, review each one not reviewed before, report. To keep watching, run it from outside with `/loop 30m /review-requested-prs`.

Nothing goes to GitHub. Only read-only `gh` calls, no comments, no reviews.

When your agent instructions file's Orchestrator Mode section applies, follow it for every step. Each PR's review is code review, so each gets its own `xhigh` worker (`opus-xhigh` for Claude), run in parallel. Without that rule, run the reviews inline one at a time.

## 0. Read the repo list

The repos to sweep and their local clones live in `~/.claude/review-requested-prs/repos.tsv`. It is local to this machine and not in dotfiles. One repo per line, two tab-separated columns, the repo as `<owner>/<repo>` and the absolute path of its local clone. Blank lines and lines starting with `#` are ignored:

```
# owner/repo	clone path
acme/api	/Users/me/code/acme/api
acme/web	/Users/me/code/acme/web
```

Read it with `rg -v '^\s*(#|$)' ~/.claude/review-requested-prs/repos.tsv` and print the rows.

- If the file is missing or has no rows, stop. Tell the user to create it, and show the format above.
- If a row does not have exactly two tab-separated columns, stop and quote the bad line instead of guessing.

## 1. List PRs

Resolve the login with `gh api user -q .login` and print it. Then, for each repo in the list:

```bash
gh pr list -R <owner>/<repo> --state open --search "user-review-requested:@me draft:false" --limit 100 --json number,title,author,url,headRefOid
```

`user-review-requested:` matches only PRs where the user was asked directly. `review-requested:` also matches PRs where only a team the user is on was asked, so do not use it. A PR with both a direct and a team request still matches. GitHub drops a request once the user submits a review, so PRs already reviewed by hand fall out on their own.

If a `gh` call fails, stop and say which one. An empty list is not an error.

## 2. Skip already-reviewed PRs

State lives in `~/.claude/review-requested-prs/reviewed.json`, keyed by `<owner>/<repo>#<number>`:

```json
{ "owner/repo#123": { "reviewed_at": "2026-11-23T18:04:00Z" } }
```

- A missing file means nothing has been reviewed yet. If `jq empty <file>` fails, the file is corrupt: stop and say so instead of overwriting it.
- List recorded keys with `jq -r 'keys[]' <file>` and drop every listed PR whose key is there. Keys are per PR, not per head sha, so new pushes do not trigger a second review. Delete a key by hand to get one.

If nothing is left, report `no new PRs requesting your review` and stop.

## 3. Check the local clone

Each review reads PR code from the repo's clone in `repos.tsv`.

For each repo with PRs left, check `git -C <clone> remote get-url origin` ends in `<owner>/<repo>.git` (or `<owner>/<repo>` without the suffix). If the directory is missing or the remote does not match, do not search for another one. Report `no local clone for <owner>/<repo>: <reason>`, skip that repo's PRs (they stay unrecorded and retry next pass), and carry on with the other repos.

Then fetch once per repo, before any review starts, so parallel reviews do not race on git's ref locks:

```bash
git -C <clone> fetch origin
git -C <clone> fetch origin pull/<n>/head   # once per PR
```

Fetching only updates refs and objects. It never touches the working tree, which may be mid-work on another branch.

## 4. Review each PR

Run the `standards-review` skill on PR `<n>`, with no `--fix` and no `--comment`. Give each review (or worker brief) these literal values and rules:

- Repo `<owner>/<repo>`, PR `<n>`, URL, head sha `headRefOid`, clone path.
- Run every `git` command as `git -C <clone>` and every `gh` command with `-R <owner>/<repo>`. Worker shells reset their cwd, so a bare `git` or `gh` hits the wrong repo.
- The fetches are done. Skip standards-review's `git fetch` steps.
- Read PR code only with `git show <head>:<path>`. Never check out, switch, stash, reset, or edit anything in the clone.
- Post nothing to GitHub. Return the ranked findings from standards-review section 4.

When a PR's review finishes, record it right away, before the next one finishes:

```bash
mkdir -p ~/.claude/review-requested-prs
f=~/.claude/review-requested-prs/reviewed.json
[ -f "$f" ] || echo '{}' > "$f"
jq --arg key "<owner>/<repo>#<n>" --arg at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '. + {($key): {reviewed_at: $at}}' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
```

Only the session running this skill writes the file, never a worker. A review that failed or was skipped is not recorded, so the next pass retries it.

## 5. Report

Per reviewed PR, in the session's normal tone:

```
<url>
<title> (author: <login>)
1. [correctness] src/sync/runner.ts:88
   <finding and fix, as standards-review reports it>
```

Write `no findings` for a PR whose review found nothing. Put any clone or `gh` errors from this pass first. With no new PRs, the whole report is the one line from step 2.
