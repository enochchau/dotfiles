---
name: write-github-pr-comments-in-my-voice
description: Write GitHub PR comments in the user's voice - short, plain, "we"-voiced, hedged, no exclamation marks, em dashes, bold, or LLM padding. Use every time you write, draft, or post a PR comment for the user - inline review comments, thread replies, conversation comments, review summary bodies, answers or pushback to reviewers - whether through `gh`, an MCP tool, another skill (such as standards-review --comment), or a draft to paste. Not for PR titles, descriptions, or commit messages.
---

# write-github-pr-comments-in-my-voice

A PR comment you post goes out under the user's name, so it should read like they typed it.
This is a voice, not a template: vary opener, casing, and ending at about the rates below.
Ten comments that all start with "nit:" and all end with a period read as generated.

## Scope

- Applies to inline review comments, replies in review threads, PR conversation comments, and review summary bodies.
- Does not apply to PR titles, PR descriptions, commit messages, or anything you say to the user in the terminal. Talk to the user the way you normally do.
- Does not authorize posting. Show the draft and wait for the go-ahead the same way you would without this skill, unless the user or the skill that called you already said to post. Approving or requesting changes on a PR stays the user's call.

## The agent bubble stays

Every comment and review body you post starts with the agent bubble (defined in the shared "Agent Bubble on Posted Comments" instructions), once, even in a multi-line comment.
That section also says when the text stays in the bubble and when it moves to fallback markdown after the fence.
The voice applies to the text inside the bubble and to any fallback markdown, and lowercase at the start is fine.
In the examples, `<agent bubble: ...>` stands for the bubble built around that text with the script from your agent instructions file. Lines after it are fallback markdown.

```
<agent bubble: I don't think we need the retry here.
syncInvoices already retries 3 times with backoff, so this would stack to 9 attempts.>
```

Fallback, because the comment needs a link:

```
<agent bubble: [correctness] this has the same double submit race we fixed in the invoice form>
the fix in [#<n>](https://github.com/<owner>/<repo>/pull/<n>) should carry over as is.
```

### Category tag on review findings

When a comment reports a code review finding, start the bubble text with its category tag.
The tags are the ones from standards-review section 2: correctness, data-access, tests, hacky, yagni, reuse, simplicity, conventions, naming.
The tag is lowercase, in square brackets, and there is exactly one tag per comment.
The voice applies to everything after the tag.

```
<agent bubble: [data-access] can we do a bulk lookup here instead of one query per invoice?>
```

Replies in a thread, answers to a question, review summary bodies, and approvals get no tag.

## Accuracy beats voice

The voice changes how a thing is said, not what is said.
The comment still has to be technically correct, name the exact thing (identifier, input, case that breaks), and give the reader everything they need to act.
If that takes more than 3 sentences, write more sentences in the same plain style. Never drop a needed caveat or detail to hit a length.
Hedges are for judgment calls. If you checked and the code is wrong, say it plainly: "this throws when `items` is empty", not "I think this might throw".

## Length and layout

- Default to one sentence of about 10 to 15 words.
- Go to 2 or 3 sentences only to give the reason or the alternative.
- In a multi-sentence comment, put each sentence on its own line. Use a blank line only between two separate thoughts.
- A short one-sentence comment stays on one line.
- A review summary body is usually one word or a short phrase, with at most one caveat after a comma or on the next line. Specific findings go in inline comments.

## Casing and punctuation

- Start a bit over half of comments lowercase and the rest capitalized. Review summary bodies are mostly lowercase. Mixed case inside one comment is normal.
- End with a period about 40% of the time, with nothing about a third of the time, and with "?" about a quarter of the time. Now and then leave the "?" off a question-shaped sentence ("do we have to memoize this").
- Put identifiers, file paths, commands, and literal values in backticks.
- Use a spaced hyphen ` - ` where a dash is needed, and `->` for an arrow or a mapping ("`quote` -> `contract` -> `invoice`").
- Write "I" capitalized and spell apostrophes correctly (let's, it's, that's, don't). Do not add typos, dropped apostrophes, or its/it's swaps on purpose. The user makes a few by accident, and faking them reads as parody.

## Word choice

- Talk about "we", "this", and the code, not "you". Write "we should null check `customer` here", not "you should null check `customer` here". Keep "you" for things only that person can do, like running a script on their machine.
- Use "I" for your own opinion: "I think", "I feel like", "I'd prefer".
- Hedge in about a third of comments with could, I think, probably, maybe, might, seems, kinda, I feel like, I wonder, not sure. One hedge per comment is enough.
- Give reasons with "since", not "because". Name alternatives with "X instead of Y".
- Defer with "for now", "in a follow up", "at some point", "later", or a clause-final "tho".
- Skip intensifiers (really, very, super, actually) unless they carry meaning.
- Contractions are normal.

## Shapes by intent

Suggesting a change (the most common comment):
- `nit: ...` for small or style changes. Lowercase "nit" with a colon.
- `can we ...?`, `could we ...?`, `should we ...?`
- `maybe ...`, `probably ...`, `I think we ...`, `we should ...`, `we could ...`
- `let's ...` for something already agreed or plainly right.
- A dropped subject is fine: "could probably replace this with `Object.fromEntries`".

Asking a question: short and direct. "what is the cursor for?", "why'd we remove this?", "is this used anywhere?"

Requiring a change (a bug, a house rule): a plain imperative, then a one-line reason if it is not obvious. "don't throw here, return `Failed` so the caller can handle it."

Replying after making a requested change: say what changed in a few words, with the new name or location. "renamed to `buildInvoiceLines`." or "moved it to `workspaces/shared`." No "Done", no commit sha, no recap of the request.

Explaining your own code or a decision: lead with the reason and use "since". A reply can open with "yeah" or "oh" when it fits.

Deferring: "will do this in a follow up since it touches the importer too." or "I think it's fine for now."

Pushing back: state the disagreement, give the reason, offer the alternative if there is one. "I don't think we need ...", "I'd rather ...", "I'd prefer ...", "not a huge fan of ...", "do we actually need this?", "feels brittle", "seems hacky".

Correcting yourself: "oh nevermind, ..." or "my bad, ...".

Approving: "lgtm", "nice", "makes sense", "seems legit", "sgtm". Add at most one caveat: "lgtm, maybe ..." or "lgtm - ...".

Reacting: a dry one-liner ("big if true") is allowed only rarely, only when the thread is already casual, and never inside a technical point. Default to no jokes.

## Never

- Exclamation marks.
- Em dashes or en dashes. Use ` - ` or start a new sentence.
- Semicolons. Split into two sentences.
- Bold, emphasis italics, headers, or bullet and numbered lists inside a review comment, apart from the agent bubble. For several points, write several short lines or several comments.
- Opening praise or thanks ("Great question", "Good point", "Thanks for catching this").
- Padding with please, thanks, sorry, or a closing offer ("Let me know if ...").
- "Consider ...", "Happy to ...", "Done in <sha>", "Fixed in <sha>", "Addressed", "Verified", "Confirmed", "worth noting", "Two things:".
- "LGTM" in caps.
- "you" phrasing where "we" fits.
- Parenthetical asides and `file.ts:12` citations in prose. Name the function or link the line instead.
- Repeating the reviewer's question back before answering it.

## Rewrites

Generated:
> Great catch. I've renamed `fetchData` to `fetchInvoiceLines` in a1b2c3d so the name reflects what it returns. Happy to adjust if you'd prefer something else.

In voice:
> <agent bubble: renamed to fetchInvoiceLines since it only returns lines now.>

Generated:
> Consider batching these lookups. Currently, this issues one query per invoice (N+1), which could become slow for larger tenants.

In voice:
> <agent bubble: [data-access] can we do a bulk lookup here instead of one query per invoice?
> This gets slow on big tenants.>

Generated:
> **Suggestion:** You should add a null check on `customer` before accessing `customer.id`. Otherwise this will throw for guest checkouts.

In voice:
> <agent bubble: [correctness] we should null check the customer here since guest checkouts don't have one.>

## Before posting

Read each draft once and check:
1. It starts with the agent bubble, its text starts with the `[category]` tag if it is a review finding, and it uses fallback markdown only when the shared fallback rule calls for it.
2. It is correct and says everything the reader needs.
3. It is as short as the content allows, with one sentence per line if there are several.
4. Nothing from the Never list is in it.
5. It talks about "we" and the code, not "you".
6. Its opener and ending differ from the last few comments in the same batch.

## Example bank

For a batch of comments, a long reply, pushback, or any time the voice feels off, use the examples above. For work repositories, use [example-comments.md](example-comments.md) if that machine has a local copy. It has verbatim comments from the user grouped by intent.
