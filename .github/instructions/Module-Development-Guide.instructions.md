---
applyTo: "**"
---

# PowerShell Module Development Guide

This document provides comprehensive guidance for developing, structuring, and maintaining PowerShell modules in the `EguibarIT.HousekeepingPS` ecosystem.

## Table of Contents

1. Getting Started
2. Module Structure
3. Module Architecture
4. Function Structure Template
5. Module Design Best Practices
6. Pester Testing Integration
7. Publishing to PowerShell Gallery
8. Additional Resources

## 1. Getting Started

### Prerequisites

- PowerShell 5.1 or PowerShell 7+
- Active Directory PowerShell Module
- Visual Studio Code (recommended)
- Pester 5.x for testing

### Development Environment Setup

```powershell
# Import module for development
Import-Module .\EguibarIT.HousekeepingPS.psd1 -Force

# Install development dependencies
Install-Module Pester -Scope CurrentUser -Force
Install-Module PSScriptAnalyzer -Scope CurrentUser -Force
```

## 2. Module Structure

### Copilot Hints

- When generating module scaffolding, follow this folder layout.
- Prefer existing templates in `./.github/templates/` unless a unique structure is required.
- When generating new module components, ensure test scaffolding and code snippets are aligned with the `Code-Style.instructions.md` and `Debugging-Guide.instructions.md`.

### Standard Folder Organization

```text
EguibarIT.HousekeepingPS/
├── .github/
│   ├── config/                         # Machine-readable coding and testing configuration
│   ├── instructions/                   # Repository-wide Copilot instruction files
│   ├── patterns/                       # Structured code-generation patterns
│   ├── references/                     # Quick references and supporting guides
│   ├── scripts/                        # Automation and code-quality scripts
│   ├── skills/                         # Reusable repository skills
│   ├── templates/                      # PowerShell function and Pester test templates
│   ├── workflows/                      # GitHub Actions workflows
│   ├── copilot-instructions.md         # Main Copilot guidance
│   ├── mcp.json                        # MCP configuration
│   └── README.md                       # AI guidance documentation
├── .git/                               # Git repository metadata
├── .vscode/
│   ├── extensions.json
│   ├── launch.json
│   ├── powershell.code-snippets
│   ├── PSScriptAnalyzerSettings.psd1
│   ├── settings.json
│   └── tasks.json
├── Classes/
│   ├── Class.Events.cs
│   └── Class.LoadCSharpFiles.ps1
├── Docs/                               # Generated and maintained function documentation
├── Enums/
│   ├── Enum.Constants.ps1
│   ├── Enum.Variables.ps1
│   └── Enum.WellKnownSids.ps1
├── Example/                            # Usage examples
├── Private/                            # Internal module functions
├── Public/
│   └── Logging/                        # Public custom logging functions
├── Tests/                              # Pester tests
├── .gitignore
├── Config.xml                          # Module configuration data
├── EguibarIT.HousekeepingPS.psd1                      # Module manifest
├── EguibarIT.HousekeepingPS.psm1                      # Module script
├── GPO-Archive_V1.0.zip
├── LICENSE
├── README.md
└── To-Do.txt
```

### Manifest (`.psd1`) Guidelines

- Always include `RequiredModules`, `FunctionsToExport`, and `CmdletsToExport`.
- Use `PrivateData` for versioning or tagging.

### Script Module (`.psm1`) Guidelines

- Load public/private functions via `Get-ChildItem` and `Dot-Sourcing`.
- Never hard-code paths; always use `$PSScriptRoot`.
- Avoid logic in the module root; define functions only.

## 3. Module Architecture

### Module Initialization System

The module uses a sophisticated initialization system centered around the `$Variables` hashtable (populated by `Initialize-ModuleVariable`):

```powershell
$Variables = @{
    AdDN                     = $null  # Domain DN
    defaultNamingContext     = $null  # Default naming context
    GuidMap                  = @{}    # Schema mappings
    ExtendedRightsMap        = @{}    # Extended rights mappings
    WellKnownSIDs            = @{}    # Well-known SIDs
    Header                   = $null  # Function header template
    Footer                   = $null  # Function footer template
}
```

### Tier Architecture

The module implements Microsoft's three-tier administrative model:

- **Tier 0**: Domain Controllers (suffix: T0)
- **Tier 1**: Server Administrators (suffix: T1)
- **Tier 2**: Workstation Administrators (suffix: T2)

### XML Configuration System

`Config.xml` drives naming conventions and OU structure:

```xml
<N>
    <NC>
        <LocalDomainGroupPreffix>SL</LocalDomainGroupPreffix>
        <GlobalGroupPreffix>SG</GlobalGroupPreffix>
        <UniversalGroupPreffix>SU</UniversalGroupPreffix>
        <AdminAccSufix0>T0</AdminAccSufix0>
        <AdminAccSufix1>T1</AdminAccSufix1>
        <AdminAccSufix2>T2</AdminAccSufix2>
    </NC>
</N>
```

## 4. Function Structure Template

All functions must use the `$Variables.Header`/`$Variables.Footer` pattern and follow the Begin/Process/End structure:

```powershell
function Get-Function {
    <#
        .SYNOPSIS
            Brief description

        .DESCRIPTION
            Detailed description

        .PARAMETER Identity
            Parameter description with examples

        .EXAMPLE
            Example of usage 1

        .EXAMPLE
            Example of usage 2

        .EXAMPLE
            Example of usage 3

        .OUTPUTS
            Outputs provided by the function

        .NOTES
            Used Functions:
                Name                                   ║ Module/Namespace
                ═══════════════════════════════════════╬══════════════════════════════
                Add-ADGroupMember                      ║ ActiveDirectory
                Get-ADGroupMember                      ║ ActiveDirectory
                Get-ADObject                           ║ ActiveDirectory
                Get-AdObjectType                       ║ EguibarIT
                Write-CustomLog                        ║ EguibarIT
                Write-CustomError                      ║ EguibarIT
                Get-FunctionDisplay                    ║ EguibarIT
                Import-MyModule                        ║ EguibarIT
                Write-Verbose                          ║ Microsoft.PowerShell.Utility
                Write-Debug                            ║ Microsoft.PowerShell.Utility
                Write-Error                            ║ Microsoft.PowerShell.Utility
                Write-Warning                          ║ Microsoft.PowerShell.Utility
                Write-Progress                         ║ Microsoft.PowerShell.Utility

        .NOTES
            Version:         2.2
            DateModified:    23/May/2025
            LastModifiedBy:  Vicente Rodriguez Eguibar
                            vicente@eguibar.com
                            Eguibar IT
                            http://www.eguibarit.com

        .LINK
            https://github.com/vreguibar/EguibarIT.HousekeepingPS/blob/main/Public/Set-PrivilegedUsersHousekeeping.ps1

        .LINK
            https://docs.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/
            implementing-least-privilege-administrative-models

        .LINK
            http://blogs.technet.com/b/lrobins/archive/2011/06/23/quot-admin-free-quot-active-directory-and-
            windows-part-1-understanding-privileged-groups-in-ad.aspx

        .LINK
            http://blogs.msmvps.com/acefekay/2012/01/06/using-group-nesting-strategy-ad-best-practices-for-group-strategy/

        .COMPONENT
            Active Directory

        .ROLE
            Identity Management

        .FUNCTIONALITY
            Group Management
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'Medium'
    )]
    [OutputType([PSCustomObject])]

    param(
        [Parameter(
            Mandatory = $true,
             ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $False,
            Position = 0,
            HelpMessage = 'Identity description'
        )]
        [ValidateScript({
            Test-IsValidDN -ObjectDN $_
        })]
        [String]$Identity
    )

    Begin {
        Set-StrictMode -Version Latest

        if ($null -ne $Variables -and $null -ne $Variables.Header) {
            $txt = ($Variables.Header -f
                (Get-Date).ToString('dd/MMM/yyyy'),
                $MyInvocation.Mycommand,
                (Get-FunctionDisplay -Hashtable $PsBoundParameters)
            )
            Write-Verbose -Message $txt
        } #end if

        ##############################
        # Module imports

         ##############################
        # Variables Definition

        [hashtable]$Splat = @{}
        [System.Collections.Generic.List[object]]$Results = [System.Collections.Generic.List[object]]::new()

    } #end Begin

    Process {
        try {
            if ($PSCmdlet.ShouldProcess($Identity, 'Process object')) {
                $Splat = @{
                    Identity    = $Identity
                    ErrorAction = 'Stop'
                }
                $ADObject = Get-ADObject @Splat
                $Results.Add($ADObject)
            } #end if
        } catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] {
            Write-Warning -Message ('Object not found: {0}' -f $Identity)
        } catch {
            Write-Error -Message ('Error processing {0}: {1}' -f $Identity, $_.Exception.Message)
        } #end try-catch
    } #end Process

    End {
        if ($null -ne $Variables -and $null -ne $Variables.Footer) {
            $txt = ($Variables.Footer -f $MyInvocation.InvocationName, 'processing objects')
            Write-Verbose -Message $txt
        } #end if

        return $Results
    } #end End
}
```

### Identity Validation Pattern (multi-format)

```powershell
[Parameter(Mandatory = $true)]
[ValidateScript({
    if (Test-IsValidDN  -ObjectDN  $_) { return $true }
    if (Test-IsValidSID -ObjectSid $_) { return $true }
    if (Test-IsValidGUID -ObjectGUID $_) { return $true }
    if ($_ -match '^[^"\\[\\]:;|=,+*?<>/@\\\\]+$') { return $true }  # sAMAccountName
    throw 'Invalid identity format'
})]
[Alias('DN', 'DistinguishedName', 'SID', 'GUID')]
[String]$Identity
```

## 5. Module Design Best Practices

- **Single Responsibility Principle:** Each function should do one thing well.
- **Consistent Parameter Names:** Use standard PowerShell parameter names.
- **Pipeline Support:** Support for pipeline input where appropriate.
- **Proper Error Handling:** Use try/catch blocks and return meaningful errors. (Refer to [Code Style Guide](./Code-Style.instructions.md) for detailed error handling).
- **Verbose Output:** Include verbose output for debugging and tracing.
- **Module Scope:** Use script-scoped variables for internal state.
- **Configuration Management:** Store user settings in appropriate locations.
- **Idempotency:** Ensure functions can be run multiple times without changing the result beyond the initial execution.
- **Helper Functions:** Do not define helper/supporting functions inside other functions; create them under `Private/` with full comment-based help.
- **Well-Known SIDs:** Never hardcode Well-Known SIDs; use `$Variables.WellKnownSIDs` and existing SID helper functions.

## 6. Pester Testing Integration

- All module functions should have corresponding Pester tests.
- Test files should follow the convention: `[FunctionName].Tests.ps1`.
- Test files should reside in the `.\Tests\` folder within the module.
- **Basic Test Structure Example:**

  ```powershell
  BeforeAll {
      # Import module
      $ModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\\..\\{{moduleName}}.psd1'
      Import-Module -Name $ModulePath -Force

      # Mock module variables
      $Global:Variables = @{
          Header = 'Module header template'
          Footer = 'Module footer template'
      }

      # Mock Active Directory cmdlets
      Mock -CommandName Get-ADObject -MockWith {
          [PSCustomObject]@{
              DistinguishedName = 'CN=Test,DC=domain,DC=com'
              ObjectClass       = 'user'
          }
      }
  }

  Describe '{{functionName}}' {
      Context 'Parameter validation' {
          It 'Should have mandatory Identity parameter' {
              (Get-Command {{functionName}}).Parameters['Identity'].Attributes.Mandatory | Should -BeTrue
          }

          It 'Should accept pipeline input' {
              (Get-Command {{functionName}}).Parameters['Identity'].Attributes.ValueFromPipeline | Should -BeTrue
          }
      }

      Context 'Function behavior' {
          It 'Should return expected results' {
              $Result = {{functionName}} -Identity 'CN=Test,DC=domain,DC=com'
              $Result | Should -Not -BeNullOrEmpty
          }

          It 'Should call expected AD cmdlets' {
              {{functionName}} -Identity 'CN=Test,DC=domain,DC=com'
              Should -Invoke -CommandName Get-ADObject -Times 1 -Exactly
          }
      }

      Context 'Error handling' {
          It 'Should handle non-existent objects gracefully' {
              Mock -CommandName Get-ADObject -MockWith {
                  throw [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException]::new()
              }
              { {{functionName}} -Identity 'CN=NonExistent,DC=domain,DC=com' } | Should -Not -Throw
          }
      }

      Context 'ShouldProcess' {
          It 'Should support WhatIf parameter' {
              { {{functionName}} -Identity 'CN=Test,DC=domain,DC=com' -WhatIf } | Should -Not -Throw
          }
      }
  }

  AfterAll {
      Remove-Module -Name EguibarIT -Force
  }
  ```

### Running Tests

```powershell
# Run specific function test
Invoke-Pester -Path '.\Tests\FunctionName.Tests.ps1' -Output Detailed

# Run all tests
Invoke-Pester -Path '.\Tests\' -Output Detailed

# Run with code coverage
Invoke-Pester -Path '.\Tests\' -CodeCoverage '.\Public\*.ps1' -Output Detailed
```

- Refer to [Pester Test Template Prompt](../prompts/test-template.prompt.md) for a comprehensive Pester test template.

## 7. Publishing to PowerShell Gallery

### Pre-Publishing Checklist

1. All tests pass: `Invoke-Pester -Path .\Tests\`
2. Code analysis clean: `Invoke-ScriptAnalyzer -Path .\`
3. Version updated in manifest (`.psd1`)
4. `CHANGELOG.md` updated
5. Documentation current

### Publish Commands

```powershell
# Dry run
Publish-Module -Path .\EguibarIT -WhatIf

# Publish to gallery
Publish-Module -Path 'Path\To\ModuleFolder' -NuGetApiKey 'your-api-key' -Repository PSGallery
```

## 8. Additional Resources

- [PowerShell Module Development in a Month of Lunches](https://www.manning.com/books/powershell-module-development-in-a-month-of-lunches)
- [PowerShell Gallery Publishing Guidelines](https://docs.microsoft.com/en-us/powershell/scripting/gallery/concepts/publishing-guidelines)
- [PowerShell Module Manifest Documentation](https://docs.microsoft.com/en-us/powershell/scripting/developer/module/how-to-write-a-powershell-module-manifest)

---

## 9. PSScriptAnalyzer — Operational Notes

### CI Scan Scope

Never run `Invoke-ScriptAnalyzer -Path . -Recurse` from the repo root — it sweeps up `.github\scripts\`, `Tests\`, templates, and other non-module files, producing hundreds of false-priority findings. Scope explicitly to module source directories:

```powershell
# Correct — module source only
foreach ($Dir in @('Public','Private','Enums','Classes')) {
    Invoke-ScriptAnalyzer -Path ".\$Dir" -Recurse -Settings PSScriptAnalyzerSettings.psd1
}
# Tests can be added separately if desired
```

The `pipeline.yml` already uses this pattern; ensure `powershell-quality.yml` matches.

### Suppressing False-Positive Rules

Use `[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute]` for rules that are genuinely inapplicable. Place it immediately before `[CmdletBinding()]`:

```powershell
# LAPS is an acronym — the trailing 'S' is not a plural suffix
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'LAPS is an acronym, not a plural noun')]
[CmdletBinding(...)]

# Function operates on multiple objects by design
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Intentional plural: creates multiple objects')]
[CmdletBinding(...)]
```

### `PSUseCorrectCasing` — Cannot Be Fixed with `Invoke-Formatter`

`Invoke-Formatter` does **not** apply `PSUseCorrectCasing`. Fix keyword casing (`Function`, `Begin`, `Process`, `End`, `Param`, `Try`, `Catch`, `If`, etc.) with case-sensitive `-creplace`:

```powershell
$content = [System.IO.File]::ReadAllText($file)
$new     = $content -creplace '\bBegin\b', 'begin'
                     # ...repeat for each keyword

# CRITICAL: use -cne (case-sensitive), NOT -ne (case-insensitive)
# 'Begin' -ne 'begin' → $false (they're equal case-insensitively)
# 'Begin' -cne 'begin' → $true
if ($new -cne $content) { [System.IO.File]::WriteAllText($file, $new) }
```

### `PSShouldProcess` vs `PSUseShouldProcessForStateChangingFunctions`

These are two **distinct** rules with opposite fixes:

| Rule | Problem | Fix |
|---|---|---|
| `PSShouldProcess` | Declares `SupportsShouldProcess = $true` but never calls `$PSCmdlet.ShouldProcess()` | Add the call |
| `PSUseShouldProcessForStateChangingFunctions` | State-changing verb (`New-`, `Set-`, `Remove-`) but missing `SupportsShouldProcess = $true` | Add the attribute |
