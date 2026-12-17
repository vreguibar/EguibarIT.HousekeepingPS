---
applyTo: "**"
---

# Advanced PowerShell Code Generation Patterns

This document provides sophisticated patterns for GitHub Copilot to generate more intelligent and context-aware PowerShell code.

## 📦 Module Variable Usage Pattern

The module initializes `$Variables` and `$Constants` at import time. These are available in every function scope. **Copilot must use them directly — never create a local copy.**

```powershell
# CORRECT — inline reference to the module variable
[string]$AdminSDHolderDN = ('CN=AdminSDHolder,CN=System,{0}' -f $Variables.AdDN)
Write-Verbose -Message ('Domain: {0}' -f $Variables.DnsFqdn)
if ($Constants.SidRegEx.IsMatch($IdentityRef)) { ... }

# WRONG — pointless local alias
[string]$DomainDN   = $Variables.AdDN      # DO NOT
[string]$DomainName = $Variables.DnsFqdn   # DO NOT

# EXCEPTION — local var is correct when it holds a conditional/computed value
[string]$EffectiveBase = $Variables.AdDN   # initialised from module var…
if ($PSBoundParameters.ContainsKey('SearchBase')) {
    $EffectiveBase = $SearchBase           # …but may be overridden by caller
} #end if
```

| Module variable             | Type        | Content                  |
| --------------------------- | ----------- | ------------------------ |
| `$Variables.AdDN`           | `string`    | Domain DistinguishedName |
| `$Variables.DnsFqdn`        | `string`    | Domain DNS FQDN          |
| `$Variables.WellKnownSIDs`  | `hashtable` | SID → name map           |
| `$Variables.HeaderSecurity` | `string`    | Standard function header |
| `$Variables.FooterSecurity` | `string`    | Standard function footer |
| `$Constants.SidRegEx`       | `Regex`     | Compiled SID pattern     |
| `$Constants.DnRegEx`        | `Regex`     | Compiled DN pattern      |
| `$Constants.GuidRegEx`      | `Regex`     | Compiled GUID pattern    |
| `$Constants.EmailRegEx`     | `Regex`     | Compiled email pattern   |

**Regex `Compiled` flag — mandatory for module-level constants.** All `[Regex]` instances stored in `$Constants` must combine `IgnoreCase` with `Compiled` using `-bor`:

```powershell
# CORRECT — JIT-compiles the pattern at load time; much faster for repeated calls
[RegEx]::new('^S-1-...', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase -bor
                          [System.Text.RegularExpressions.RegexOptions]::Compiled)

# WRONG — interpreted on every call
[RegEx]::new('^S-1-...', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
```

Do **not** add `Compiled` to throwaway local regex objects — compile cost exceeds benefit for single-use patterns.

## 🗂️ Splatting Pattern (Mandatory)

Every cmdlet call with more than one parameter line must use `$SplatParams`. Backtick (`` ` ``) line continuation is **forbidden**.

- Declare `$SplatParams = $null` in the `begin` block Variables Definition section.
- Reassign `$SplatParams` for each new call; never create `$Splat1`, `$Splat2`.
- **Anti-pattern — do not pre-allocate a case-insensitive hashtable for `$Splat` when it will immediately be overwritten.** The allocation is wasted:

  ```powershell
  # WRONG — allocates OrdinalIgnoreCase hashtable, then discards it on the next line
  [hashtable]$Splat = [hashtable]::New([StringComparer]::OrdinalIgnoreCase)
  $Splat = @{ Identity = $Name; ErrorAction = 'Stop' }

  # CORRECT — declare with empty literal; the assignment below provides the actual content
  [hashtable]$Splat = @{}
  $Splat = @{ Identity = $Name; ErrorAction = 'Stop' }
  ```

  Use `[hashtable]::New([StringComparer]::OrdinalIgnoreCase)` only for **long-lived lookup tables** that must survive many key lookups (e.g., `$GuidMap`, `$ExtendedRightsMap`).

```powershell
begin {
    ...
    ##############################
    # Variables Definition
    $SplatParams = $null
    ...
} #end begin

process {
    $SplatParams = @{
        Identity    = $GroupName
        Recursive   = $true
        ErrorAction = 'Stop'
    }
    $Members = Get-ADGroupMember @SplatParams

    $SplatParams = @{
        Activity        = 'Audit Progress'
        Status          = 'Phase 1/3: Collecting members'
        PercentComplete = 10
    }
    Write-Progress @SplatParams
} #end process
```

## 🗃️ Collection Type Selection

| Use case                         | Type                   | Example                                                                |
| -------------------------------- | ---------------------- | ---------------------------------------------------------------------- |
| Audit findings / result objects  | `List[PSCustomObject]` | `$Findings = [System.Collections.Generic.List[PSCustomObject]]::new()` |
| String lists (names, paths, DNs) | `List[string]`         | `$DCList = [System.Collections.Generic.List[string]]::new()`           |
| WinEvent / heterogeneous objects | `List[object]`         | `$Events = [System.Collections.Generic.List[object]]::new()`           |
| Unique items (membership checks) | `HashSet[string]`      | `$Seen = [System.Collections.Generic.HashSet[string]]::new(...)`       |
| Fixed-size known set             | `@()` array            | `[string[]]$Groups = @('Domain Admins','Schema Admins')`               |

`[System.Collections.ArrayList]` is **deprecated** — do not write new code using it.

## 🧠 Intelligent Function Analysis

### Function Complexity Detection

```yaml
triggers:
  high_complexity:
    - cyclomatic_complexity > 10
    - parameter_count > 8
    - line_count > 200

responses:
  suggest_refactoring:
    - "Consider breaking this function into smaller, focused functions"
    - "This function might benefit from extracting helper functions"
    - "Consider using parameter sets to simplify the interface"
        - "Do not define helper functions inside other functions; create them under Private/"
```

### Context-Aware Suggestions

```powershell
# When Copilot detects AD operations, it should automatically suggest:

# 1. Performance optimizations
if ($LargeResultSet) {
    $Splat.Add('PageSize', 1000)
    $Splat.Add('SizeLimit', 0)
}

# 2. Security validations
[ValidateScript({
    if (-not (Test-IsValidDN -ObjectDN $_)) {
        throw 'Invalid Distinguished Name format'
    }
    if (-not (Test-ADObject -Identity $_ -ErrorAction SilentlyContinue)) {
        throw 'AD object does not exist'
    }
    return $true
})]

# 3. Error handling patterns
try {
    $Result = Get-ADObject @Splat
} catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] {
    Write-Warning "Object not found: $Identity"
    return $null
} catch [Microsoft.ActiveDirectory.Management.ADInvalidCredentialsException] {
    Write-Error "Invalid credentials provided"
    throw
} catch [System.UnauthorizedAccessException] {
    Write-Error "Insufficient permissions to access: $Identity"
    throw
}
```

## 🎯 Smart Template Selection

### Function Type Detection

```powershell
# Copilot should detect function intent and apply appropriate templates:

# DELEGATION FUNCTIONS
# Pattern: Set-.*Delegate.*, Grant-.*Permission.*
# Template: delegation-function-template.ps1
# Features: ShouldProcess, credential validation, tiered permissions

# VALIDATION FUNCTIONS
# Pattern: Test-.*, Confirm-.*, Assert-.*
# Template: validation-function-template.ps1
# Features: Boolean return, input sanitization, comprehensive testing

# RETRIEVAL FUNCTIONS
# Pattern: Get-.*, Find-.*, Search-.*
# Template: retrieval-function-template.ps1
# Features: Filtering, pagination, object caching

# MODIFICATION FUNCTIONS
# Pattern: Set-.*, Update-.*, Modify-.*
# Template: modification-function-template.ps1
# Features: ShouldProcess, backup/rollback, change tracking
```

## 🔍 Advanced Pattern Recognition

### Security-First Code Generation

```powershell
# When generating security-related functions, Copilot should:

# 0. Avoid hardcoded SID literals
#    Use $Variables.WellKnownSIDs for lookup and module SID helpers for validation.

# 1. Always validate principals
param(
    [Parameter(Mandatory = $true)]
    [ValidateScript({
        # Validate SID format
        if ($_ -match '^S-\d-\d+-(\d+-){1,14}\d+$') { return $true }
        # Validate DN format
        if ($_ -match '^(CN|OU|DC)=.+') { return $true }
        # Validate SAM format
        if ($_ -match '^[^\\]+\\[^\\]+$' -or $_ -match '^[^@]+@[^@]+$') { return $true }
        throw 'Invalid principal format'
    })]
    [String]$Principal
)

# 2. Implement tiered access validation
if ($TierLevel -eq 0 -and -not (Test-IsTier0Admin)) {
    throw 'Tier 0 operations require Tier 0 administrative privileges'
}

# 3. Add comprehensive logging
Write-AuditLog -Action 'PermissionGranted' -Target $Principal -Details $Permission -TierLevel $TierLevel
```

### Performance-Optimized Patterns

```powershell
# For large-scale operations, Copilot should suggest:

# 1. Batch processing with progress
$BatchSize = 100
$Batches = [Math]::Ceiling($Items.Count / $BatchSize)

for ($i = 0; $i -lt $Batches; $i++) {
    $StartIndex = $i * $BatchSize
    $EndIndex = [Math]::Min(($i + 1) * $BatchSize - 1, $Items.Count - 1)
    $CurrentBatch = $Items[$StartIndex..$EndIndex]

    Write-Progress -Activity 'Processing items' -Status "Batch $($i + 1) of $Batches" -PercentComplete (($i + 1) / $Batches * 100)

    # Process batch
    $Results += Process-Batch -Items $CurrentBatch
}

# 2. Memory-efficient result handling
[System.Collections.Generic.List[PSCustomObject]]$Results = @()
# Instead of: $Results = @()

# 3. Connection reuse patterns
$ADSession = New-PSSession -ComputerName $DomainController
try {
    $Results = Invoke-Command -Session $ADSession -ScriptBlock {
        # Bulk operations here
    }
} finally {
    Remove-PSSession -Session $ADSession -ErrorAction SilentlyContinue
}
```

## 🧪 Testing Intelligence

### Auto-Generated Test Scenarios

```powershell
# Copilot should automatically suggest these test cases:

Describe 'Security Function Tests' {
    Context 'Privilege Validation' {
        It 'Should reject operations from non-privileged users' {
            Mock Test-IsTier0Admin { return $false }
            { Set-TierZeroPermission -Target 'CN=Test' } | Should -Throw '*Tier 0*'
        }
    }

    Context 'Input Validation' {
        It 'Should reject malformed distinguished names' {
            { Get-ADObjectSecure -Identity 'InvalidDN' } | Should -Throw '*Invalid*'
        }

        It 'Should handle injection attempts' {
            $MaliciousInput = "CN=Test;(objectClass=*)"
            { Get-ADObjectSecure -Identity $MaliciousInput } | Should -Throw
        }
    }

    Context 'Performance Tests' {
        It 'Should handle large result sets efficiently' {
            Mock Get-ADObject { 1..10000 | ForEach-Object { [PSCustomObject]@{ Name = "Object$_" } } }

            $Measure = Measure-Command { Get-LargeADSet }
            $Measure.TotalSeconds | Should -BeLessThan 30
        }
    }
}
```

## 🎨 Code Style Intelligence

### Automatic Code Formatting

```powershell
# Copilot should automatically apply these formatting rules:

# 1. Consistent parameter alignment
[Parameter(
    Mandatory                       = $true,
    ValueFromPipeline               = $true,
    ValueFromPipelineByPropertyName = $true,
    Position                        = 0,
    HelpMessage                     = 'Identity of the target object'
)]

# 2. Proper hashtable initialization
[hashtable]$Splat = [hashtable]::New([StringComparer]::OrdinalIgnoreCase)

# 3. String formatting consistency
$Message = 'Processing {0} with {1} permissions' -f $Identity, $Permission
# Instead of: $Message = "Processing $Identity with $Permission permissions"

# 4. Error message formatting
Write-Error -Message ('Failed to process {0}: {1}' -f $Identity, $_.Exception.Message)
```

## 🔄 Continuous Learning Patterns

### Feedback Integration

```yaml
copilot_learning:
  positive_patterns:
    - Functions that pass all Pester tests
    - Code that follows PSScriptAnalyzer rules
    - Functions with comprehensive error handling
    - Performance-optimized LDAP operations

  improvement_areas:
    - Functions requiring manual fixes
    - Code that triggers security warnings
    - Performance bottlenecks in large environments
    - Missing or inadequate documentation
```
