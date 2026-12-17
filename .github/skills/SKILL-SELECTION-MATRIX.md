# Skill Selection Matrix

Use this matrix to choose the right local skill quickly and consistently.

## Core rule

- **Generate new function code** → `powershell-function-template`
- **Generate or modernize tests** → `test-template` or `pester-upgrade-assistant`
- **Audit cross-cutting patterns** → `module-audit`
- **Refactor existing function for standards compliance** → `function-refactor-compliance`
- **Validate/fix stale references between instructions/templates/scripts** → `instruction-drift-check`
- **Design/review AD identity validation logic** → `ad-identity-validation-specialist`

## Decision table

| Situation | Primary skill | Secondary skill (if needed) | Expected output |
|---|---|---|---|
| New AD function with full help and standards | `powershell-function-template` | `test-template` | Function file + initial tests |
| Existing function violates style/rules | `function-refactor-compliance` | `module-audit` | Standards-aligned function, same behavior |
| Many files with one anti-pattern (`Write-Host`, `[Boolean]`, `ArrayList`) | `module-audit` | `function-refactor-compliance` | Findings report and/or narrow fixes |
| Tests are brittle/legacy Pester | `pester-upgrade-assistant` | `test-template` | Pester 5-compliant deterministic tests |
| Identity handling is inconsistent (DN/SID/GUID/sAMAccountName) | `ad-identity-validation-specialist` | `test-template` | Helper-first validation + focused tests |
| Skill/template/instruction paths drift after renames | `instruction-drift-check` | `module-audit` | Broken-reference report + targeted fix list |

## Recommended workflow by task type

### A) New function
1. `powershell-function-template`
2. `test-template`
3. Optional `module-audit` for focused pattern checks

### B) Existing function cleanup
1. `function-refactor-compliance`
2. `pester-upgrade-assistant` (if tests are weak/old)
3. Optional `module-audit`

### C) Repository-wide hygiene
1. `instruction-drift-check`
2. `module-audit`
3. `pester-upgrade-assistant` (test layer only)

## Scope and guardrails

- Keep changes surgical and pattern-bounded.
- Preserve behavior unless explicitly requested.
- Prefer helper functions and module conventions (`Import-MyModule`, SID helpers, typed collections).
- Use `EguibarIT.HousekeepingPS` module naming in examples and tests.
