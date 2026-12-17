# EguibarIT Quick Reference Guide

This consolidated quick reference provides essential information for developing with the EguibarIT Active Directory delegation module.

## 📋 Table of Contents

1. [Module Architecture](#module-architecture)
2. [Identity Validation](#identity-validation)
3. [LDAP Filter Patterns](#ldap-filter-patterns)
4. [Tier Model Delegation](#tier-model-delegation)
5. [Performance Optimization](#performance-optimization)
6. [Common Code Patterns](#common-code-patterns)
7. [Testing Quick Start](#testing-quick-start)
8. [Troubleshooting](#troubleshooting)

## 🏗️ Module Architecture

### Directory Structure
```
EguibarIT.HousekeepingPS/
├── Classes/        # C# classes (Class.Events.cs)
├── Enums/          # Variables, Constants, WellKnownSids
├── Private/        # Helper functions (validation, utilities)
├── Public/         # Exported functions
├── Tests/          # Pester tests
└── Config.xml      # XML configuration
```

### Key Variables
- `$Variables` - Module initialization hashtable
- `$Constants` - Read-only constants
- `$Variables.WellKnownSIDs` - Well-known SID mappings

### Naming Conventions
- **Groups**: `SL_` (Domain Local), `SG_` (Global), `SU_` (Universal)
- **Tiers**: `T0` (Domain Controllers), `T1` (Servers), `T2` (Workstations)

## 🔍 Identity Validation

### Distinguished Name (DN)
```powershell
[ValidateScript({ Test-IsValidDN -ObjectDN $_ })]
[String]$Identity
```

### Security Identifier (SID)
```powershell
[ValidateScript({ Test-IsValidSID -ObjectSid $_ })]
[String]$SID
```

### GUID
```powershell
[ValidateScript({ Test-IsValidGUID -ObjectGUID $_ })]
[String]$ObjectGUID
```

### Complex Validation (Format + Existence)
```powershell
[ValidateScript({
    if (-not (Test-IsValidDN -ObjectDN $_)) {
        throw 'Invalid DN format: {0}' -f $_
    }
    try {
        Get-ADObject -Identity $_ -ErrorAction Stop | Out-Null
        return $true
    } catch {
        throw 'Object not found: {0}' -f $_
    }
})]
```

## 🔎 LDAP Filter Patterns

| Scenario | LDAP Filter | Notes |
|----------|-------------|-------|
| **Users in Group** | `(&(objectCategory=person)(objectClass=user)(memberOf=CN=Group,OU=Groups,DC=domain,DC=com))` | Direct membership |
| **Disabled Users** | `(&(objectCategory=person)(objectClass=user)(userAccountControl:1.2.840.113556.1.4.803:=2))` | Bitwise filter |
| **Computers in OU** | `(&(objectCategory=computer)(objectClass=computer))` | Use with SearchBase |
| **Users by Department** | `(&(objectCategory=person)(objectClass=user)(department=IT))` | Exact match |

## 🏛️ Tier Model Delegation

### Tier Definitions
```powershell
# Tier 0 - Domain Controllers
$Tier0OU = "OU=Domain Controllers,DC=EguibarIT,DC=com"
$Tier0Admins = "SG_Tier0Admins"

# Tier 1 - Server Administrators  
$Tier1OU = "OU=Tier1,OU=Admin,DC=EguibarIT,DC=com"
$Tier1Admins = "SG_Tier1Admins"

# Tier 2 - Workstation Administrators
$Tier2OU = "OU=Tier2,OU=Admin,DC=EguibarIT,DC=com" 
$Tier2Admins = "SG_Tier2Admins"
```

### Delegation Examples
```powershell
# Delegate computer administration by tier
Set-AdAclDelegateComputerAdmin -Group $Tier0Admins -LDAPPath $Tier0OU
Set-AdAclDelegateComputerAdmin -Group $Tier1Admins -LDAPPath $Tier1OU
Set-AdAclDelegateComputerAdmin -Group $Tier2Admins -LDAPPath $Tier2OU
```

## ⚡ Performance Optimization

### Best Practices
```powershell
# ✅ Good - Use indexed attributes
Get-ADUser -Filter {SamAccountName -eq 'jsmith'}

# ✅ Better - LDAP filter with indexed attributes  
Get-ADUser -LDAPFilter "(sAMAccountName=jsmith)"

# ✅ Request only needed properties
Get-ADUser -Identity 'jsmith' -Properties SamAccountName, GivenName

# ❌ Avoid - Non-indexed attributes
Get-ADUser -Filter {Description -like '*contractor*'}

# ❌ Avoid - All properties
Get-ADUser -Identity 'jsmith' -Properties *
```

### Large Dataset Handling
```powershell
# Use ServerTimeLimit and SizeLimit
$Splat = @{
    Filter = $Filter
    ServerTimeLimit = 300
    SizeLimit = 1000
    Properties = @('SamAccountName', 'DistinguishedName')
}
Get-ADUser @Splat
```

## 🧩 Common Code Patterns

### Function Template Structure
```powershell
function Get-Function {
    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [ValidateScript({ Test-IsValidDN -ObjectDN $_ })]
        [String]$Identity
    )
    
    Begin {
        Set-StrictMode -Version Latest
        
        # Module header
        if ($null -ne $Variables -and $null -ne $Variables.Header) {
            $txt = ($Variables.Header -f 
                (Get-Date).ToString('dd/MMM/yyyy'),
                $MyInvocation.Mycommand,
                (Get-FunctionDisplay -Hashtable $PsBoundParameters)
            )
            Write-Verbose -Message $txt
        }
        
        # Variable initialization
        [hashtable]$Splat = @{}
    }
    
    Process {
        # Main logic with ShouldProcess
        if ($PSCmdlet.ShouldProcess($Identity, 'Process object')) {
            # Implementation
        }
    }
    
    End {
        # Module footer  
        if ($null -ne $Variables -and $null -ne $Variables.Footer) {
            $txt = ($Variables.Footer -f $MyInvocation.InvocationName, 'operation description')
            Write-Verbose -Message $txt
        }
    }
}
```

### Error Handling Pattern
```powershell
try {
    $ADObject = Get-ADObject -Identity $Identity -ErrorAction Stop
} catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] {
    Write-Warning -Message ('Identity not found: {0}' -f $Identity)
} catch [System.UnauthorizedAccessException] {
    Write-Error -Message ('Access denied: {0}' -f $Identity)
} catch {
    Write-Error -Message ('Error processing {0}: {1}' -f $Identity, $_.Exception.Message)
}
```

## 🧪 Testing Quick Start

### Basic Test Structure
```powershell
Describe 'FunctionName' {
    BeforeAll {
        # Import module
        $ModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\EguibarIT.HousekeepingPS.psd1'
        Import-Module -Name $ModulePath -Force
        
        # Mock variables
        $Global:Variables = @{}
        
        # Mock AD cmdlets
        Mock -CommandName Get-ADObject -MockWith {
            [PSCustomObject]@{
                DistinguishedName = 'CN=Test,DC=domain,DC=com'
                ObjectClass = 'user'
            }
        }
    }
    
    Context 'Parameter validation' {
        It 'Should have mandatory Identity parameter' {
            (Get-Command FunctionName).Parameters['Identity'].Attributes.Mandatory | Should -BeTrue
        }
    }
    
    Context 'Function behavior' {
        It 'Should return expected object' {
            $result = FunctionName -Identity 'CN=Test,DC=domain,DC=com'
            $result | Should -Not -BeNullOrEmpty
        }
    }
}
```

### Running Tests
```powershell
# Run specific function test
Invoke-Pester -Path ".\Tests\FunctionName.Tests.ps1"

# Run all tests
Invoke-Pester -Path ".\Tests\"

# Run with coverage
Invoke-Pester -Path ".\Tests\" -CodeCoverage ".\Public\*.ps1"
```

## 🔧 Troubleshooting

### Common Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| **Function header missing** | `$Variables` not initialized | Check `Initialize-ModuleVariable` execution |
| **AD cmdlet not found** | ActiveDirectory module not loaded | Add `Import-Module ActiveDirectory` |
| **Permission denied** | Insufficient AD permissions | Verify delegation and user rights |
| **Object not found** | Invalid identity or non-existent object | Validate identity format and existence |

### Debug Commands
```powershell
# Check module variables
$Variables | Format-List

# Enable verbose output
$VerbosePreference = 'Continue'

# Check AD connectivity
Get-ADDomain

# Test identity validation
Test-IsValidDN -ObjectDN 'CN=Test,DC=domain,DC=com'
```

### Validation Helpers
```powershell
# Check object type
Get-AdObjectType -Identity 'CN=Test,DC=domain,DC=com'

# Test well-known SID lookup
$Variables.WellKnownSIDs['S-1-5-11']

# Validate XML configuration
Test-Path -Path '.\Config.xml'
```

## 📚 Additional Resources

- **Main Documentation**: `copilot-instructions.md`
- **Code Style Guide**: `instructions/Code-Style.instructions.md`
- **Function Template**: `templates/function-template.ps1`
- **Test Template**: `templates/function-test-template.ps1`
- **JSON Configurations**: `config/*.json`
