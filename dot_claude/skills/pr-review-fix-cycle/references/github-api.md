# GitHub calls for the review-fix cycle

Checked against `gh api --help` (gh 2.104) and GitHub's REST and GraphQL docs. Replace `<owner>`, `<repo>`, `<n>` with literal values. `gh api` also fills `{owner}` and `{repo}` from the current directory's repo, but literals are safer from a worktree with odd remotes.

Shell variables do not survive between tool calls. Resolve each value once, print it, and paste the literal into later commands.

## PR state

```bash
gh pr view <n> --repo <owner>/<repo> --json number,headRefName,headRefOid,baseRefName,isDraft,url
```

`headRefOid` is the full head sha. Compare it to the sha you reviewed or verified before posting.

## Anchors

An inline comment must sit on an added line on the right side of the PR diff:

```bash
git diff -U0 <base_sha>...<head_sha> -- <path>
```

A hunk header `@@ -a,b +c,d @@` marks new-file lines `c` through `c+d-1` as added. No `,d` means one line. `,0` means none. When the real fix belongs on a line the PR did not touch, anchor on the added line that causes the problem and name the other line in the body. A finding with no fitting added line goes in the review body.

## Existing agent reviews (duplicate check)

Agent comments carry the agent bubble (defined in your agent instructions file, section "Agent Bubble on Posted Comments"). The `startswith` below is the detection rule from that section.

```bash
gh api --paginate "repos/<owner>/<repo>/pulls/<n>/reviews?per_page=100" \
  --jq '.[] | select(.body | startswith("```text\n _")) | {id, commit_id, html_url}'
```

An agent review whose `commit_id` equals the current head sha means this round already posted. Stop and report.

## Post one review

Payload file, written outside the repo. In the examples, `<agent bubble: ...>` stands for the agent bubble from your agent instructions file built around that text, plus any fallback markdown after its fence. The payload has this shape:

```json
{
  "commit_id": "<full head sha>",
  "event": "COMMENT",
  "body": "<agent bubble: short summary, plus findings with no added-line anchor>",
  "comments": [
    { "path": "src/sync/runner.ts", "line": 88, "side": "RIGHT", "body": "<agent bubble: [correctness] ...>" }
  ]
}
```

Never type the bubble into the JSON by hand. Build each body file with the script from that section of your agent instructions file, then assemble the payload with `jq --rawfile` so backslashes, backticks, and newlines survive:

```bash
jq -n --arg sha "<full head sha>" \
  --rawfile review_body <review-body-file> \
  --rawfile comment_1 <comment-1-body-file> \
  '{commit_id: $sha, event: "COMMENT", body: $review_body,
    comments: [{path: "src/sync/runner.ts", line: 88, side: "RIGHT", body: $comment_1}]}' \
  > <payload-file>
```

- `body` is required when `event` is `COMMENT`.
- Leaving `event` out creates a PENDING review nobody else sees. Always send `COMMENT`. Never `APPROVE` or `REQUEST_CHANGES`.
- Multi-line comments add `start_line` and `start_side: "RIGHT"`, both on added lines.

```bash
gh api --method POST repos/<owner>/<repo>/pulls/<n>/reviews --input <payload-file>
```

The response has `id` and `html_url`. Report `html_url` exactly. On a 422, fix the bad anchor and retry the whole review once. Never post comments one at a time instead.

Check the posted count:

```bash
gh api "repos/<owner>/<repo>/pulls/<n>/reviews/<review_id>/comments?per_page=100" --jq length
```

## List review threads

```bash
gh api graphql --paginate --slurp \
  -F owner=<owner> -F repo=<repo> -F number=<n> \
  -f query='
query($owner:String!, $repo:String!, $number:Int!, $endCursor:String) {
  repository(owner:$owner, name:$repo) {
    pullRequest(number:$number) {
      reviewThreads(first:100, after:$endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id isResolved isOutdated path line viewerCanResolve
          comments(first:50) {
            nodes { fullDatabaseId author { login } body url createdAt }
          }
        }
      }
    }
  }
}' | jq '[.[].data.repository.pullRequest.reviewThreads.nodes[]]'
```

`--slurp` wraps every page in one array, and `gh` refuses `--slurp` together with `--jq`, so pipe to `jq`.

- `id` (`PRRT_...`) is the thread id for resolving.
- The first comment's `fullDatabaseId` is the REST comment id for replying. `databaseId` no longer exists on review comments, so use `fullDatabaseId`. It comes back as a string.
- Ours are threads whose first comment body carries the agent bubble. Match on the detection rule from that section of your agent instructions file (jq: `startswith("```text\n _")`). Read every reply in the thread. A human reply that disagrees means do not resolve.
- `isOutdated: true` only means the line moved. It proves nothing about a fix.

## Reply on a thread

`<reply-body-file>` holds the agent bubble from your agent instructions file, its text starting with `[fix] <what changed>`. Always pass the body from the file, never inline with `-f`.

```bash
gh api --method POST repos/<owner>/<repo>/pulls/<n>/comments/<comment_id>/replies \
  -F body=@<reply-body-file>
```

`<comment_id>` must be the thread's top-level comment (the first comment's `fullDatabaseId`). Replies to replies are not supported. The response's `in_reply_to_id` should equal `<comment_id>`, and `html_url` is the reply link.

## Resolve a thread

```bash
gh api graphql -F threadId=<PRRT_id> -f query='
mutation($threadId:ID!) {
  resolveReviewThread(input:{threadId:$threadId}) { thread { id isResolved } }
}'
```

Confirm the response says `"isResolved": true`. Resolve only threads you fixed. Never touch a thread that is not ours, and never unresolve.
