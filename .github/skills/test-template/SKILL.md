---
name: test-template
description: Generate Pester tests aligned to EguibarIT standards.
disable-model-invocation: true
---
---
mode: 'agent'
tools: ['githubRepo', 'codebase', 'PSScriptAnalyzer', 'Pester', 'PlatyPS']
description: 'Create focused Pester 5 tests with AD-aware mocks and ShouldProcess coverage.'
---

# PowerShell Pester Test Template Prompt

Use [function-test-template.ps1](../../templates/function-test-template.ps1) as the baseline.

## Required Inputs

- `{{functionName}}`
- `{{functionPath}}`
- `{{isStateChanging}}` (`true`/`false`)

## Coverage Rules

Always include:

1. Parameter validation
2. Core behavior
3. Error handling
4. Pipeline input behavior (when declared)
5. ShouldProcess/WhatIf behavior for state-changing functions

Conditionally include:

- idempotency run-twice tests for `Set-*` / `Remove-*`
- performance checks only when explicitly requested

## AD and Security Rules

- Prefer `EguibarIT.HousekeepingPS` module naming in examples.
- Mock AD dependencies instead of querying live AD.
- For SID logic, use helper-oriented mocks (`Test-IsValidSID`, `Get-AdWellKnownSID`, `Get-AdObjectType`).
- Never hardcode privileged SID literals in test intent.

## Output Requirements

- Test file name: `{{functionName}}.Tests.ps1`
- Location: `Tests/`
- Pester 5 syntax only.
- Deterministic assertions (avoid brittle timing assertions unless requested).
