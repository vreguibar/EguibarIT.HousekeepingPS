---
mode: "agent"
tools: ["codebase", "PSScriptAnalyzer"]
description: "Scan all Private/ and Public/ functions for a specific code pattern and optionally fix findings"
---

# Module Audit Prompt

Perform a cross-cutting audit of the `EguibarIT.HousekeepingPS` module's `Private/` and `Public/` function files.

## Parameters

- `{{pattern}}` — The regex or plain-text pattern to search for (e.g. `ArrayList`, `\[Boolean\]`, `\+= @\{`, `Write-Host`).
- `{{fix}}` — `true` to apply fixes inline; `false` (default) to report only.
- `{{scope}}` — `all` (default), `Private`, or `Public`.

## Workflow

### Step 1 — Discover files

Enumerate all `.ps1` files under `{{scope}}` directory/directories. Exclude files in `archive/` subfolders.

### Step 2 — Scan for pattern

Search every file for `{{pattern}}`. For each match, record:

- File path (relative to module root)
- Line number
- The matched line with 2 lines of context above and below
- Classification of the issue (from the catalogue below)

### Step 3 — Classify findings

Map each match to a known issue class. Use this catalogue:

| Class                | Pattern examples                                                                  | Preferred replacement                            |
| -------------------- | --------------------------------------------------------------------------------- | ------------------------------------------------ |
| `legacy-collection`  | `[System.Collections.ArrayList]`, `= @()` assigned to typed `ArrayList`           | `[System.Collections.Generic.List[T]]::new()`    |
| `array-concat-loop`  | `$var += @{...}` or `$var += $item` inside a loop/foreach                         | `[void]$var.Add(...)` on a `List[T]`             |
| `bool-alias`         | `[Boolean]`, `[boolean]` as type accelerator                                      | `[bool]`                                         |
| `string-alias`       | `[String]` as type accelerator                                                    | `[string]`                                       |
| `write-host`         | `Write-Host` in a non-demo function                                               | `Write-Verbose` or `Write-Output`                |
| `splat-overwrite`    | `[hashtable]$Splat = [hashtable]::New(...)` immediately followed by `$Splat = @{` | `[hashtable]$Splat = @{}`                        |
| `repeated-adsi`      | Two or more `[ADSI]'LDAP://RootDSE'` bindings in same function                    | Single `[ADSI]$RootDSE = [ADSI]'LDAP://RootDSE'` |
| `untyped-var`        | Local variable with no type annotation used as accumulator or result              | Add explicit `[type]` annotation                 |
| `missing-strictmode` | `begin` block without `Set-StrictMode -Version Latest`                            | Add at top of `begin` block                      |
| `dead-code`          | Variable assigned but never read in the same scope                                | Remove the assignment                            |
| `custom`             | Any other pattern supplied via `{{pattern}}`                                      | Described in findings                            |

If `{{pattern}}` matches a known class, apply that class label. Otherwise label it `custom`.

### Step 4 — Report findings

Produce a table grouped by file:

```
## Findings for pattern: {{pattern}}

### Private/SomeFunction.ps1
| Line | Class | Matched text |
|------|-------|--------------|
| 42   | legacy-collection | `[System.Collections.ArrayList]$Results = @()` |

### Public/AnotherFunction.ps1
| Line | Class | Matched text |
|------|-------|--------------|
| 117  | array-concat-loop | `$FirewallRules += @{` |
```

Include a summary line at the end:

> **Total: N findings across M files** (K unique issue classes)

### Step 5 — Fix (if `{{fix}}` is `true`)

For each finding, apply the replacement from the catalogue above. Rules:

- Use `multi_replace_string_in_file` to apply independent fixes simultaneously across different files.
- Include 3–5 lines of unchanged context in every replacement to ensure uniqueness.
- Do **not** change logic, rename variables, add comments, or refactor beyond the specific issue class.
- After all fixes, re-run Step 2 to verify zero remaining matches.
- Report a diff summary: files changed, lines changed.

If `{{fix}}` is `false`, list the files and line numbers and stop. Ask the user to confirm before proceeding with fixes.

## Common audit invocations

```
# Find all legacy ArrayList usages
pattern:"System\.Collections\.ArrayList"   fix:false

# Find all [Boolean]/[boolean] type aliases
pattern:"\[Boolean\]|\[boolean\]"   fix:true

# Find array += inside loops
pattern:"\$\w+ \+= @\{"   fix:false   scope:Public

# Find Write-Host in production functions
pattern:"Write-Host"   fix:false

# Find functions missing Set-StrictMode
pattern:"begin \{" (then check if Set-StrictMode follows)   fix:false

# Find dead $ini = @{} style initializations
pattern:"^\s+\$\w+ = @\{\}" fix:false

# Find repeated ADSI RootDSE bindings
pattern:"\[ADSI\]'LDAP://RootDSE'"   fix:false
```

## Constraints

- Only modify code directly related to the matched pattern; do not opportunistically improve surrounding code.
- Do not add, remove, or modify comment-based help, parameter documentation, or function signatures unless the pattern explicitly targets them.
- Preserve all existing indentation, line endings, and `#end` region markers.
- If a finding cannot be safely auto-fixed (ambiguous context, multiple overloads, cross-file dependency), mark it `MANUAL` in the report and skip the fix.
