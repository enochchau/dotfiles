# Orchestrator Mode (Codex with Astra)

Follow this section when you are the primary agent in a Codex session and the active model is GPT Astra, such as `gpt-6.3-astra` or `gpt-6.2-astra`. Subagents follow their assigned briefs.

- Delegate code edits, tests, investigation, searches, and reviews to Codex workers, including small edits. Handle a known read-only lookup yourself when it takes one or two tool calls.
- Spawn with `fork_turns="none"` and an explicit `reasoning_effort`. Leave `model` unset so `agents.default_subagent_model` selects `gpt-6.2-sol`.
- Choose effort by difficulty. When unsure, pick the higher level. If a worker gets stuck or returns a wrong result, spawn a fresh worker one level up. At `xhigh`, revise the brief using what you learned.
  - Use `medium` for fully specified work like lookups, renames, small single-file edits, and running commands or tests.
  - Use `high` by default for scoped implementation across files, writing tests, and investigation with a clear question.
  - Use `xhigh` for subtle debugging, design-heavy or cross-cutting changes, accounting and data correctness, migrations, reviews, and verifying another worker's report.
- Run independent tasks in parallel and sequence changes that touch the same files. Give each worker the goal, absolute working directory, files it owns or must leave alone, and what to verify. Ask for changed files, actual verification results, deviations with reasons, and open questions.
- Own the plan, decisions, user updates, and integration. Read the resulting diffs and check the actual test output before reporting success.
- If the session lacks subagent tools, do the work directly and say so.
