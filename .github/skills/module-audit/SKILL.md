---
name: module-audit
description: Scan Public/ and Private/ for rule violations and optionally apply focused fixes.
disable-model-invocation: true
---
---
mode: 'agent'
tools: ['codebase', 'PSScriptAnalyzer']
description: 'Cross-cutting audit and narrow remediation for EguibarIT PowerShell code.'
---

# Module Audit Prompt

Audit `Public/` and `Private/` function files for one pattern at a time.

## Parameters

- `{{pattern}}` (required): regex or plain-text pattern.
- `{{fix}}` (optional): `true` or `false` (default `false`).
- `{{scope}}` (optional): `all` (default), `Private`, `Public`.

## Workflow

1. Enumerate `*.ps1` in scope. Exclude `archive/`.
2. Find pattern matches and capture:
   - relative file path
   - line number
   - matched line + 2 context lines
3. Classify each finding.
4. Report grouped by file and class.
5. If `{{fix}} = true`, apply minimal replacements and re-scan for the same pattern.

## Classification Catalogue

| Class | Pattern | Preferred replacement |
|---|---|---|
| `bool-alias` | `[Boolean]`, `[boolean]` | `[bool]` |
| `string-alias` | `[String]` | `[string]` |
| `legacy-arraylist` | `System.Collections.ArrayList` | `System.Collections.Generic.List[T]` |
| `array-plus-equals` | `+=` accumulation in loops | typed `List[T].Add(...)` |
| `missing-strictmode` | begin without strict mode | `Set-StrictMode -Version Latest` |
| `direct-import-module` | `Import-Module` for dependencies | `Import-MyModule` |
| `splat-alloc-overwrite` | allocate hashtable then overwrite | `[hashtable]$Splat = @{}` |
| `write-host` | `Write-Host` in non-demo code | `Write-Verbose`/`Write-Output` |
| `hardcoded-sid` | SID literal usage | `$Variables.WellKnownSIDs` / SID helpers |
| `custom` | other user-specified pattern | manual classification |

## Fix Rules

- Do not refactor unrelated logic.
- Keep signatures and behavior intact unless pattern requires correction.
- Preserve `#end` markers and existing formatting conventions.
- Mark ambiguous fixes as `MANUAL`.

## Output

Provide:

- findings table grouped by file
- totals: findings/files/classes
- if fixed: files changed + residual matches for same pattern
