---
name: function-refactor-compliance
description: Refactor existing PowerShell functions to match EguibarIT coding standards without behavior drift.
disable-model-invocation: true
---
---
mode: 'agent'
tools: ['codebase', 'PSScriptAnalyzer', 'Pester']
description: 'Apply standards-focused refactors to existing functions with narrow, verifiable changes.'
---

# Function Refactor Compliance Prompt

Refactor the target function to align with module standards while preserving behavior.

## Required Checks

- `CmdletBinding` + `OutputType`
- `Begin/Process/End` structure
- strict mode in `Begin`
- safe collection usage (`List[T]`, no `+=` accumulation loops)
- no hardcoded well-known SID values
- module helper usage for identity resolution
- error handling with explicit categories where appropriate

## Constraints

- Keep parameter names and compatibility.
- Do not add unrelated features.
- Keep changes surgical and verifiable.
