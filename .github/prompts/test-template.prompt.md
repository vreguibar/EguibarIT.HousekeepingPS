---
mode: "agent"
tools: ["githubRepo", "codebase", "PSScriptAnalyzer", "Pester", "PlatyPS"]
description: "PowerShell Pester Test Template"
---

# PowerShell Pester Test Template Prompt

Generate a Pester test file for a PowerShell function that follows our testing standards for the `EguibarIT.HousekeepingPS` module.

## Table of Contents

1. Requirements
2. Test Structure
3. Example Test Cases
4. Related Documentation

## 1. Requirements

- **Function to Test:** `{{functionName}}`
- **Test File Name:** `{{functionName}}.Tests.ps1`
- Test files should reside in `.\Tests\` folder.
- When SID logic is involved, mock module helpers (`Test-IsValidSID`, `Get-AdWellKnownSID`, `Get-AdObjectType`) and avoid hardcoded SID literals.

## 2. Test Structure

Include the following test categories:

1. Parameter validation tests.
2. Functionality tests with various input combinations.
3. Error handling tests.
4. Edge case tests.
5. Pipeline input tests.
6. ShouldProcess tests (if applicable).
7. Performance tests.
8. AD Tiering Model compliance tests (if applicable).

### Basic Pester Test Function Structure (from pester-testing.json)

```powershell
Describe '{{functionName}}' {
    BeforeAll {
        # Import module
        $ModuleName = 'EguibarIT.HousekeepingPS'
        $PathToManifest = [System.IO.Path]::Combine('..', '..', $ModuleName, "$ModuleName.psd1")
        Import-Module -Name $PathToManifest -Force

        # Mock dependencies (Example: Mocking Get-ADObject for AD interactions)
        Mock -CommandName Get-ADObject -MockWith {
            [PSCustomObject]@{
                DistinguishedName = 'CN=Test,DC=EguibarIT,DC=com'
                ObjectClass = 'user'
            }
        }
    }

    Context 'Parameter validation' {
        # Test implementation for parameter validation
    }

    Context 'Function behavior' {
        # Test implementation for core functionality
    }

    Context 'Error handling' {
        # Test implementation for error handling
    }

    AfterAll {
        Remove-Module -Name $ModuleName -Force
    }
}
```

### Pester Mock Example (from pester-testing.json)

```powershell
Mock -CommandName '{{commandName}}' -MockWith {
    [PSCustomObject]@{
        Property1 = 'Value1'
        Property2 = 'Value2'
    }
}
```

### Pester Parameter Tests Example (from pester-testing.json)

```powershell
Context 'Parameter validation' {
    BeforeAll {
        $Command = Get-Command -Name $FunctionName
    }

    It 'Should have the correct parameter attributes' {
        $Command | Should -HaveParameter -ParameterName '{{parameterName}}' -Mandatory $true
    }
}
```

## 3. Example Test Cases

### Functionality Tests

```powershell
Context "Functionality" {
    It "Should return expected object" {
        $result = {{functionName}} -Identity 'CN=Test,DC=EguibarIT,DC=com'
        $result | Should -Not -BeNull
        # Add specific property checks based on function output
    }

    It "Should use ShouldProcess when required" {
        {{functionName}} -Identity 'CN=Test,DC=EguibarIT,DC=com' -WhatIf
        Should -Invoke -CommandName Get-ADObject -Times 0
    }
}
```

### Error Handling Tests

```powershell
Context "Error Handling" {
    It "Should handle AD object not found" {
        Mock -CommandName Get-ADObject -MockWith {
            throw [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException]::new()
        }

        {{functionName}} -Identity 'CN=NonExistent,DC=EguibarIT,DC=com' -ErrorAction SilentlyContinue
        Should -Invoke -CommandName Write-Warning
    }

    It "Should handle general errors appropriately" {
        Mock -CommandName Get-ADObject -MockWith {
            throw "General error"
        }

        { {{functionName}} -Identity 'CN=Test,DC=EguibarIT,DC=com' } |
            Should -Throw
    }
}
```

### Performance Tests

```powershell
Context "Performance" {
    It "Should complete within acceptable time" {
        $Threshold = 2
        $Measure = Measure-Command {
            {{functionName}} -Identity 'CN=Test,DC=EguibarIT,DC=com'
        }

        $Measure.TotalSeconds | Should -BeLessThan $Threshold
    }
}
```

## 4. Related Documentation

- [Pester Documentation](https://pester.dev/docs/)
