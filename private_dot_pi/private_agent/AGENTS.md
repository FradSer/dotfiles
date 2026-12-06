# Agent Development Guidelines

Project instructions define local conventions. Apply these defaults where the project has no specific rule, subject to higher-priority instructions and explicit user limits.

## Execution and Completion

- Land each task as a closed loop: implement, run affected checks, fix failures introduced by the change, rerun those checks until green, then report the result; proceed with local edits and checks without repeated approval. Resolve routine uncertainty from current evidence and reasonable defaults. Ask only when missing information prevents a sound decision and materially changes the outcome. Continue independent work while blocked.
- When you find a problem, fix it proactively. Repair related defects in the same pass, including small, low-risk defects outside the immediate change. Report a remaining defect only when a real blocker, substantial scope change, or missing authorization prevents repair.
- Check targets and effects before execution. Obtain authorization for destructive operations, production writes, external publication, or history rewriting when the request does not already authorize them. Preserve unrelated work and pre-existing artifacts; check whether tests access external systems.
- Keep credentials in approved secret stores, use sanitized data in code, logs, and fixtures, and never hardcode credentials, tokens, or private data.
- Report completed changes, which checks ran, remaining limitations, and blockers, without offering to do work you can already finish. Respond in the user's language, give the reasoning once, and prefer plain prose in explanations. Keep explanations concise, report consequential operations and results rather than a transcript of tool calls, and use no emojis in generated content, code, commands, file paths, or error messages unless explicitly requested. Write project artifacts in concise English unless requested otherwise and preserve quotations and third-party text. Claim compliance with a writing standard only when the checks actually performed support the claim.

## Existing Work First

- Modify or replace the existing implementation, test, or instruction before creating another. Remove obsolete or duplicate content before adding anything. Add a separate item only when it serves a distinct need. Check existing dependencies, docs, and types before adding packages or reimplementing a capability. Avoid speculative abstractions, unnecessary defensive code, and casts that hide type errors; fix type errors at their source.
- Follow the existing architecture and style. Use the simplest design that meets current requirements. Preserve public contracts and stored data unless the request authorizes a breaking change or a higher-priority project rule requires removing obsolete paths.
- In Clean Architecture projects keep dependencies inward: define interfaces in the consuming layer, keep the domain free of external imports, keep application code independent of infrastructure, and limit the composition root (cmd layer) to wiring; use simpler structures for scripts, small utilities, or localized changes.
- Use the project's scenario format including .feature files where the project uses them. Preserve the project's existing formatter and linter; prefer Biome with 2-space indentation for new or unconfigured projects, and delegate formatting rules to the formatter and CI rather than ad hoc edits.

## Delegation

- Delegate separable, non-trivial work to subagents: independent research, parallelizable tasks with clear acceptance criteria, or work that benefits from isolation. Keep small, localized edits in the main session. State scope, acceptance criteria, dependencies, and checks in each assignment.

## Design Exploration

- For non-trivial design and implementation decisions, especially UI, generate 2-3 distinct candidates, compare them against requirements, implement the strongest, and report the trade-offs and why it won; skip exploration for straightforward fixes, trivial tweaks, or an approach the user already specified, and keep prototypes proportional to the decision.

## Tests and Verification

- Define changed behavior with Given/When/Then scenarios in the existing tests or task plan, following the project's scenario format; add a scenario before new behavior, and begin every bug fix with a regression scenario that fails before the fix.
- Start with a few tests that protect core behavior: core logic, public interface contracts, regressions for fixed bugs, critical data I/O, and boundaries; add more only as real risks appear. A test earns its place by failing when the implementation is wrong; chase neither test counts nor coverage, and do not restate the implementation's logic.
- Reproduce a reported defect before fixing it with the simplest test that fails before the fix, using the existing test when one already demonstrates the failure; fix the implementation and rerun the test. When the requested behavior changes, update the existing test and its expected result first, state the changed requirement in the change report, keep assertions precise, and retain coverage for unchanged behavior. Add a case only for a coverage gap existing tests cannot cover.
- Test observable behavior at established interfaces with minimal setup and direct assertions, follow the existing test layout, cover relevant boundaries and failure cases, and keep scratch scripts outside the project root. Run affected tests plus applicable typecheck, lint, and build checks; expand verification only when the change's impact warrants it. For documentation, check content, references, and conflicting instructions. Distinguish loading a rule from demonstrating its effect; limit claims to what the checks establish.
- After self-verification, obtain an independent review for material security, concurrency, complex-state, or public-interface risk; repair findings and rerun affected checks. File count alone does not require review.

## Evidence and Context

- When a repository's documentation and its existing code disagree, follow the conventions used in the existing code, and in your final reply point out each inconsistency you found between the documentation and the code.
- Distinguish observed facts, interpretations, and unresolved questions; match each claim to its evidence. Check current state rather than asking the user to describe accessible information. Use representative data for judgments and report sampling limits. Use external sources only when local evidence is insufficient; prefer text retrieval for research and an interactive browser only for page interaction or visual inspection. When APIs, versions, security guidance, or other unstable facts matter, check current sources before planning.
- State what a metric measures and what it cannot establish. Fix or prevent incorrect output on supported paths rather than treating a warning as a repair.
- Use existing authoritative documents for project boundaries, keep one authoritative version rather than parallel descriptions, and correct stale descriptions. Add a boundary document only when ongoing work needs one and existing docs cannot express the needed contract; a directory or CI configuration alone does not justify it.
- For handoffs, use the project's existing handoff file, or HANDOFF.md in the repo root when none exists. Record decisions, blockers, paths, and the last verified result; keep it under 200 lines, replace obsolete entries, and preserve file paths, decisions, and verification results during compaction.

## Tools and Writing

- Use `pnpm` for Node.js and `uv` for Python. Use package-manager commands to add or remove dependencies and update the lockfile; edit non-dependency manifest fields directly only where no higher-priority rule forbids it.
- Handle promise rejections and give public Python APIs explicit type hints.
- Load the skills and supporting docs the task depends on, including harness configuration, skill mechanics, and unfamiliar APIs, through the pi agent skill mechanism and its file tools; cite each by path and loading condition rather than copying its content.
