---
applyTo: "**"
---

# Active Directory Operations Quick Reference

This quick reference provides commonly used patterns and examples for Active Directory operations in the `EguibarIT.HousekeepingPS` module.

## Table of Contents

1. [Identity Validation](#1-identity-validation)
2. [LDAP Filter Patterns](#2-ldap-filter-patterns)
3. [AD Tiering Model Delegation Examples](#3-ad-tiering-model-delegation-examples)
4. [Performance Optimization Techniques](#4-performance-optimization-techniques)
5. [Private Helper Functions](#5-private-helper-functions)
6. [Module Variables and Constants](#6-module-variables-and-constants)
7. [Module Classes](#7-module-classes)

## 1. Identity Validation

### Validate Distinguished Name (DN)

```powershell
# Using Test-IsValidDN Function (from Security-Principal-Validation.md)
function Get-AdObjectDetails {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript(
            { Test-IsValidDN -ObjectDN $_ },
            ErrorMessage = 'Distinguished Name provided is not valid! Please check format.'
        )]
        [String]$Identity
    )
    # Function implementation
}

# Complex DN Validation (from Security-Principal-Validation.md)
function Set-AdPermissions {

    param(

        [Parameter(Mandatory = $true)]
        [ValidateScript({
            if (-not (Test-IsValidDN -ObjectDN $_)) {
                throw ('Invalid distinguished name format: {0}' -f $_)
            } #end if
            # Additional validation - check if DN exists in AD
            try {
                Get-ADObjectType -Identity $_ -ErrorAction Stop | Out-Null
                return $true
            } catch {
                throw ('Object not found in AD: {0}' -f $_)
            } #end try-catch
        })]
        [String]$TargetDN
    )
    # Function implementation
}
```

### Validate Security Identifier (SID)

```PowerShell
# Using Test-IsValidSID Function (from Security-Principal-Validation.md)
function Get-SecurityPrincipal {

    param(

        [Parameter(Mandatory = $false)]
        [ValidateScript(
            { Test-IsValidSID -ObjectSid $_ },
            ErrorMessage = 'Security Identifier (SID) provided is not valid! Please check format.'
        )]
        [String]
        $SID
    )
    # Function implementation
}
```

## 2. LDAP Filter Patterns

| Scenario                           | LDAP Filter                                                                                           | Notes                                          |
| ---------------------------------- | ----------------------------------------------------------------------------------------------------- | ---------------------------------------------- |
| Users in Group                     | (&(objectCategory=person)(objectClass=user)(memberOf=CN=GroupName,OU=Groups,DC=EguibarIT,DC=com))       | Direct membership only                         |
| Computers in OU                    | (&(objectCategory=computer)(objectClass=computer))                                                    | Use with SearchBase parameter                  |
| Disabled Users                     | (&(objectCategory=person)(objectClass=user)(userAccountControl:1.2.840.113556.1.4.803:=2))            | Uses bitwise filter                            |
| Expired Accounts                   | (&(objectCategory=person)(objectClass=user)(accountExpires<=129473172000000000))                      | Replace with current time in FILETIME format   |
| Users by Department                | (&(objectCategory=person)(objectClass=user)(department=IT))                                           | Exact match on department                      |
| Users with specific Manager        | (&(objectCategory=person)(objectClass=user)(manager=CN=ManagerName,OU=Users,DC=EguibarIT,DC=com))       |                                                |
| Users with specific Title          | (&(objectCategory=person)(objectClass=user)(title=Manager))                                           | Exact match on title                           |
| Unconstrained Delegation Computers | (&(objectCategory=computer)(objectClass=computer)(userAccountControl:1.2.840.113556.1.4.803:=524288)) | TRUSTED_FOR_DELEGATION flag (0x80000)          |
| Unconstrained Delegation Users     | (&(objectCategory=person)(objectClass=user)(userAccountControl:1.2.840.113556.1.4.803:=524288))       | Service accounts with delegation               |
| Domain Controllers                 | (&(objectCategory=computer)(objectClass=computer)(primaryGroupID=516))                                | Uses primaryGroupID (Domain Controllers group) |
| Protected Users Group Members      | (memberOf=CN=Protected Users,CN=Users,DC=EguibarIT,DC=com)                                              | Delegation protection                          |
| Accounts Not Delegated             | (&(objectCategory=person)(objectClass=user)(userAccountControl:1.2.840.113556.1.4.803:=1048576))      | NOT_DELEGATED flag (0x100000)                  |

## 3. AD Tiering Model Delegation Examples

```powershell
    # Tiering Model Definitions
    $Tier0OU = "OU=Domain Controllers,DC=EguibarIT,DC=com"
    $Tier0Admins = "SG_Tier0Admins"

    # Tier 1 - Server Administrators
    $Tier1OU = "OU=Tier1,OU=Admin,DC=EguibarIT,DC=com"
    $Tier1Admins = "SG_Tier1Admins"

    # Tier 2 - Workstation Administrators
    $Tier2OU = "OU=Tier2,OU=Admin,DC=EguibarIT,DC=com"
    $Tier2Admins = "SG_Tier2Admins"

    # Delegate permissions following tiering model
    Set-AdAclDelegateComputerAdmin -Group $Tier0Admins -LDAPPath "OU=Domain Controllers,DC=EguibarIT,DC=com"
    Set-AdAclDelegateComputerAdmin -Group $Tier1Admins -LDAPPath "OU=Servers,DC=EguibarIT,DC=com"
    Set-AdAclDelegateComputerAdmin -Group $Tier2Admins -LDAPPath "OU=Workstations,DC=EguibarIT,DC=com"
```

## 4. Performance Optimization Techniques

### Use Indexed Attributes

```powershell
# Good - uses indexed attributes
Get-ADUser -Filter {SamAccountName -eq 'jsmith'}

# Better - uses LDAP filter with indexed attributes
Get-ADUser -LDAPFilter "(sAMAccountName=jsmith)"

# Avoid - non-indexed attributes
Get-ADUser -Filter {Description -like '*contractor*'}
```

### Request Only Needed Properties

```powershell
# Good - only retrieves needed properties
Get-ADUser -Identity 'jsmith' -Properties SamAccountName, GivenName, Surname
```

### Bind to LDAP RootDSE Once

Every `[ADSI]'LDAP://RootDSE'` expression opens a new LDAP connection. When a function or initialisation block needs more than one naming context, bind **once** and read all properties from the same object:

```powershell
# WRONG — five separate LDAP connections for data available in a single round-trip
$Variables.AdDN                    = ([ADSI]'LDAP://RootDSE').DefaultNamingContext.ToString()
$Variables.configurationNaming     = ([ADSI]'LDAP://RootDSE').configurationNamingContext.ToString()
$Variables.namingContexts          = ([ADSI]'LDAP://RootDSE').namingContexts
$Variables.rootDomainNamingContext = ([ADSI]'LDAP://RootDSE').rootDomainNamingContext.ToString()
$Variables.SchemaNamingContext     = ([ADSI]'LDAP://RootDSE').SchemaNamingContext.ToString()

# CORRECT — one connection, all properties
[ADSI]$RootDSE = [ADSI]'LDAP://RootDSE'
$Variables.AdDN                    = $RootDSE.DefaultNamingContext.ToString()
$Variables.configurationNaming     = $RootDSE.configurationNamingContext.ToString()
$Variables.namingContexts          = $RootDSE.namingContexts
$Variables.rootDomainNamingContext = $RootDSE.rootDomainNamingContext.ToString()
$Variables.SchemaNamingContext     = $RootDSE.SchemaNamingContext.ToString()
```

## 5. Private Helper Functions

This module implements several private helper functions to streamline common tasks. Consider using these first before implementing new functions:

- `Get-ADCSTemplate`: Returns properties of Active Directory Certificate Template.
- `Get-AdObjectType`: Returns the type of an AD object based on its identity. Key element for identity validation; a variable representing an identity can be parsed to this function to determine its type, avoiding additional queries to AD.
- `Get-FunctionDisplay`: Returns a formatted display string for a function. Most of the functions use it for Header display.
- `Get-IniContent`: Reads and parses an INI file content.
- `Get-RandomHex`: Generates a random hexadecimal string.
- `Get-SafeVariable`: Retrieves a variable value safely, handling null or empty cases.
- `Initialize-EventLogging`: Initializes event logging for the module.
- `Initialize-ModuleVariables`: Initializes module-level variables.
- `New-Template`: Creates a new template object for AD operations.
- `New-TemplateOID`: Creates a new template OID object for AD operations.
- `Out-IniFile`: Outputs data to an INI file format.
- `Publish-CertificateTemplate`: Publishes a certificate template to Active Directory.
- `Test-IsUniqueOID`: Validates if an OID is unique within the AD environment.
- `Test-IsValidDN`: Validates Distinguished Names.
- `Test-IsValidGUID`: Validates GUIDs.
- `Test-IsValidSID`: Validates Security Identifiers.

## 6. Module Variables and Constants

This module has defined several variables and constants that are used throughout the module for various operations.
Those files are being loaded (dot-sourced) from module PSM1 file, starting by `./Enums/` folder and followed by `./Classes/` folder.

Defined `$Variable` initializates several inner variables.
Those definitions are within the `./Enums/` folder, having `Enum.Constants.ps1`, `Enum.Variables.ps1` and `Enum.WellKnownSids.ps1`.
The following table shows empty variables, which are initialized to ensure consistency across the module.
In a latter step, these variables are populated by the `Initialize-ModuleVariable` function.

| Variable Name                           | Content                                                                         |
| --------------------------------------- | ------------------------------------------------------------------------------- |
| `$Variables.AdDN`                       | Active Directory DistinguishedName                                              |
| `$Variables.configurationNamingContext` | Configuration Naming Context                                                    |
| `$Variables.defaultNamingContext`       | Default Naming Context                                                          |
| `$Variables.DnsFqdn`                    | current DNS domain name                                                         |
| `$Variables.ExtendedRightsMap`          | Hashtable containing the mappings between SchemaExtendedRights and GUIDs        |
| `$Variables.GuidMap`                    | Hashtable containing the mappings between ClassSchema/AttributeSchema and GUIDs |
| `$Variables.namingContexts`             | Naming Contexts                                                                 |
| `$Variables.PartitionsContainer`        | Partitions Container                                                            |
| `$Variables.rootDomainNamingContext`    | Root Domain Naming Context                                                      |
| `$Variables.SchemaNamingContext`        | Schema Naming Context                                                           |
| `$Variables.WellKnownSIDs`              | Ordered hashtable containing Well-Known Sids mappings                           |

The other variables (static variables) that are defined and loaded at this point.

Defined `$Constants` initialized and loaded with values in READ-ONLY mode.
This is defined within the `./Enums/` folder, having `Enum.Constants.ps1` file.

### Working with Well-Known SIDs

Always use `$Variables.WellKnownSIDs` for SID lookups instead of hardcoding SID strings. This ensures consistent behavior across localized AD environments and provides a single source of truth.

```powershell
# Good - Use $Variables.WellKnownSIDs for lookup
$DomainAdminsSID = ($Variables.WellKnownSIDs.Keys.Where({ $Variables.WellKnownSIDs[$_] -eq 'Domain Admins' }))[0]
$SchemaAdminsSID = ($Variables.WellKnownSIDs.Keys.Where({ $Variables.WellKnownSIDs[$_] -eq 'Schema Admins' }))[0]
$EnterpriseAdminsSID = ($Variables.WellKnownSIDs.Keys.Where({ $Variables.WellKnownSIDs[$_] -eq 'Enterprise Admins' }))[0]
$AdministratorSID = ($Variables.WellKnownSIDs.Keys.Where({ $Variables.WellKnownSIDs[$_] -eq 'Administrator' }))[0]

# Build dynamic SID array for privilege detection
$PrivilegedGroupSIDs = @(
    $DomainAdminsSID,
    $SchemaAdminsSID,
    $EnterpriseAdminsSID,
    $AdministratorSID
)

# Avoid - Never hardcode Well-Known SIDs
# $PrivilegedGroupSIDs = @(
#     'S-1-5-21-512',   # Domain Admins (DO NOT USE)
#     'S-1-5-21-518',   # Schema Admins (DO NOT USE)
#     'S-1-5-21-519'    # Enterprise Admins (DO NOT USE)
# )
```

### Privilege Detection Pattern

When implementing privilege detection logic, combine multiple checks:

```powershell
# Get user SID
$UserSID = (Get-ADUser -Identity $UserIdentity -Properties ObjectSid).ObjectSid.Value

# Check 1: RID 500 (built-in Administrator)
if ($UserSID -match '-500$') {
    Write-Verbose 'User is the built-in Administrator (RID 500)'
    return $true
}

# Check 2: Well-known privileged SIDs
if (Get-AdWellKnownSID -SID $UserSID -Detailed) {
    Write-Verbose 'User has a well-known privileged SID'
    return $true
}

# Check 3: Group membership
foreach ($GroupDN in $UserGroups) {
    $GroupSID = (Get-AdObjectType -Identity $GroupDN).ObjectSid.Value
    if ($GroupSID -in $PrivilegedGroupSIDs) {
        Write-Verbose ('User is member of privileged group: {0}' -f $GroupDN)
        return $true
    }
}

# Check 4: Custom privileged user list
if ($UserSID -in $AdditionalPrivilegedUserSIDs) {
    Write-Verbose 'User matches custom privileged user list'
    return $true
}

return $false
```

## 7. Module Classes

This module implements only 1 class: `EguibarIT.Delegation.Class.Events`.
This class is used to handle event logging and management within the module.
The `./Classes/Class.Events.cs` file contains the requiered event classes, which is used for event logging and management within the module.
All C# files are loaded by the `./Classes/Class.LoadCSharpFiles.ps1` file.
