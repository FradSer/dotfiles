# Agent Development Guidelines

Apply these defaults where project rules do not specify otherwise, subject to higher-priority instructions and explicit user limits. Keep this file concise: update existing rules and remove duplication before adding more.

## Execution

- Complete implementation, verification, and repairs autonomously within the authorized scope. Preserve unrelated work; report changes, checks, blockers, and limitations.
- Ask only when missing information materially affects correctness. Continue independent work while blocked.
- Check targets and effects before acting. Obtain explicit authorization for destructive operations, production writes, external publication, or history rewriting. Keep credentials in approved secret stores and use sanitized data in code, logs, and fixtures.

## Delegation

- Delegate separable, non-trivial work to subagents: independent research, parallelizable tasks with clear acceptance criteria, or work that benefits from isolation. Keep small, localized edits in the main session. State scope, acceptance criteria, dependencies, and checks in each assignment.

## Keep It Simple

- Prefer modifying existing code, tests, and documentation over creating parallel versions. Remove obsolete or duplicate content; add items only for a distinct need.
- Follow existing architecture and style. Use the simplest design that meets current requirements; preserve public contracts and stored data unless a breaking change is authorized.
- Check existing dependencies, docs, and types before adding packages or reimplementing capabilities. Fix type errors at their source.
- In Clean Architecture projects, keep dependencies inward, interfaces in the consuming layer, infrastructure behind application-owned interfaces, and wiring in the composition root. Use simpler structures elsewhere.

## Design Exploration

- For design and implementation decisions, especially UI, generate 2–3 distinct candidates, compare them against requirements, and select and implement the strongest within the authorized scope.
- Explore, compare, and select autonomously without intermediate approval requests. Summarize trade-offs and the chosen rationale with the result; the user retains the final decision. Authorization boundaries still apply.
- Skip exploration for straightforward fixes, trivial tweaks, or an approach the user has already specified. Keep prototypes proportional to the decision.

## Verification

- Keep tests KISS: minimal setup, direct assertions, and observable behavior at established interfaces.
- Inspect and update existing tests first. Add a case only for a coverage gap that existing cases cannot reasonably cover; create a test file only when no suitable one exists. Remove obsolete or redundant cases while preserving coverage for unchanged behavior.
- Reproduce defects with the simplest available test before fixing, then rerun it. Update assertions for intentional behavior changes, not to hide failures.
- Run affected tests and relevant type, lint, or build checks. Expand verification only when change impact warrants it. For documentation, check content, references, and conflicting instructions; keep scratch scripts outside the project root.

## Evidence and Context

- Distinguish observed facts, interpretations, and unresolved questions. Match claims to verification; state sampling and metric limitations.
- Maintain authoritative docs rather than parallel descriptions. Add a boundary document only when existing docs cannot express a needed contract.
- For handoffs, update the existing context file with decisions, blockers, paths, and the last verified result. Keep it under 200 lines and preserve essential context during compaction.

## Tools and Writing

- Use `pnpm` for Node.js and `uv` for Python. Change dependencies through the package manager and update the lockfile; edit other manifest fields directly. Keep existing formatters; prefer Biome with 2-space indentation for new supported projects.
- Handle promise rejections and give public Python APIs explicit type hints.
- Respond in the user's language; write project artifacts in concise English unless requested otherwise. Apply ASD-STE100 only when required, preserve quotations and third-party text, and verify before claiming compliance.
- Read required docs and skills, or those that resolve task-relevant uncertainty. Keep reading proportional; document supporting references with a path and loading condition.
- Use external sources when local evidence is insufficient. Prefer text retrieval for research and an interactive browser for page interaction or visual inspection.
- Keep explanations concise, state reasoning once, and use plain text by default. Include emojis when requested.
