# Example comments

Real comments, grouped by what the comment is doing.
The wording is verbatim, except that names of packages, tables, products, and features are replaced with neutral ones.
Read them to hear the voice before you write.
Do not reuse their facts or paste them in. Write new text that sounds like them.
The wording is the user's own, so a few have the user's lowercase "i" or a casual abbreviation. Do not copy those on purpose.
Each blockquote is one comment. Lines inside a blockquote are real line breaks.

## Contents

- Suggestion: optional or hedged change
- Question: wants information
- Request: a change that is not optional
- Explanation: context, usually about own code
- Acknowledgement: agreed, deferred, or self-corrected
- Pushback: disagreeing or defending
- Approval: inline approval or review summary body
- Reaction: rare one-line humor

## Suggestion

> nit: use `Temporal` instead of `Date`

> can we do this data mutation on the backend instead

> Can we do this in 1 db call instead of many?

> nit: could this be a single db query instead of an application level join?

> maybe batch write?

> we should probably be using `Decimal` instead of raw JS numbers

> I feel like react has this built in as a hook somewhere, maybe like `useDeferredValue`?

> nit: Could we use `Money.split` here so we don't have to deal with extra pennies

> should we hard error if we have duplicates? Could create some hard to track down bugs.

> feels brittle, can we derive this type from an API type so if we remove a field from the backend, this doesn't silently break?

> we probably want to check that `minHeightWhenEmpty` is a string, otherwise we could get something like `calc(undefined + 42px)` in the worst case.

> Probably doesn't matter that much but we could also check against the tenant's timezone in `config.settings.timezone` instead of defaulting to UTC.

> maybe yagni but we could return the full entity data here since we've already looked it up instead of just the ids.

> nit: maybe turn this into a reusable hook since it seems like a common pattern for any of our tables where you can click on a row to open the panel.

> can we make the cache invalidation finer grained by using the args so we only invalidate the flow that's being edited?
> Or do we have to do it this way since this is what the FE expects?

## Question

> what is the cursor for?

> why'd we remove this?

> are we intentionally removing the hotkey?

> do we have to memoize this

> Do we even need these 2 on this query? Only case would be if eid isn't unique.

> is there a future where we may need to paginate this?

> would we get spammed on a boot loop?

> do we have to add an index for any of the queries in the union?

> kinda wondering why they're different database records since they're 1:1

> what exactly are we doing here? Is it like filling in FK stub data?

> Are we unable to use `Decimal` directly? Just wondering, it's fine if we can't.

## Request

> don't throw errors, use `@acme/results` package for error propagation.

> Don't default to USD. Could be bug prone and end up showing the wrong currency.

> Let's use `@acme/money` for this instead of reimplementing.

> Let's change this to "Refund Date"

> remove this

> remove search as well since we don't need it

> We shouldn't need to wrap this in another callback. `refreshWorkflows` is just an alias to `mutateWorkflows`.

> callbacks that only wrap a setState don't have to be memoized.

> we should move these definitions to the backend and GET them from the API.

> We don't need this test since any other test that "enables accruals" will already test this path.

## Explanation

> a new transaction is created on each iteration

> `ICellRendererParams` doesn't type data. Newer versions of AGGrid do provide a generic parameter for the type to type the `data` property but our version doesn't.

> We can't join on `employee_records` since the department "column" is at `data.department` for the employees table and clickhouse doesn't allow joining on dynamic types

> Will eventually turn these into currency inputs, but just gonna leave as number for now since the currency input PR isn't merged yet in the UI repo.

> yeah this stuff is like from 2 migrations ago at this point. If we haven't changed it yet, it can probably be left alone for the time being.

> We haven't figured out a good workflow around posting yet. For now, I only want to expose a minimal UI for our internal testing purposes. We can flesh this out as we find more use cases to figure out the correct workflow.

> I think that was to look up the contract/company using a tool.
> Then the agent looks up the quote from the contract/company id.
>
> I'll add company name as a search term here since we already look it up in the query.

## Acknowledgement

> Ignore

> will do this in a follow up since it would change a bunch of other stuff not related to this pr

> I got lazy. I can do this in a follow up to update the argument values jsonb schema and then update everything downstream

> ok let me fix that

> fair enough, I'll find some time to deprecate the API money stuff.

> Fair, files uploaded in the agent chat are in S3 so this could be changed to that file reference ID.

> Makes sense, I was using "selling a Fixed Asset" as my example when working through this PR but other situations, entity<>entity should be supported. Will remove this comment.

> nevermind, seems like we're doing these operations on the backend

> oh nevermind, this can include arbitrary input

> actually probably not needed since this isn't user facing.

> oh huh it does, my bad

## Pushback

> I think it's fine for now. I need to eventually refactor this inngest function to just be a regular HTTP request.

> I don't think we want to make any functional changes to the job queue just yet.

> I feel like we should leave existing code as is since at some point in the past we've verified that the memoization is correct.

> I think I'd prefer to pin this since I don't want random breakage to occur if we have breaking changes in the ui repo that somehow makes its way here unintentionally.

> I don't quite like this work around. We could inject the env var in the `pnpm smoke-test` script instead.

> So if the store isn't global, why use a store instead of React state?

> Feels like an anti-pattern to use a global store library to manage state in a React Context.
> Is there a performance reason for this?

> seems pretty hacky.

> We only create agents at the top level global scope right now, so there's nowhere for the Result to propagate to so we should throw Error and crash the server on first start.
>
> In the future, we might allow programmatically creating the Agent definitions in which case, we would have somewhere to propagate the Result object to, like returning 500 to the client.
>
> I think the usage and comments are clear on this.

## Approval

> lgtm

> nice

> makes sense

> seems legit

> sgtm

> looks correct to me

> nice, avoids db migration

> lgtm - is this part 1 of a larger refactor?

> lgtm, some db queries could be run in parallel with `Promise.all` but we can optimize for that later.

> lgtm, didn't dig too much into the logic in the `Consolidation` class but the outline in the document was sound.

> Sounds good, we can leave it for now to get this out the door.

> lgtm
> I just wanna make sure dashboard routes don't always appear when the agent invokes the page context tools.

## Reaction

> Linter go brrr

> big if true

> lmao wth

> rubber stamp

> big codex moment

> huh?

> we're not allowed to have dark mode until we ipo
