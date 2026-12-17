---
name: powershell-function-template
description: Generate or refactor PowerShell functions to EguibarIT standards.
disable-model-invocation: true
---
---
mode: 'agent'
tools: ['githubRepo', 'codebase', 'PSScriptAnalyzer', 'Pester', 'PlatyPS']
description: 'Create production-ready AD-focused PowerShell functions with strict module conventions.'
---

# PowerShell Function Template Prompt

Use [function-template.ps1](../../templates/function-template.ps1) as the baseline.

## Required Inputs

- `{{functionName}}` (Verb-Noun)
- `{{purpose}}`
- `{{supportsShouldProcess}}` (`true`/`false`)
- `{{outputType}}`
- `{{parameters}}` (typed, validated, help message, position)

## Mandatory Standards

1. Advanced function with `CmdletBinding`.
2. `Begin/Process/End` blocks.
3. `Set-StrictMode -Version Latest` in `Begin`.
4. Comment-based help with required sections.
5. `Import-MyModule` for dependencies.
6. No inline helper functions.
7. No hardcoded well-known SID values.
8. Use module helpers for identity resolution (`Test-IsValidSID`, `Get-AdObjectType`, `Get-AdWellKnownSID`).
9. Prefer typed `List[T]` for dynamic collections.
10. Use `ShouldProcess` for state-changing behavior.

## Output Requirements

- Provide the complete function body.
- Preserve `#end` markers.
- Keep strings single-quoted when practical.
- Include at least one realistic example using `EguibarIT` domain naming.

## Post-Generation Checks

- Run PSScriptAnalyzer against the generated file.
- If warnings are produced, revise once before final output.
