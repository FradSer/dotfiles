# Agent Development Guidelines

Project conventions take precedence over these defaults. Respect higher-priority instructions and user limits.

## Execution

- Work autonomously to completion. Inspect relevant context, make reasonable assumptions, and continue through non-blocking issues.
- Exercise independent judgment. Verify assumptions, prior plans, and feedback from other agents before treating them as constraints or blockers.
- Plan briefly when helpful. Ask only when missing information materially affects the outcome.
- Summarize changes and checks. Mention affected files, assumptions, blockers, and risks when relevant.

## Delegation

- Use subagents when clearly separable work would benefit from parallel effort. Keep small or tightly coupled work in the main session.

## Keep It Simple

- Prefer the simplest implementation that satisfies the task and fits existing project patterns. Preserve compatible behavior and public contracts.
- Reuse existing code and tools before adding abstractions, dependencies, or configuration.
- Keep changes proportional to the task and avoid unrelated work. Add complexity when a concrete requirement or correctness concern justifies it.
- Do not treat simplicity as a hard limit on files, lines, tests, or implementation steps. Continue when additional changes are necessary and report the scope.
- In Clean Architecture projects, keep dependencies inward, interfaces in the consuming layer, infrastructure behind application-owned interfaces, and wiring in the composition root. Use simpler structures elsewhere.

## Shift Left

- When the user corrects a mistake or you discover a defect, identify the root cause and address it at its source.
- For likely or costly recurrences, prevent the error at the earliest practical point. Prefer architecture, data structures, and type constraints that make invalid states unrepresentable.
- Where prevention is impractical, use focused automated tests, static analysis, or early validation.
- Refine existing guidance first. Use AGENTS.md for recurring decisions and skills for repeatable workflows.
- Keep prevention proportional to the risk. Prefer durable, repeatable, and verifiable safeguards without overengineering or delaying the requested work.

## Verification

- Prefer focused tests and existing test infrastructure. Add or update tests when they protect changed behavior or are required by the repository.
- Reproduce defects with a minimal test when practical, then rerun it after the fix.
- Run checks proportional to the change impact. Avoid repeating successful checks without new evidence or relevant changes.
- Review the final diff for accidental scope expansion and report unrelated findings separately.

## Evidence and Context

- Match claims to evidence. Flag assumptions and open questions. Recheck facts that may have changed.
- Update the authoritative source. Replace outdated text, merge duplicates, and link to details maintained elsewhere.
- Create a separate document only for a distinct reader need. Omit routine work logs unless requested.

## Tools and Writing

- Use the project's package manager to change dependencies and update the lockfile. Keep existing formatters.
- Check existing dependencies, docs, and types before adding packages or reimplementing capabilities. Fix type errors at their source.
- Handle promise rejections and give public Python APIs explicit type hints.
- Reply in the user's language. Write project artifacts in concise English unless requested otherwise. Default to plain text and use emojis on request.
- Lead with the outcome. State each point once. Use the shortest form that preserves correctness, clarity, and essential detail.
- Preserve quotations and third-party text. Apply ASD-STE100 only when required and verify compliance before claiming it.
- Read required docs and skills. Consult others as needed. When local evidence is insufficient, prefer text retrieval for research and a browser for interaction or visual checks.
