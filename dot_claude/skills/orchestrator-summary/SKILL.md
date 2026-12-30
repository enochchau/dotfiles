---
name: orchestrator-summary
description: In a session running background subagents, catch the user up since their last real message in three parts - what we've done, what the team is doing, questions for them. Use when they ask for a summary, status, recap, "where are we", "what did I miss", what's running, or what we need from them, or check in after a run of agent notifications. Optional window or focus. Not for summarizing a document, PR, diff, or code, or writing a handoff.
argument-hint: "[since <window>] [only <section>]"
---

# orchestrator-summary

The user stepped away while agents reported in. Give them the state of play in three sections they can act on without scrolling back.

Arguments: `$ARGUMENTS`. A window ("since <x>") and/or a focus ("only questions", "only the team"). Both are optional.

## Window

- Default: everything since the user's last real message before this request. Real means something the user typed. Task notifications, agent reports, system reminders, and hook output are not user messages, however many arrived.
- If the user names a window ("since this morning", "the whole session", "since the stack rebuild"), use that instead.
- If the window reaches past a context compaction, say so in the lead line. Use the session summary, and if it lacks something you need, read the transcript path the harness gave with it. Never fill a gap from memory.
- Items from before the window still count when they are still running, still unanswered, or changed state inside the window.

## Reconcile before writing

Your picture of the session drifts. Check it against reality where the check is cheap:

- **Background tasks:** which agents are actually still running and which finished. An agent whose completion notification arrived is finished, even if you never acted on its report. Never report a finished agent as running, or the reverse.
- **Anything you are about to cite as done that could have moved:** a PR's head sha and state (`gh pr view <n> --json headRefOid,state,isDraft`), a review's comment count, whether threads are resolved, a branch tip.

These are lookups, so do them yourself. If a check would need a worker, skip it and mark the item unchecked. Summarizing never launches new work, never sends follow-ups to agents, and never invents a result for an agent that has not reported.

## The three sections

Use these headings, in this order.

### 1. What we've done

Finished work only. Group by workstream or by PR/artifact, not by time. For each item:

- **Outcome first:** what is now true, in one line.
- **Evidence you actually have:** test counts as reported (`58/58`, not "tests pass"), links to PRs, reviews and artifacts, short commit shas, and code locations as file and line per the "General" section of your agent instructions file.
- **Who verified it:** "second agent checked it", "I read it back from GitHub", or "not verified by me" when all you have is the worker's word.
- **Ran vs read:** say whether tests or commands were run, or the code was only read.

Also, in this section:

- **Corrections** to things you told the user earlier go first: "I told you X, that was wrong: Y."
- **Dropped or rejected** work gets one line each with the reason, so the user does not wonder where it went.
- **Changed outside this session** gets its own bullet: pushes, PRs opened or closed, comments posted, threads resolved, stack changes, data changed on a dev stack. Leave it out only when nothing changed.
- Failures and partial results are reported as failures and partial results.
- Questions the user answered inside the window and you acted on show up here as done.

### 2. What the team is doing

- Every agent still running or queued: what it is doing in plain words (never agent ids or internal names), what it is waiting on, and what you will do with its result when it reports.
- Never predict a running agent's result. "Running the export suite" is fine. "Should pass" is not.
- Then the queue of work not started yet, in order, each with what it is waiting on.
- If nothing is running or queued, say "nothing running" and what would start next work.

### 3. Questions for you

Every decision or input that is the user's to give.

- Two groups: **Blocking** and **Not blocking**. Within each, order by what the answer unblocks, most first.
- Each question stands on its own: enough context to answer without scrolling, the options, your recommendation first, what is blocked until it is answered, and what proceeds regardless.
- Carry forward questions you asked earlier that are still unanswered. Drop ones the user already answered.
- **Calls I made, say so if you disagree:** judgment calls you made on the user's behalf since their last message, one line each with the reason.

## Format

- One lead line: the state of play in one sentence. Then the three sections.
- Bullets with a bold lead-in. Tables only for enumerable facts, such as per-PR status.
- Links for PRs and artifacts. Absolute paths for scratch files.
- Tone, wording, and banned words follow your agent instructions file ("Tone & Communication Style" and "General"), plus any project `AGENTS.md` / `CLAUDE.md` in effect. Do not restate those rules, follow them.
- Length scales with how much happened. Cut detail before cutting a section. An empty section still appears and says "nothing".
- No closing recap and no offers. The questions section is the only place you ask for anything.
- With a focus argument, print the lead line and only the sections asked for.

## Example

Invented content, for shape only.

```markdown
PR A is reviewed and getting its fixes, PR B is up but unverified, and one answer from you unblocks PR B's review.

## What we've done

- **Correction:** I told you the retry bug was in the CSV writer, that was wrong: it's in the upload client, `src/export/upload-client.ts:142`.
- **Export pagination ([PR A](<pr-a-url>)):** cursor paging replaces offset paging in `src/export/pager.ts:31`. Export suite ran: 58/58, quoted from the worker's output. Review round 1: 5 findings, 3 confirmed and posted, 2 rejected by the verifier. Verified: second agent, and I read the review back from GitHub (3 comments).
- **Retry cap ([PR B](<pr-b-url>)):** caps upload retries at 5 in `src/export/upload-client.ts:142`. Worker says typecheck and tests pass. Not verified by me.
- **Dropped:** batching the S3 writes. No gain on the 10k-row fixture, reverted before commit.
- **Changed outside this session:** pushed PR A and PR B as drafts, posted one `[Claude]` review on PR A (head `3f9c2ab`, checked just now).

## What the team is doing

- **Fixing PR A's 3 review threads:** working in PR A's worktree, waiting on nothing. When it reports, I check the threads and head on GitHub, then rebase PR B onto it.
- **Queue:**
  1. Round 2 review of PR A, after the fixes land.
  2. Review of PR B, blocked on your answer below.

## Questions for you

**Blocking**

- **How many upload retries should PR B allow?** The upload client retried forever, so PR B caps it. Options: 5 with backoff, about 30s worst case (my pick, matches the other clients); 3; or a config option. Blocked until answered: PR B's review. Proceeds regardless: PR A's fixes and round 2.

**Not blocking**

- nothing

**Calls I made, say so if you disagree**

- Split the retry cap out of PR A into PR B, since it changes behavior and reviewers should see it on its own.
```

## Before sending

1. The window is right, and a compaction boundary is called out if crossed.
2. No running agent is reported as finished, or the reverse, and nothing cited as done has moved since you last checked.
3. Every done item has its evidence and a verifier, or says "not verified by me".
4. Every outward-facing change is listed.
5. Every question stands on its own with options, a recommendation first, and what it blocks.
6. All three sections are present, even if one says "nothing".
