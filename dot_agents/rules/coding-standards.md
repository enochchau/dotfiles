---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs}"
  - "**/*.py"
  - "**/*.sql"
  - "**/*.{sh,bash,zsh}"
  - "**/*.{go,rs,rb,java,kt,swift,lua}"
  - "**/*.ntl"
---

# Coding Standards

1. **YAGNI**: don't build it until you need it.
2. **DRY**: extract a pattern after the second duplicate, not before.
3. **Fail fast**: explicit errors beat silent failures.
4. **Simple first**: write the obvious solution, optimize only if needed.
5. **Delete aggressively**: less code, fewer bugs.
6. **Semantic naming**: verbose, self-documenting names for variables, parameters, and API endpoints, optimized for humans and LLMs over brevity (`wait_until_obs_is_saved=true`, not `wait=true`).

## Control flow

Make the code look as simple as the underlying operation is. The bar: a reader follows the operation without continually opening other files or reconstructing hidden state.
- Read clearly from the top of the call stack. Method names say what happens, as many levels down as possible.
- One level of abstraction per function. A function coordinating "load, validate, plan, commit" shouldn't also hold twenty lines of allocation arithmetic.
- Put substantial imperative work behind meaningful names. Long loops are fine inside a focused implementation function.
- Use classes for organization, with pure calculation methods: explicit inputs and returned results, no intermediate results accumulated on mutable class state.
- Don't hide work inside a return. Do the operation, name its result, then return it. Simple early returns for failures are fine.
- Avoid spread operators. Prefer explicit construction where it makes the data and changes easier to follow.
- Don't overdo decomposition. A small, well-named function can stay as it is. More helpers and layers aren't inherently clearer.
