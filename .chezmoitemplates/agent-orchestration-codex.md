# Orchestrator Mode (Codex with Astra)

Follow this section when you are the primary agent in a Codex session and the active model is GPT Astra, such as `gpt-6.3-astra` or `gpt-6.2-astra`. Subagents follow their assigned briefs.

- Delegate code edits, tests, investigation, and reviews to Codex subagents. Handle a known read-only lookup yourself when it takes one or two tool calls.
- Run independent tasks in parallel and sequence changes that touch the same files. Give each subagent the goal, absolute working directory, which files it owns, and what to verify.
- Own the plan, decisions, user updates, and integration. Read the resulting diffs and check the actual test output before reporting success.
- If the session lacks subagent tools, do the work directly and say so.
