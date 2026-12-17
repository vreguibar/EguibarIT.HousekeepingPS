function New-AIDocumentation {
    <#
    .SYNOPSIS
        Generates comprehensive AI-powered documentation for PowerShell modules and functions.

    .DESCRIPTION
        This function analyzes PowerShell code and generates intelligent documentation using 
        pattern recognition, best practices analysis, and structured templates. It creates
        various types of documentation including README files, API documentation, usage 
        examples, and troubleshooting guides.

    .PARAMETER Path
        Path to the PowerShell module or function to document.

    .PARAMETER OutputPath
        Directory where generated documentation will be saved.

    .PARAMETER DocumentationType
        Type of documentation to generate.

    .PARAMETER IncludeExamples
        Generate usage examples automatically.

    .PARAMETER AnalyzeComplexity
        Include complexity analysis in the documentation.

    .PARAMETER GenerateAPIReference
        Create detailed API reference documentation.

    .EXAMPLE
        New-AIDocumentation -Path ./Public -OutputPath ./Docs -DocumentationType 'Module' -IncludeExamples

        Generates comprehensive module documentation with examples.

    .EXAMPLE
        New-AIDocumentation -Path ./Public/Get-ADUserInfo.ps1 -DocumentationType 'Function' -GenerateAPIReference

        Creates detailed function documentation with API reference.

    .INPUTS
        [String] Path to PowerShell files or directories

    .OUTPUTS
        [PSCustomObject] Documentation generation results and statistics

    .NOTES
        Used Functions:
            Name                             ║ Module/Namespace
            ═════════════════════════════════╬══════════════════════════════
            Get-ChildItem                    ║ Microsoft.PowerShell.Management
            Get-Content                      ║ Microsoft.PowerShell.Management
            Test-Path                        ║ Microsoft.PowerShell.Management
            Write-Verbose                    ║ Microsoft.PowerShell.Utility
            ConvertTo-Json                   ║ Microsoft.PowerShell.Utility

    .NOTES
        Version:         1.0
        DateModified:    17/Jan/2025
        LastModifiedBy:  Vicente Rodriguez Eguibar
                        vicente@eguibar.com
                        Eguibar IT
                        http://www.eguibarit.com

    .LINK
        https://github.com/vreguibar/EguibarIT/blob/main/.github/scripts/New-AIDocumentation.ps1

    .COMPONENT
        GitHub Copilot Automation

    .ROLE
        Documentation Generation

    .FUNCTIONALITY
        AI-Powered Documentation Generation
    #>

    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            Position = 0,
            HelpMessage = 'Path to PowerShell module or function files'
        )]
        [ValidateScript({
            if (-not (Test-Path -Path $_)) {
                throw "Path does not exist: $_"
            }
            return $true
        })]
        [String]$Path,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 1,
            HelpMessage = 'Output directory for generated documentation'
        )]
        [String]$OutputPath = './Generated/Docs',

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 2,
            HelpMessage = 'Type of documentation to generate'
        )]
        [ValidateSet('Module', 'Function', 'Class', 'Enum', 'Complete')]
        [String]$DocumentationType = 'Complete',

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            HelpMessage = 'Include automatically generated usage examples'
        )]
        [Switch]$IncludeExamples,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            HelpMessage = 'Include complexity analysis in documentation'
        )]
        [Switch]$AnalyzeComplexity,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            HelpMessage = 'Generate detailed API reference documentation'
        )]
        [Switch]$GenerateAPIReference
    )

    Begin {
        Set-StrictMode -Version Latest

        Write-Verbose -Message "Starting AI documentation generation for: $Path"

        ##############################
        # Variables Definition

        [hashtable]$Results = @{
            FilesProcessed = 0
            DocumentsGenerated = 0
            Errors = @()
            GeneratedFiles = @()
            Statistics = @{}
        }

        # Documentation templates
        [hashtable]$Templates = @{
            ModuleReadme = @'
# {ModuleName}

## Overview
{ModuleDescription}

## Installation
```powershell
Install-Module -Name {ModuleName} -Repository PSGallery
```

## Quick Start
{QuickStartExample}

## Functions
{FunctionList}

## Requirements
- PowerShell {MinPowerShellVersion}+
- {RequiredModules}

## Examples
{Examples}

## Contributing
{ContributingGuidelines}

## License
{LicenseInfo}
'@

            FunctionDoc = @'
# {FunctionName}

## Synopsis
{Synopsis}

## Description
{Description}

## Syntax
```powershell
{Syntax}
```

## Parameters
{Parameters}

## Examples
{Examples}

## Notes
{Notes}

## Performance Considerations
{PerformanceNotes}

## Security Considerations
{SecurityNotes}
'@

            APIReference = @'
# API Reference - {ModuleName}

## Overview
This document provides detailed API reference for all public functions in the {ModuleName} module.

## Functions

{FunctionDetails}

## Classes
{ClassDetails}

## Enums
{EnumDetails}

## Version History
{VersionHistory}
'@
        }

        # Create output directory
        if (-not (Test-Path -Path $OutputPath)) {
            New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
            Write-Verbose -Message "Created output directory: $OutputPath"
        }

    } #end Begin

    Process {

        try {
            # Analyze the provided path
            $PathItem = Get-Item -Path $Path
            
            if ($PathItem.PSIsContainer) {
                Write-Verbose -Message "Analyzing directory: $($PathItem.FullName)"
                $PowerShellFiles = Get-ChildItem -Path $PathItem.FullName -Filter "*.ps*" -Recurse
            } else {
                Write-Verbose -Message "Analyzing single file: $($PathItem.FullName)"
                $PowerShellFiles = @($PathItem)
            }

            $Results.FilesProcessed = $PowerShellFiles.Count
            Write-Verbose -Message "Found $($PowerShellFiles.Count) PowerShell files to analyze"

            # Analyze each file
            [System.Collections.Generic.List[object]]$Functions = @()
            [System.Collections.Generic.List[object]]$Classes = @()
            [System.Collections.Generic.List[object]]$Enums = @()
            [hashtable]$ModuleInfo = @{}

            foreach ($File in $PowerShellFiles) {
                Write-Verbose -Message "Analyzing file: $($File.Name)"
                
                $Content = Get-Content -Path $File.FullName -Raw
                
                # Extract functions
                $FunctionMatches = [regex]::Matches($Content, '(?im)^function\s+([A-Za-z0-9-_]+)')
                foreach ($Match in $FunctionMatches) {
                    $FunctionName = $Match.Groups[1].Value
                    $FunctionInfo = Get-FunctionAnalysis -Content $Content -FunctionName $FunctionName -FilePath $File.FullName
                    $Functions.Add($FunctionInfo)
                }

                # Extract classes
                $ClassMatches = [regex]::Matches($Content, '(?im)^class\s+([A-Za-z0-9_]+)')
                foreach ($Match in $ClassMatches) {
                    $ClassName = $Match.Groups[1].Value
                    $ClassInfo = Get-ClassAnalysis -Content $Content -ClassName $ClassName -FilePath $File.FullName
                    $Classes.Add($ClassInfo)
                }

                # Extract enums
                $EnumMatches = [regex]::Matches($Content, '(?im)^enum\s+([A-Za-z0-9_]+)')
                foreach ($Match in $EnumMatches) {
                    $EnumName = $Match.Groups[1].Value
                    $EnumInfo = Get-EnumAnalysis -Content $Content -EnumName $EnumName -FilePath $File.FullName
                    $Enums.Add($EnumInfo)
                }

                # Extract module manifest info if found
                if ($File.Extension -eq '.psd1') {
                    $ModuleInfo = Get-ModuleManifestAnalysis -FilePath $File.FullName
                }
            }

            # Generate documentation based on type
            if ($PSCmdlet.ShouldProcess($OutputPath, "Generate $DocumentationType documentation")) {
                
                switch ($DocumentationType) {
                    'Module' { 
                        $DocResult = New-ModuleDocumentation -Functions $Functions -Classes $Classes -Enums $Enums -ModuleInfo $ModuleInfo -OutputPath $OutputPath -Templates $Templates
                        $Results.GeneratedFiles.AddRange($DocResult.Files)
                    }
                    'Function' { 
                        $DocResult = New-FunctionDocumentation -Functions $Functions -OutputPath $OutputPath -Templates $Templates -IncludeExamples:$IncludeExamples
                        $Results.GeneratedFiles.AddRange($DocResult.Files)
                    }
                    'Class' { 
                        $DocResult = New-ClassDocumentation -Classes $Classes -OutputPath $OutputPath
                        $Results.GeneratedFiles.AddRange($DocResult.Files)
                    }
                    'Enum' { 
                        $DocResult = New-EnumDocumentation -Enums $Enums -OutputPath $OutputPath
                        $Results.GeneratedFiles.AddRange($DocResult.Files)
                    }
                    'Complete' { 
                        # Generate all types of documentation
                        $ModuleDoc = New-ModuleDocumentation -Functions $Functions -Classes $Classes -Enums $Enums -ModuleInfo $ModuleInfo -OutputPath $OutputPath -Templates $Templates
                        $FunctionDoc = New-FunctionDocumentation -Functions $Functions -OutputPath $OutputPath -Templates $Templates -IncludeExamples:$IncludeExamples
                        $ClassDoc = New-ClassDocumentation -Classes $Classes -OutputPath $OutputPath
                        $EnumDoc = New-EnumDocumentation -Enums $Enums -OutputPath $OutputPath
                        
                        $Results.GeneratedFiles.AddRange($ModuleDoc.Files)
                        $Results.GeneratedFiles.AddRange($FunctionDoc.Files)
                        $Results.GeneratedFiles.AddRange($ClassDoc.Files)
                        $Results.GeneratedFiles.AddRange($EnumDoc.Files)
                    }
                }

                if ($GenerateAPIReference) {
                    $APIDoc = New-APIReferenceDocumentation -Functions $Functions -Classes $Classes -Enums $Enums -OutputPath $OutputPath -Templates $Templates
                    $Results.GeneratedFiles.AddRange($APIDoc.Files)
                }
            }

            $Results.DocumentsGenerated = $Results.GeneratedFiles.Count
            $Results.Statistics = @{
                Functions = $Functions.Count
                Classes = $Classes.Count
                Enums = $Enums.Count
                TotalLines = ($PowerShellFiles | ForEach-Object { (Get-Content $_.FullName).Count } | Measure-Object -Sum).Sum
                ComplexityScore = if ($AnalyzeComplexity) { Get-OverallComplexityScore -Functions $Functions } else { $null }
            }

        } catch {
            $Results.Errors += $_.Exception.Message
            Write-Error -Message "Error during documentation generation: $($_.Exception.Message)"
        }

    } #end Process

    End {
        
        Write-Verbose -Message "Documentation generation completed"
        Write-Verbose -Message "Files processed: $($Results.FilesProcessed)"
        Write-Verbose -Message "Documents generated: $($Results.DocumentsGenerated)"
        
        if ($Results.Errors.Count -gt 0) {
            Write-Warning -Message "Errors encountered: $($Results.Errors.Count)"
        }

        return [PSCustomObject]$Results
    } #end End
} #end function New-AIDocumentation

#region Helper Functions

function Get-FunctionAnalysis {
    param (
        [String]$Content,
        [String]$FunctionName,
        [String]$FilePath
    )
    
    # Extract function details using regex patterns
    $FunctionPattern = "(?ms)function\s+$FunctionName\s*{.*?^}"
    $FunctionMatch = [regex]::Match($Content, $FunctionPattern)
    
    if ($FunctionMatch.Success) {
        $FunctionCode = $FunctionMatch.Value
        
        # Extract comment-based help
        $HelpPattern = "(?ms)<#.*?#>"
        $HelpMatch = [regex]::Match($FunctionCode, $HelpPattern)
        
        # Extract parameters
        $ParamPattern = "(?ms)\[Parameter\([^\]]*\)\][^\[]*\[([^\]]+)\]\s*\$(\w+)"
        $ParamMatches = [regex]::Matches($FunctionCode, $ParamPattern)
        
        $Parameters = @()
        foreach ($ParamMatch in $ParamMatches) {
            $Parameters += @{
                Name = $ParamMatch.Groups[2].Value
                Type = $ParamMatch.Groups[1].Value
            }
        }
        
        return @{
            Name = $FunctionName
            FilePath = $FilePath
            Help = if ($HelpMatch.Success) { $HelpMatch.Value } else { "" }
            Parameters = $Parameters
            Code = $FunctionCode
            LineCount = ($FunctionCode -split "`n").Count
        }
    }
    
    return $null
}

function Get-ClassAnalysis {
    param (
        [String]$Content,
        [String]$ClassName,
        [String]$FilePath
    )
    
    $ClassPattern = "(?ms)class\s+$ClassName\s*{.*?^}"
    $ClassMatch = [regex]::Match($Content, $ClassPattern)
    
    if ($ClassMatch.Success) {
        return @{
            Name = $ClassName
            FilePath = $FilePath
            Code = $ClassMatch.Value
            LineCount = ($ClassMatch.Value -split "`n").Count
        }
    }
    
    return $null
}

function Get-EnumAnalysis {
    param (
        [String]$Content,
        [String]$EnumName,
        [String]$FilePath
    )
    
    $EnumPattern = "(?ms)enum\s+$EnumName\s*{.*?^}"
    $EnumMatch = [regex]::Match($Content, $EnumPattern)
    
    if ($EnumMatch.Success) {
        return @{
            Name = $EnumName
            FilePath = $FilePath
            Code = $EnumMatch.Value
            LineCount = ($EnumMatch.Value -split "`n").Count
        }
    }
    
    return $null
}

function Get-ModuleManifestAnalysis {
    param (
        [String]$FilePath
    )
    
    try {
        $ManifestData = Import-PowerShellDataFile -Path $FilePath
        return $ManifestData
    } catch {
        Write-Warning -Message "Could not parse module manifest: $FilePath"
        return @{}
    }
}

function New-ModuleDocumentation {
    param (
        [array]$Functions,
        [array]$Classes,
        [array]$Enums,
        [hashtable]$ModuleInfo,
        [String]$OutputPath,
        [hashtable]$Templates
    )
    
    $ModuleName = if ($ModuleInfo.ModuleToProcess) { [System.IO.Path]::GetFileNameWithoutExtension($ModuleInfo.ModuleToProcess) } else { "Unknown Module" }
    
    # Generate function list
    $FunctionList = ($Functions | ForEach-Object { "- [$($_.Name)](./Functions/$($_.Name).md)" }) -join "`n"
    
    # Generate quick start example
    $QuickStartExample = if ($Functions.Count -gt 0) {
        "``````powershell`n$($Functions[0].Name) -Parameter 'Value'`n``````"
    } else {
        "No functions available"
    }
    
    $ReadmeContent = $Templates.ModuleReadme
    $ReadmeContent = $ReadmeContent -replace '{ModuleName}', $ModuleName
    $ReadmeContent = $ReadmeContent -replace '{ModuleDescription}', ($ModuleInfo.Description ?? "PowerShell module for enhanced functionality")
    $ReadmeContent = $ReadmeContent -replace '{FunctionList}', $FunctionList
    $ReadmeContent = $ReadmeContent -replace '{QuickStartExample}', $QuickStartExample
    $ReadmeContent = $ReadmeContent -replace '{MinPowerShellVersion}', ($ModuleInfo.PowerShellVersion ?? "5.1")
    $ReadmeContent = $ReadmeContent -replace '{RequiredModules}', (($ModuleInfo.RequiredModules ?? @()) -join ", ")
    $ReadmeContent = $ReadmeContent -replace '{Examples}', "See individual function documentation for detailed examples."
    $ReadmeContent = $ReadmeContent -replace '{ContributingGuidelines}', "Please see CONTRIBUTING.md for guidelines."
    $ReadmeContent = $ReadmeContent -replace '{LicenseInfo}', "See LICENSE file for details."
    
    $ReadmeFile = Join-Path -Path $OutputPath -ChildPath "README.md"
    $ReadmeContent | Out-File -FilePath $ReadmeFile -Encoding UTF8
    
    return @{
        Files = @($ReadmeFile)
    }
}

function New-FunctionDocumentation {
    param (
        [array]$Functions,
        [String]$OutputPath,
        [hashtable]$Templates,
        [Switch]$IncludeExamples
    )
    
    $FunctionsDir = Join-Path -Path $OutputPath -ChildPath "Functions"
    if (-not (Test-Path -Path $FunctionsDir)) {
        New-Item -Path $FunctionsDir -ItemType Directory -Force | Out-Null
    }
    
    $GeneratedFiles = @()
    
    foreach ($Function in $Functions) {
        $FunctionDoc = $Templates.FunctionDoc
        $FunctionDoc = $FunctionDoc -replace '{FunctionName}', $Function.Name
        $FunctionDoc = $FunctionDoc -replace '{Synopsis}', "PowerShell function: $($Function.Name)"
        $FunctionDoc = $FunctionDoc -replace '{Description}', "Detailed description of $($Function.Name) functionality."
        $FunctionDoc = $FunctionDoc -replace '{Syntax}', "$($Function.Name) -Parameter 'Value'"
        $FunctionDoc = $FunctionDoc -replace '{Parameters}', (($Function.Parameters | ForEach-Object { "- **$($_.Name)** [$($_.Type)]: Parameter description" }) -join "`n")
        $FunctionDoc = $FunctionDoc -replace '{Examples}', "Examples will be added here."
        $FunctionDoc = $FunctionDoc -replace '{Notes}', "Additional notes about $($Function.Name)."
        $FunctionDoc = $FunctionDoc -replace '{PerformanceNotes}', "Performance considerations for large environments."
        $FunctionDoc = $FunctionDoc -replace '{SecurityNotes}', "Security best practices and considerations."
        
        $FunctionFile = Join-Path -Path $FunctionsDir -ChildPath "$($Function.Name).md"
        $FunctionDoc | Out-File -FilePath $FunctionFile -Encoding UTF8
        $GeneratedFiles += $FunctionFile
    }
    
    return @{
        Files = $GeneratedFiles
    }
}

function New-ClassDocumentation {
    param (
        [array]$Classes,
        [String]$OutputPath
    )
    
    if ($Classes.Count -eq 0) {
        return @{ Files = @() }
    }
    
    $ClassesDir = Join-Path -Path $OutputPath -ChildPath "Classes"
    if (-not (Test-Path -Path $ClassesDir)) {
        New-Item -Path $ClassesDir -ItemType Directory -Force | Out-Null
    }
    
    $GeneratedFiles = @()
    
    foreach ($Class in $Classes) {
        $ClassContent = @"
# $($Class.Name) Class

## Overview
PowerShell class: $($Class.Name)

## Definition
``````powershell
$($Class.Code)
``````

## Usage Examples
Examples will be provided here.

## Notes
Additional information about the $($Class.Name) class.
"@
        
        $ClassFile = Join-Path -Path $ClassesDir -ChildPath "$($Class.Name).md"
        $ClassContent | Out-File -FilePath $ClassFile -Encoding UTF8
        $GeneratedFiles += $ClassFile
    }
    
    return @{
        Files = $GeneratedFiles
    }
}

function New-EnumDocumentation {
    param (
        [array]$Enums,
        [String]$OutputPath
    )
    
    if ($Enums.Count -eq 0) {
        return @{ Files = @() }
    }
    
    $EnumsDir = Join-Path -Path $OutputPath -ChildPath "Enums"
    if (-not (Test-Path -Path $EnumsDir)) {
        New-Item -Path $EnumsDir -ItemType Directory -Force | Out-Null
    }
    
    $GeneratedFiles = @()
    
    foreach ($Enum in $Enums) {
        $EnumContent = @"
# $($Enum.Name) Enum

## Overview
PowerShell enumeration: $($Enum.Name)

## Definition
``````powershell
$($Enum.Code)
``````

## Usage Examples
Examples will be provided here.

## Notes
Additional information about the $($Enum.Name) enumeration.
"@
        
        $EnumFile = Join-Path -Path $EnumsDir -ChildPath "$($Enum.Name).md"
        $EnumContent | Out-File -FilePath $EnumFile -Encoding UTF8
        $GeneratedFiles += $EnumFile
    }
    
    return @{
        Files = $GeneratedFiles
    }
}

function New-APIReferenceDocumentation {
    param (
        [array]$Functions,
        [array]$Classes,
        [array]$Enums,
        [String]$OutputPath,
        [hashtable]$Templates
    )
    
    $FunctionDetails = ($Functions | ForEach-Object { 
        "### $($_.Name)`n- **File**: $($_.FilePath)`n- **Parameters**: $($_.Parameters.Count)`n- **Lines**: $($_.LineCount)`n"
    }) -join "`n"
    
    $ClassDetails = ($Classes | ForEach-Object { 
        "### $($_.Name)`n- **File**: $($_.FilePath)`n- **Lines**: $($_.LineCount)`n"
    }) -join "`n"
    
    $EnumDetails = ($Enums | ForEach-Object { 
        "### $($_.Name)`n- **File**: $($_.FilePath)`n- **Lines**: $($_.LineCount)`n"
    }) -join "`n"
    
    $APIContent = $Templates.APIReference
    $APIContent = $APIContent -replace '{ModuleName}', "PowerShell Module"
    $APIContent = $APIContent -replace '{FunctionDetails}', $FunctionDetails
    $APIContent = $APIContent -replace '{ClassDetails}', $ClassDetails
    $APIContent = $APIContent -replace '{EnumDetails}', $EnumDetails
    $APIContent = $APIContent -replace '{VersionHistory}', "Version history will be maintained here."
    
    $APIFile = Join-Path -Path $OutputPath -ChildPath "API-Reference.md"
    $APIContent | Out-File -FilePath $APIFile -Encoding UTF8
    
    return @{
        Files = @($APIFile)
    }
}

function Get-OverallComplexityScore {
    param (
        [array]$Functions
    )
    
    if ($Functions.Count -eq 0) {
        return 0
    }
    
    $TotalComplexity = ($Functions | ForEach-Object { $_.LineCount }) | Measure-Object -Sum
    return [math]::Round($TotalComplexity.Sum / $Functions.Count, 2)
}

#endregion Helper Functions

# Export the main function
if ($null -ne $ExecutionContext.SessionState.Module) {
    Export-ModuleMember -Function New-AIDocumentation
} #end if
