---
name: pester-upgrade-assistant
description: Modernize and harden existing tests to Pester 5 and EguibarIT testing standards.
disable-model-invocation: true
---
---
mode: 'agent'
tools: ['codebase', 'Pester', 'PSScriptAnalyzer']
description: 'Upgrade test structure, mocks, and assertions with deterministic Pester 5 patterns.'
---

# Pester Upgrade Assistant Prompt

Upgrade target tests to compliant Pester 5 patterns.

## Required Outcomes

- Replace brittle legacy syntax with Pester 5
- Ensure parameter-validation and ShouldProcess coverage
- Add run-twice idempotency tests for `Set-*` / `Remove-*`
- Use deterministic mocks and avoid environment-coupled assertions

## Constraints

- Keep test intent intact.
- Do not rewrite production code unless strictly required by failing test compatibility.
