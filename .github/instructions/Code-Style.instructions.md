---
applyTo: "**"
---

# PowerShell Coding Style Guide

This document serves as the primary source of truth for coding style and best practices for PowerShell functions in the `EguibarIT.HousekeepingPS` module. GitHub Copilot and all developers should adhere to these standards.

## Table of Contents

1. Structure
2. Naming Conventions
3. Code Structure
4. Variable Handling
5. Code Formatting
6. Error Handling & Logging
7. Security & Performance
8. Copilot Instruction Hints
9. Testing
10. Documentation
11. Tooling & Automation
12. End Markers
13. Used CMDlets/Functions table
14. Change Control table
15. Output Structuring
16. Module Integration
17. Security Audit Function Checklist

## 1. Structure

- **Public Functions:** Reside in `Public/` folder.
- **Private/Internal Functions:** Reside in `Private/` folder.
- **Classes:** Reside in `Classes/` folder.
- **Enumerations:** Reside in `Enums/` folder.
- **Pester Tests:** Reside in `Tests/` folder.
- **Module Documentation:** Reside in `Docs/` folder.
- **Module Examples:** Reside in `Example/` folder.

## 2. Naming Conventions

- **Functions:** Use approved PowerShell verbs (`Get-Verb` to see list).
  - File names should match function names (e.g., `Get-ADUser.ps1` for `Get-ADUser` function).
  - Use PascalCase in Verb-Noun format (e.g., `Get-ADUserPermission`, `Set-GroupPolicyRights`).
  - Use singular nouns.
  - Use descriptive names that clearly indicate the function's purpose.
  - Avoid abbreviations unless commonly understood.
  - Private functions: prefix with the module tag, e.g. Get-SecPSInternalCache, so Copilot/IntelliSense do not surface them as public API. Do not use bare underscore prefixes (\_Verb-Noun) — they are not idiomatic PowerShell and break verb-noun tooling (Get-Verb, approved-verb analyzers).
- **Parameters:** Use PascalCase.
  - Choose descriptive names.
  - Use strongly typed parameters (e.g., `[string]$UserName`, `[int]$MaxResults`).
  - Include `Mandatory` attribute where appropriate (`$true` or `$false`).
  - Always use `ValueFromPipeline`, `ValueFromPipelineByPropertyName`, and `ValueFromRemainingArguments` to `$true` unless incompatible or presenting issues.
  - Include detailed help messages.
  - Include `Position` attribute for important parameters.
  - Use standard parameter names (Identity, Path, etc.).
  - Always use `PSDefaultValue` for default values including `Help` message and `Value`.
  - Do not rename existing parameters to mantain backward compatibility.
- **Parameter Validation:** Analyze and confirm the use of validation attributes:
  - `AllowNull` and `AllowEmptyString` for parameters that can accept null or empty values.
  - `AllowEmptyCollection` for parameters that can accept empty collections.
  - `ValidateCount` for parameters that accept a specific number of items.
  - `ValidateLength` for parameters that must have a specific length.
  - `ValidatePattern` for parameters that must match a regular expression.
  - `ValidateRange` for numerical parameters within a specific range.
  - `ValidateSet` for parameters with a limited set of valid values.
  - `ValidateScript` for custom validation logic.
- **Classes:** Use PascalCase with a suffix indicating the type (e.g., `ADUser`, `ADGroupPolicy`).
  - File names should start with `Class.` followed by matching class names (e.g., `Class.ADUser.ps1` for `ADUser` class).

## 3. Code Structure

- Always use advanced functions by providing `CmdletBinding()` at the start of the function.
  - Always use `SupportsShouldProcess`. For functions that change state set it to `$true`, otherwise `$false`.
  - Always evaluate the impact of the operation using `ShouldProcess` and specify the impact level (`Low`, `Medium`, `High`).
  - If more than 1 `ParameterSet` is required, use `ParameterSetName` to define the function default.
- Always declare the function's return type using [OutputType([Type])], placed as a separate attribute immediately after [CmdletBinding()] — it is NOT a parameter of CmdletBinding(). Use [OutputType([Void])] for functions that do not return a value.

```powershell
function Get-Example {
      [CmdletBinding(SupportsShouldProcess = $false)]
      [OutputType([PSCustomObject])]
      param (
          [Parameter(Mandatory = $true)]
          [string]$Identity
      )
      # ...
  } #end Function Get-Example
```

- Return consistent object structures when appropriate.
- Always use `PSDefaultValue` for default parameter values, including help messages.
- Use `Set-StrictMode -Version Latest` in the `Begin` block.
- Always implement `Begin`, `Process`, and `End` blocks for functions.
- Always provide a section within Begin block for Module Initialization
- Always provide a section within Begin block for Variables Definition.
- Functions should be idempotent.
- Idempotency — scoped by verb, not blanket:
  - Get-\* functions are inherently idempotent; no extra work required.
  - New-\* functions must check for the existing target object first and either no-op with a Write-Verbose note, or honor an explicit -Force switch to proceed. Document which behavior applies in .NOTES.
  - Set-_/Remove-_ functions must be safe to re-run against a target already in the desired end state (i.e., re-running produces no error and no unintended side effect). This is a design requirement, verified in Pester with an explicit "run twice" test case — see Section 9.
- Do not define helper/supporting functions inside other functions; create them in `Private/` with full comment-based help.
- Avoid hardcoding Well-Known SIDs; use `$Variables.WellKnownSIDs` and existing SID helper functions.

### Security Audit Function Pattern

Security audit and detection functions follow a **three-phase pattern**:

- **Phase 1 — Configuration/State Audit:** Identify current permissions, settings, and structure.
- **Phase 2 — Log Analysis:** Detect suspicious activity patterns in historical event data.
- **Phase 3 — Risk Assessment:** Synthesize findings into a risk level with actionable recommendations.

```powershell
# Phase 1: Configuration audit
Write-Verbose -Message '[PHASE 1] Auditing <feature> configuration'
try {
    $CurrentState  = Get-ADObject ...
    $UnexpectedAccounts = ...
    Write-Verbose -Message ('Found {0} unexpected accounts' -f $UnexpectedAccounts.Count)
} catch {
    $PSCmdlet.ThrowTerminatingError(...)
} #end Try-Catch

# Phase 2: Log analysis
Write-Verbose -Message '[PHASE 2] Analyzing event logs for suspicious activity'
[datetime]$StartTime = (Get-Date).AddDays(-$TimeSpanDays)
$SplatParams = @{
    ComputerName    = $System
    FilterHashtable = @{ LogName = 'Security'; Id = 4662; StartTime = $StartTime }
    ErrorAction     = 'Stop'
}
$Events = Get-WinEvent @SplatParams

# Phase 3: Risk assessment
Write-Verbose -Message '[PHASE 3] Assessing risk and generating recommendations'
$RiskLevel = if ($SuspiciousCount -gt 0) { 'Critical' }
             elseif ($UnexpectedCount -gt 0) { 'High' }
             else { 'Secure' }
```

## 4. Variable Handling

- **Variables:** Use PascalCase for all variables (e.g., `$UserDN`, `$ADObject`).
- Always use strongly typed variables (e.g., `[string]$variableName`, `[int]$count`).
- Always initialize variables before use within the `Begin` section. Justify why if those are created in the `Process` section.
- Avoid abbreviations unless commonly understood.
- **Boolean type alias:** Always use `[bool]`. Never use `[Boolean]` or `[boolean]` — they are .NET type aliases that work identically but break module style consistency. This applies to both parameter declarations and local variable annotations.
- **Collections - CRITICAL PERFORMANCE RULE:**
  - **NEVER use `@()` with `+=` operator** - This recreates the entire array on each append, causing O(n²) performance degradation.
  - **Default to [System.Collections.Generic.List[T]] for dynamic, type-known collections:** It is strongly typed (no boxing for value types), materially faster than ArrayList at the 100,000+ object scale this module targets, and is the idiomatic .NET/PowerShell 7 pattern.

    ```powershell
    # CORRECT - typed, no boxing, O(1) amortized append
    [System.Collections.Generic.List[PSCustomObject]]$Results = [System.Collections.Generic.List[PSCustomObject]]::new()
    $Results.Add($Item)

    # AVOID unless targeting Windows PowerShell 5.1 or mixing heterogeneous types
    [System.Collections.ArrayList]$Results = [System.Collections.ArrayList]::new()
    [void]$Results.Add($Item)

    # NEVER
    $Results = @()
    $Results += $Item
    ```

  - Use `Arrays` (`@()`) only when the size is fixed and known in advance.
  - **`[System.Collections.ArrayList]` is deprecated** in this module. It exists in older code only for backward compatibility. Do not write new code that uses it. It is weakly typed and requires `[void]` casts to suppress output.
  - Reserve `[System.Collections.ArrayList]` only when a method on the object explicitly requires an `ArrayList` parameter (document the reason in a comment).
  - For **loop-local temporary collections** (e.g., `$RiskFactors` inside a `foreach`), use `Generic.List[T]` — the same rule applies; there is no ArrayList exception for loop scope.
  - Use `.Add()` on `Generic.List[T]` — no `[void]` cast needed (the method returns nothing, unlike ArrayList.Add which returns the index).
  - Use `$list.AddRange($otherList)` to merge two lists of the same `T`.

- Use `Collections` evenly across the module. Consider compatibility between functions.
- Use .Add() (with [void] cast only when using ArrayList, which returns an index; List[T].Add() returns nothing so no cast is needed).
- Use Collections consistently across the module; consider compatibility between functions.
- Use HashSet[T] for unique collections of items.

### Module-Level Variables — Use Directly, Never Copy

The module populates `$Variables` and `$Constants` at import time via `Initialize-ModuleVariable`. These values are available in every function scope. **Never create a local copy** of a module variable just to hold its value.

```powershell
# CORRECT — use $Variables.AdDN inline wherever the domain DN is needed
[string]$AdminSDHolderDN = ('CN=AdminSDHolder,CN=System,{0}' -f $Variables.AdDN)

# CORRECT — use $Variables.DnsFqdn inline
Write-Verbose -Message ('Auditing domain: {0}' -f $Variables.DnsFqdn)

# CORRECT — use the pre-compiled regex from $Constants
if ($Constants.SidRegEx.IsMatch($IdentityRef)) { ... }

# WRONG — creates a needless local copy; adds confusion and violates single-source-of-truth
[string]$DomainDN   = $Variables.AdDN          # DO NOT
[string]$DomainName = $Variables.DnsFqdn        # DO NOT
$SidRegex = [Regex]::new('^S-...')              # DO NOT — $Constants.SidRegEx already exists
```

**Exception:** a local variable is correct when it holds a _computed or conditional_ value derived from the module variable:

```powershell
# OK — $EffectiveBase is either the domain root OR a caller-supplied path
[string]$EffectiveBase = $Variables.AdDN
if ($PSBoundParameters.ContainsKey('SearchBase')) {
    $EffectiveBase = $SearchBase
}
```

**Available module variables:**

| Variable                                | Type        | Content                                         |
| --------------------------------------- | ----------- | ----------------------------------------------- |
| `$Variables.AdDN`                       | `string`    | Domain DistinguishedName (defaultNamingContext) |
| `$Variables.DnsFqdn`                    | `string`    | Domain DNS FQDN                                 |
| `$Variables.defaultNamingContext`       | `string`    | Same as AdDN                                    |
| `$Variables.configurationNamingContext` | `string`    | Configuration partition DN                      |
| `$Variables.WellKnownSIDs`              | `hashtable` | SID string → name map                           |
| `$Variables.HeaderSecurity`             | `string`    | Standard function header format string          |
| `$Variables.FooterSecurity`             | `string`    | Standard function footer format string          |
| `$Constants.SidRegEx`                   | `Regex`     | Compiled regex matching SID strings             |
| `$Constants.DnRegEx`                    | `Regex`     | Compiled regex matching DistinguishedNames      |
| `$Constants.GuidRegEx`                  | `Regex`     | Compiled regex matching GUIDs                   |

- Hashtable for key-value pairs. Prefer `[ordered]` hashtables for maintaining order.
- Use PSCustomObject for structured data output with PSTypeName for custom types.
- Use StringBuilder for complex string manipulations.
- Ensure output object properties follow a logical and predictable order (e.g., Name, DistinguishedName, Enabled, Description).
- Use `[ordered]` hashtables where consistent display or formatting is required.

## 5. Code Formatting

- **Indentation:** Use 4 spaces for indentation (not tabs).
- **Braces:** Opening brace on the same line, closing brace on a new line. Reger to `11. End Markers` for end markers.
- **Line Breaks:** Use line breaks for readability, especially in long lines or complex expressions.
- **Comments:** End each code block with a corresponding `#end` marker. Use above-line comments for complex logic.
- **Line Length:** Limit lines to 120 characters.
- **Whitespace:** Use single blank lines to separate logical sections of code. Avoid trailing whitespace.
- **String Formatting:** Use single quotes for strings. Use the `-f` operator for string formatting.
- **Line separators:** Use empty lines to separate logical blocks of code, especially between `Begin`, `Process`, and `End` blocks.
- **Pipeline Input:** Use `ValueFromPipeline` and `ValueFromPipelineByPropertyName` for parameters that accept pipeline input.
- **Parameter Sets:** Use `ParameterSetName` to define different sets of parameters for a function.
- **Splatting — mandatory for multi-line cmdlet calls:**
  - Every cmdlet call with more than one parameter line **must** use a `$SplatParams` hashtable. Never use backtick (`` ` ``) line continuation.
  - Declare `$SplatParams = $null` in the `Begin` block under Variables Definition.
  - Reuse `$SplatParams` by reassigning it for each call — do not create `$Splat1`, `$Splat2`, etc.
  - Multiple independent call groups within the same logical block may use a descriptively named splat (e.g., `$GetUserSplat`) only when the reuse of `$SplatParams` would require reading far back to understand the context.

  ```powershell
  # CORRECT
  $SplatParams = @{
      Identity    = $GroupName
      Recursive   = $true
      ErrorAction = 'Stop'
  }
  $Members = Get-ADGroupMember @SplatParams

  $SplatParams = @{
      Activity        = 'Processing'
      Status          = 'Phase 1/3'
      PercentComplete = 10
  }
  Write-Progress @SplatParams

  # WRONG — backtick continuation
  $Members = Get-ADGroupMember -Identity $GroupName `
      -Recursive `
      -ErrorAction Stop
  ```

## 6. Error Handling & Logging

- Use `try-catch-finally` blocks for robust error handling.
- For terminating errors in advanced functions, use $PSCmdlet.ThrowTerminatingError(), not Write-Error -ErrorAction Stop. ThrowTerminatingError preserves the correct call stack, lets you set an explicit ErrorCategory and TargetObject, and does not depend on $ErrorActionPreference being correctly set by the caller. This matters for a security-focused module where errors need clean categorization for downstream logging/SIEM ingestion.

```powershell
  catch {
      $PSCmdlet.ThrowTerminatingError(
          [System.Management.Automation.ErrorRecord]::new(
              $_.Exception,
              'ADUserPermission.LookupFailed',
              [System.Management.Automation.ErrorCategory]::ObjectNotFound,
              $Identity
          )
      )
  } #end Try-Catch
```

- Use `Write-Warning` for non-terminating errors or warnings.
- Use `Write-Verbose` for general information, status, and progress messaging.
- Use `Write-Debug` for debugging information.
- Provide meaningful error messages.

### Layered Error Handling

Use typed `catch` blocks to distinguish recoverable partial-failure from fatal errors:

```powershell
try {
    $SplatParams = @{ Name = 'ActiveDirectory'; Force = $true; ErrorAction = 'Stop' }
    Import-MyModule @SplatParams
} catch {
    Write-Error -Message 'ActiveDirectory module required. Install with: Install-WindowsFeature RSAT-AD-PowerShell'
    throw
} #end Try-Catch

try {
    # Phase logic
} catch [Microsoft.ActiveDirectory.Management.ADException] {
    Write-Warning -Message ('AD access denied on {0}: {1}' -f $System, $_.Exception.Message)
    # Continue with partial results when acceptable
} catch {
    $PSCmdlet.ThrowTerminatingError(
        [System.Management.Automation.ErrorRecord]::new(
            $_.Exception,
            'SecurityAudit.FatalError',
            [System.Management.Automation.ErrorCategory]::NotSpecified,
            $null
        )
    )
} #end Try-Catch
```

### Logging Levels

| Cmdlet                            | Purpose                                                                    |
| :-------------------------------- | :------------------------------------------------------------------------- |
| `Write-Verbose`                   | General progress milestones and operation status                           |
| `Write-Debug`                     | Detailed diagnostics and variable state inspection                         |
| `Write-Warning`                   | Non-fatal issues that need attention (e.g., partial data, inaccessible DC) |
| `$PSCmdlet.ThrowTerminatingError` | Fatal issues that stop execution with full error context                   |

## 7. Security & Performance

- **SecureString — convert once, pass down:** Never call `ConvertTo-SecureString -AsPlainText -Force` inside a child function that receives a config XML. The top-level orchestrator (e.g., `New-CentralItOu`) reads the XML and converts the password to `[SecureString]` **once** in its `Begin` block. All child functions that need a password must declare a `[System.Security.SecureString]$AccountPassword` parameter and receive the already-converted value. This eliminates `PSAvoidUsingConvertToSecureStringWithPlainText` errors in child functions and confines the necessary conversion to a single, auditable location.
- **`Mandatory = $false` when a default value is intended:** A parameter with `Mandatory = $true` AND `= 'default'` triggers `PSAvoidDefaultValueForMandatoryParameter`. Mandatory parameters never use their default value — PowerShell always prompts. If the intent is "use this path unless the caller provides another", set `Mandatory = $false` and keep the `= 'default'` assignment. Update `PSDefaultValue` to include the `Value` property accordingly.
- **`ShouldContinue` requires `[switch]$Force`:** Any function that calls `$PSCmdlet.ShouldContinue(...)` must also declare a `[switch]$Force` parameter. The standard guard pattern is `if ($Force -or $PSCmdlet.ShouldContinue(...))`. Without `$Force`, PSScriptAnalyzer raises `PSAvoidShouldContinueWithoutForce` and automation scripts cannot bypass the interactive prompt.
- Use `SecureString` for password parameters. Note: SecureString's encryption-at-rest guarantee relies on DPAPI, which is Windows-only; under PowerShell 7 on Linux/macOS, SecureString is held only in memory without the same OS-level protection. If this module runs cross-platform, document that distinction rather than implying parity.
- Implement the least privilege principle.
- Sanitize all user input before using it in queries.
- Avoid using `Invoke-Expression` with user-supplied input.
- Use credential parameters with proper validation (e.g., `[System.Management.Automation.PSCredential]`).
- Optimize for large-scale Active Directory environments (100,000+ objects).
- Cache results when appropriate using module-level variables.
- Specify only required properties when retrieving AD objects.
- Use `ServerTimeLimit` and `SizeLimit` when appropriate.
- Prefer indexed attribute searches over non-indexed ones for performance.
- Implement appropriate pagination for large result sets.
- For read-heavy operations at 100,000+ object scale, evaluate ForEach-Object -Parallel (PS 7+) or runspace pools rather than serial iteration. Pagination and property-limiting reduce payload size but do not address wall-clock time on bulk reads; state per-function whether parallelism was considered and why it was or wasn't used.
- Prefer existing identity helpers (`Test-IsValidSID`, `Get-AdObjectType`, `Get-AdWellKnownSID`) over direct resolution logic.

### Lazy GUID Resolution

Build a compiled regex pattern once before any loop, then reuse it inside the loop:

```powershell
# Build pattern before the loop — uses Generic.List[string] per Section 4 rules
[System.Collections.Generic.List[string]]$GUIDPatterns = [System.Collections.Generic.List[string]]::new()
foreach ($RightName in $RightNames) {
    if ($RightName -in $Variables.ExtendedRightsMap.Keys) {
        $GUIDPatterns.Add([regex]::Escape($Variables.ExtendedRightsMap[$RightName]))
    } #end If
} #end ForEach
[string]$Pattern = $GUIDPatterns -join '|'

# Reuse compiled pattern inside the loop
foreach ($Event in $Events) {
    if ($Event.Properties -match $Pattern) { ... }
} #end ForEach
```

## 8. Copilot Instruction Hints

- If multiple patterns are possible, suggest the most readable and maintainable first, and annotate why.
- Always format generated code with end markers.
- When pasting or completing partial code, align output with the surrounding style automatically.

## 9. Testing

- Include Pester test files with naming convention `[FunctionName].Tests.ps1`.
- Cover parameter validation, functionality, error handling, edge cases.
- Minimum coverage gate: 80% line coverage per function, enforced in CI. Below this, the PR should not merge without an explicit documented exception.
- Mock external dependencies for independent testing.
- Test pipeline input scenarios.
- Test `ShouldProcess` functionality where implemented.
- For `Set-*/Remove-*` functions, include an explicit "run twice" test asserting the second run produces no error and no unintended state change (see idempotency requirement, Section 3).
- Consider including performance tests for functions that handle large datasets.

### Test Coverage Types for Security Audit Functions

| Test Type       | Purpose                  | Example                                        |
| :-------------- | :----------------------- | :--------------------------------------------- |
| **Unit**        | Function logic isolation | GUID matching, SID parsing logic               |
| **Integration** | Module variable usage    | Verify `ExtendedRightsMap` is loaded           |
| **Functional**  | End-to-end audit flow    | Run full audit against a test domain           |
| **Performance** | Large dataset handling   | Process 100K+ objects within time limit        |
| **Negative**    | Error handling paths     | Missing module, invalid paths, inaccessible DC |

### Security Audit Test Pattern

```powershell
Describe 'Get-DCSyncAttack' {
    Context 'Module Variables' {
        It 'Should validate ExtendedRightsMap exists' { ... }
    } #end Context
    Context 'Permission Audit' {
        It 'Should identify DC accounts with replication rights' { ... }
        It 'Should flag non-DC accounts as high risk' { ... }
    } #end Context
    Context 'Event Analysis' {
        It 'Should parse Event ID 4662 correctly' { ... }
        It 'Should detect suspicious replication requests' { ... }
    } #end Context
    Context 'Output' {
        It 'Should return consistent PSCustomObject' { ... }
        It 'Should support export with -WhatIf' { ... }
    } #end Context
} #end Describe
```

## 10. Documentation

- **Function Documentation:** Use comment-based help for all functions. Include:
  - `.SYNOPSIS`: Brief description of function purpose.
  - `.DESCRIPTION`: Detailed description of function functionality.
  - `.PARAMETER ParameterName`: Description of parameter purpose, expected values, and behavior.
  - `.EXAMPLE`: Example usage with description.
  - `.INPUTS`: .NET types of objects that can be piped to the function.
  - `.OUTPUTS`: .NET type of the objects that the cmdlet returns.
  - `.NOTES`: Used CMDlets/Functions table as described `Used CMDlets/Functions table`
  - `.NOTES`: Used change control table as described `Change Control Table`
  - `.LINK`: Github repository and specific function.
  - `.LINK`: Relevant documentation or external resources.
  - `.COMPONENT`: The component or module the function belongs to.
  - `.ROLE`: The administrative role required to run the function.
  - `.FUNCTIONALITY`: A high-level description of what the function does.
- **Comment-Based help location**: place the help block immediately inside the function's opening brace, before [CmdletBinding()] and [OutputType()]. This is the placement Get-Help and PlatyPS parse correctly.

```powershell
  function Get-ADUserPermission {
      <#
      .SYNOPSIS
          Retrieves effective permissions for an AD user.
      .DESCRIPTION
          ...
      #>
      [CmdletBinding()]
      [OutputType([PSCustomObject])]
      param ( ... )
  } #end Function Get-ADUserPermission
```

- Ensure all tooling and Copilot prompts are tuned to parse help blocks placed after the function declaration.
- Document code blocks and include in-line documentation with clear comments.

## 11. Tooling & Automation

- **EditorConfig:** Enforce indentation and line length.
- **PSScriptAnalyzer:** Use custom ruleset aligned with this guide.
- **Git Hooks:** Pre-commit check for style compliance.
- **Copilot Prompting:** Reference `.prompt.md` and `.json` files.
- **Pester Tests:** Use `Invoke-Pester` for running testsgated at 80% coverage per Section 9.
- **PlatyPS:** Use for generating and maintaining module documentation.

## 12. End Markers

- Ensure pre-commit hooks strip or validate `#end` markers where CI/CD or automation tools may not tolerate them.

Explicitly mark the end of code blocks with corresponding `#end` markers:

| Block Type          | Required End Marker      |
| :------------------ | :----------------------- |
| `Function`          | `#end Function <Name>`   |
| `Begin`             | `#end Begin`             |
| `Process`           | `#end Process`           |
| `End`               | `#end End`               |
| `If`                | `#end If`                |
| `If-Else`           | `#end If-Else`           |
| `If-ElseIf`         | `#end If-ElseIf`         |
| `If-ElseIf-Else`    | `#end If-ElseIf-Else`    |
| `Try-Catch`         | `#end Try-Catch`         |
| `Try-Catch-Finally` | `#end Try-Catch-Finally` |
| `ForEach`           | `#end ForEach`           |
| `For`               | `#end For`               |
| `Switch`            | `#end switch`            |
| `While`             | `#end While`             |
| `Do-While`          | `#end Do-While`          |

## 13. Used CMDlets/Functions table

This example table will contain every CMDlet or Function used in the code block, including the module or namespace it belongs to. This is useful for understanding dependencies and ensuring that all required modules are imported.

```powershell
# Used CMDlets/Functions table
  .NOTES
    Used Functions:
      Name                                       ║ Module/Namespace
      ═══════════════════════════════════════════╬══════════════════════════════
      Get-ADObject                               ║ ActiveDirectory
      Write-Verbose                              ║ Microsoft.PowerShell.Utility
      Get-FunctionDisplay                        ║ EguibarIT.HousekeepingPS
```

## 14. Change Control table

This section is used to track changes made to the code block, including version updates, date of modification, and the person who last modified it. This is useful for maintaining a history of changes and ensuring accountability.

- Increase version if existing. Start at 1.0 for new code blocks.
- Add or update date of modification.
- Add last modified by information.

  ```powershell
    .NOTES
      Version:         1.2
      DateModified:    7/Apr/2025
      LastModifiedBy:  Vicente R. Eguibar
                vicente@eguibarit.com
                Eguibar IT
                http://www.eguibarit.com
  ```

## 15. Output Structuring

### Structured Result Object for Security Audit Functions

Security audit functions return a consistent `PSCustomObject` that supports pipeline automation and CSV export. Properties must follow this order: Metadata → Counts → Assessment → Actions → Details.

```powershell
[PSCustomObject]@{
    # Audit Metadata
    AuditTimestamp     = Get-Date
    DomainName         = $Variables.DnsFqdn
    DomainDN           = $Variables.AdDN

    # Finding Counts
    TotalItemsAudited  = $Total
    ExpectedCount      = $Expected
    UnexpectedCount    = $Unexpected
    SuspiciousCount    = $SuspiciousEventList.Count

    # Assessment
    IsSecure           = ($Unexpected -eq 0 -and $SuspiciousEventList.Count -eq 0)
    RiskLevel          = $RiskLevel   # 'Secure' | 'High' | 'Critical'

    # Actionable Output
    RecommendedActions = [string[]]@( 'action1', 'action2' )
    ExportedReports    = [string[]]@()

    # Detailed Results (for automation)
    NonCompliantItems  = $NonCompliantList
    SuspiciousEvents   = $SuspiciousEventList
}
```

### Export Functionality Pattern

Place export logic in the `End` block, guarded by `ShouldProcess`:

```powershell
End {
    if ($PSBoundParameters.ContainsKey('ExportPath')) {
        if ($PSCmdlet.ShouldProcess($ExportPath, 'Export audit reports')) {
            if (-not (Test-Path -Path $ExportPath)) {
                New-Item -ItemType Directory -Path $ExportPath -Force | Out-Null
            } #end If

            if ($NonCompliantList.Count -gt 0) {
                $NonCompliantList | Export-Csv -Path (Join-Path $ExportPath 'Findings.csv') -NoTypeInformation
            } #end If

            $SummaryText | Out-File -FilePath (Join-Path $ExportPath 'Summary.txt')

            $AuditResult.ExportedReports = @(
                (Join-Path $ExportPath 'Findings.csv'),
                (Join-Path $ExportPath 'Summary.txt')
            )
        } #end If ShouldProcess
    } #end If ExportPath
} #end End
```

## 16. Module Integration

### Validating Module Variables in Begin Block

Always validate required module variables before the main logic runs:

```powershell
Begin {
    Set-StrictMode -Version Latest

    if ($null -eq $Variables -or $Variables.ExtendedRightsMap.Count -eq 0) {
        $PSCmdlet.ThrowTerminatingError(
            [System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new(
                    'Module variables not initialized. Ensure Initialize-ModuleVariable was called.'
                ),
                'ModuleNotInitialized',
                [System.Management.Automation.ErrorCategory]::InvalidOperation,
                $null
            )
        )
    } #end If
} #end Begin
```

### Using Import-MyModule

Always use `Import-MyModule` (not `Import-Module`) for graceful dependency loading:

```powershell
try {
    $SplatParams = @{
        Name        = 'ActiveDirectory'
        Force       = $true
        Verbose     = $VerbosePreference
        ErrorAction = 'Stop'
    }
    Import-MyModule @SplatParams
} catch {
    Write-Error -Message 'ActiveDirectory module required'
    throw
} #end Try-Catch
```

### Function Header and Footer Logging

All security functions emit structured header and footer messages in `Begin` and `End` blocks:

```powershell
Begin {
    if ($null -ne $Variables -and $null -ne $Variables.HeaderSecurity) {
        $txt = ($Variables.HeaderSecurity -f
            (Get-Date).ToString('dd/MMM/yyyy'),
            $MyInvocation.MyCommand,
            (Get-FunctionDisplay -Hashtable $PsBoundParameters -Verbose:$false)
        )
        Write-Verbose -Message $txt
    } #end If
} #end Begin

End {
    if ($null -ne $Variables -and $null -ne $Variables.FooterSecurity) {
        $txt = ($Variables.FooterSecurity -f
            $MyInvocation.InvocationName,
            'completed audit.'
        )
        Write-Verbose -Message $txt
    } #end If
} #end End
```

## 17. Security Audit Function Checklist

When implementing security audit and detection functions, verify:

- [ ] `[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]` with `[OutputType([PSCustomObject])]`
- [ ] All parameters documented with `HelpMessage` and `PSDefaultValue`
- [ ] Three-phase pattern: Configuration audit → Log analysis → Risk assessment (see Section 3)
- [ ] `Generic.List[T]` for all dynamic collections; no `@()` with `+=` (see Section 4)
- [ ] Module variables validated in `Begin` block (see Section 16)
- [ ] `Import-MyModule` used for dependency loading (see Section 16)
- [ ] Structured `PSCustomObject` returned with standard property order (see Section 15)
- [ ] Export functionality guarded by `ShouldProcess` in `End` block (see Section 15)
- [ ] Layered `try-catch` handles partial vs. fatal failures (see Section 6)
- [ ] Header/footer logging uses `$Variables.HeaderSecurity` / `$Variables.FooterSecurity` (see Section 16)
- [ ] Pester tests cover all five types: Unit, Integration, Functional, Performance, Negative (see Section 9)
