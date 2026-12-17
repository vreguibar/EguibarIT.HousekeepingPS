function Invoke-CopilotWorkflow {
    <#
    .SYNOPSIS
        Automates common development workflows using GitHub Copilot configuration

    .DESCRIPTION
        This function provides automation for common PowerShell module development 
        tasks that work together with the enhanced GitHub Copilot configuration.

    .PARAMETER WorkflowType
        The type of workflow to execute

    .PARAMETER Path
        Path to the file or directory to process

    .PARAMETER OutputPath
        Output path for generated files

    .EXAMPLE
        Invoke-CopilotWorkflow -WorkflowType 'ValidateModule' -Path './Public'

        Validates all functions in the Public folder using Copilot patterns

    .EXAMPLE
        Invoke-CopilotWorkflow -WorkflowType 'GenerateTests' -Path './Public/Get-ADUserInfo.ps1'

        Generates comprehensive Pester tests for the specified function

    .NOTES
        Used Functions:
            Name                             ║ Module/Namespace
            ═════════════════════════════════╬══════════════════════════════
            Get-ChildItem                    ║ Microsoft.PowerShell.Management
            Test-Path                        ║ Microsoft.PowerShell.Management
            Write-Verbose                    ║ Microsoft.PowerShell.Utility
            Invoke-Pester                    ║ Pester
            Invoke-ScriptAnalyzer           ║ PSScriptAnalyzer

    .NOTES
        Version:         1.0
        DateModified:    7/Jan/2025
        LastModifiedBy:  Vicente Rodriguez Eguibar
                        vicente@eguibar.com
                        Eguibar IT
                        http://www.eguibarit.com

    .LINK
        https://github.com/vreguibar/EguibarIT/blob/main/.github/scripts/Invoke-CopilotWorkflow.ps1

    .COMPONENT
        GitHub Copilot Automation

    .ROLE
        Developer

    .FUNCTIONALITY
        Development Workflow Automation
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'Low'
    )]
    [OutputType([PSCustomObject])]

    param (
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 0,
            HelpMessage = 'The type of workflow to execute'
        )]
        [ValidateSet(
            'ValidateModule', 'GenerateTests', 'UpdateDocumentation', 
            'AnalyzePerformance', 'CheckSecurity', 'GenerateExamples',
            'ValidatePatterns', 'OptimizeCode'
        )]
        [String]$WorkflowType,

        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            Position = 1,
            HelpMessage = 'Path to the file or directory to process'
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
            Position = 2,
            HelpMessage = 'Output path for generated files'
        )]
        [String]$OutputPath = './Generated'
    )

    Begin {
        Set-StrictMode -Version Latest

        Write-Verbose -Message "Starting Copilot workflow: $WorkflowType"

        # Load the MCP configuration
        $McpConfigPath = Join-Path -Path $PSScriptRoot -ChildPath '..\mcp.json'
        if (Test-Path -Path $McpConfigPath) {
            $McpConfig = Get-Content -Path $McpConfigPath -Raw | ConvertFrom-Json
            Write-Verbose -Message "Loaded MCP configuration from: $McpConfigPath"
        } else {
            Write-Warning -Message "MCP configuration not found at: $McpConfigPath"
        }

        # Ensure output directory exists
        if (-not (Test-Path -Path $OutputPath)) {
            New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
            Write-Verbose -Message "Created output directory: $OutputPath"
        }

        [System.Collections.Generic.List[object]]$Results = @()

    } #end Begin

    Process {

        switch ($WorkflowType) {
            'ValidateModule' {
                Write-Verbose -Message "Validating module structure and patterns..."
                
                $ValidationResult = Invoke-ModuleValidation -Path $Path -McpConfig $McpConfig
                $Results.Add($ValidationResult)
            }

            'GenerateTests' {
                Write-Verbose -Message "Generating comprehensive Pester tests..."
                
                $TestResult = New-PesterTestsFromFunction -Path $Path -OutputPath $OutputPath
                $Results.Add($TestResult)
            }

            'UpdateDocumentation' {
                Write-Verbose -Message "Updating documentation..."
                
                $DocResult = Update-ModuleDocumentation -Path $Path -OutputPath $OutputPath
                $Results.Add($DocResult)
            }

            'AnalyzePerformance' {
                Write-Verbose -Message "Analyzing performance patterns..."
                
                $PerfResult = Invoke-PerformanceAnalysis -Path $Path
                $Results.Add($PerfResult)
            }

            'CheckSecurity' {
                Write-Verbose -Message "Checking security patterns..."
                
                $SecurityResult = Invoke-SecurityAnalysis -Path $Path -McpConfig $McpConfig
                $Results.Add($SecurityResult)
            }

            'GenerateExamples' {
                Write-Verbose -Message "Generating usage examples..."
                
                $ExampleResult = New-UsageExamples -Path $Path -OutputPath $OutputPath
                $Results.Add($ExampleResult)
            }

            'ValidatePatterns' {
                Write-Verbose -Message "Validating against MCP patterns..."
                
                $PatternResult = Test-CopilotPatterns -Path $Path -McpConfig $McpConfig
                $Results.Add($PatternResult)
            }

            'OptimizeCode' {
                Write-Verbose -Message "Optimizing code for performance and readability..."
                
                $OptimizeResult = Optimize-PowerShellCode -Path $Path -OutputPath $OutputPath
                $Results.Add($OptimizeResult)
            }
        }

    } #end Process

    End {
        Write-Verbose -Message "Copilot workflow completed: $WorkflowType"
        
        return $Results
    } #end End
} #end function Invoke-CopilotWorkflow

#region Helper Functions

function Invoke-ModuleValidation {
    param($Path, $McpConfig)
    
    $ValidationIssues = @()
    
    # Check for PowerShell files
    $PowerShellFiles = Get-ChildItem -Path $Path -Filter "*.ps1" -Recurse
    
    foreach ($File in $PowerShellFiles) {
        # Use MCP lenses to validate patterns
        $Content = Get-Content -Path $File.FullName -Raw
        
        # Check for required patterns from MCP config
        if ($McpConfig.lenses) {
            foreach ($Lens in $McpConfig.lenses) {
                if ($Lens.importance -eq 'high') {
                    if ($Content -notmatch $Lens.pattern) {
                        $ValidationIssues += [PSCustomObject]@{
                            File = $File.Name
                            Issue = "Missing pattern: $($Lens.name)"
                            Description = $Lens.description
                            Severity = 'Warning'
                        }
                    }
                }
            }
        }
    }
    
    return [PSCustomObject]@{
        WorkflowType = 'ValidateModule'
        Path = $Path
        IssuesFound = $ValidationIssues.Count
        Issues = $ValidationIssues
        Status = if ($ValidationIssues.Count -eq 0) { 'Passed' } else { 'Failed' }
    }
}

function New-PesterTestsFromFunction {
    param($Path, $OutputPath)
    
    $FunctionName = [System.IO.Path]::GetFileNameWithoutExtension($Path)
    $TestFileName = "$FunctionName.Tests.ps1"
    $TestFilePath = Join-Path -Path $OutputPath -ChildPath $TestFileName
    
    # Generate test template based on function analysis
    $TestTemplate = @"
BeforeAll {
    # Module import and setup
    `$ModuleName = 'EguibarIT'
    `$FunctionName = '$FunctionName'
    `$PathToManifest = [System.IO.Path]::Combine('..', '..', `$ModuleName, "`$ModuleName.psd1")

    Import-Module -Name `$PathToManifest -Force

    # Mock dependencies (customize based on function)
    Mock -CommandName Get-ADObject -MockWith {
        [PSCustomObject]@{
            DistinguishedName = 'CN=Test,DC=contoso,DC=com'
            ObjectClass = 'user'
        }
    }
}

Describe "$FunctionName" {
    Context "Parameter Validation" {
        BeforeAll {
            `$Command = Get-Command -Name `$FunctionName
        }

        It "Should have correct parameter attributes" {
            `$Command | Should -HaveParameter -ParameterName 'Identity' -Mandatory
        }
    }

    Context "Functionality" {
        It "Should perform expected action" {
            # Add specific functionality tests
        }
    }

    Context "Error Handling" {
        It "Should handle errors gracefully" {
            # Add error handling tests
        }
    }
}

AfterAll {
    Remove-Module -Name `$ModuleName -Force
}
"@

    Set-Content -Path $TestFilePath -Value $TestTemplate -Encoding UTF8
    
    return [PSCustomObject]@{
        WorkflowType = 'GenerateTests'
        FunctionName = $FunctionName
        TestFile = $TestFilePath
        Status = 'Generated'
    }
}

function Update-ModuleDocumentation {
    param($Path, $OutputPath)
    
    # Analyze functions and generate documentation
    $Functions = Get-ChildItem -Path $Path -Filter "*.ps1" -Recurse
    $Documentation = @()
    
    foreach ($Function in $Functions) {
        $FunctionName = [System.IO.Path]::GetFileNameWithoutExtension($Function.Name)
        $Content = Get-Content -Path $Function.FullName -Raw
        
        # Extract synopsis from help
        if ($Content -match '\.SYNOPSIS\s+(.+?)\.DESCRIPTION') {
            $Synopsis = $Matches[1].Trim()
        } else {
            $Synopsis = "No synopsis available"
        }
        
        $Documentation += [PSCustomObject]@{
            Function = $FunctionName
            Synopsis = $Synopsis
            File = $Function.Name
        }
    }
    
    # Generate README section
    $ReadmeSection = @"
## Functions

| Function | Description |
|----------|-------------|
$(($Documentation | ForEach-Object { "| $($_.Function) | $($_.Synopsis) |" }) -join "`n")

"@

    $ReadmePath = Join-Path -Path $OutputPath -ChildPath "README_Functions.md"
    Set-Content -Path $ReadmePath -Value $ReadmeSection -Encoding UTF8
    
    return [PSCustomObject]@{
        WorkflowType = 'UpdateDocumentation'
        FunctionsDocumented = $Documentation.Count
        OutputFile = $ReadmePath
        Status = 'Generated'
    }
}

function Invoke-PerformanceAnalysis {
    param($Path)
    
    $PerformanceIssues = @()
    
    # Analyze for performance anti-patterns
    $Files = Get-ChildItem -Path $Path -Filter "*.ps1" -Recurse
    
    foreach ($File in $Files) {
        $Content = Get-Content -Path $File.FullName -Raw
        
        # Check for client-side filtering
        if ($Content -match 'Get-AD\w+.*\|\s*Where-Object') {
            $PerformanceIssues += [PSCustomObject]@{
                File = $File.Name
                Issue = 'Client-side filtering detected'
                Line = 'Multiple locations'
                Suggestion = 'Use LDAP filters instead'
                Impact = 'High'
            }
        }
        
        # Check for lack of pagination
        if ($Content -match 'Get-AD\w+' -and $Content -notmatch 'PageSize|ResultSetSize') {
            $PerformanceIssues += [PSCustomObject]@{
                File = $File.Name
                Issue = 'No pagination detected'
                Line = 'AD queries'
                Suggestion = 'Add PageSize parameter for large environments'
                Impact = 'Medium'
            }
        }
    }
    
    return [PSCustomObject]@{
        WorkflowType = 'AnalyzePerformance'
        Path = $Path
        IssuesFound = $PerformanceIssues.Count
        Issues = $PerformanceIssues
        Status = if ($PerformanceIssues.Count -eq 0) { 'No Issues' } else { 'Issues Found' }
    }
}

function Invoke-SecurityAnalysis {
    param($Path, $McpConfig)
    
    $SecurityIssues = @()
    
    $Files = Get-ChildItem -Path $Path -Filter "*.ps1" -Recurse
    
    foreach ($File in $Files) {
        $Content = Get-Content -Path $File.FullName -Raw
        
        # Check for hardcoded credentials
        if ($Content -match 'ConvertTo-SecureString.*-AsPlainText') {
            $SecurityIssues += [PSCustomObject]@{
                File = $File.Name
                Issue = 'Potential hardcoded credential'
                Severity = 'High'
                Recommendation = 'Use secure credential handling'
            }
        }
        
        # Check for missing input validation
        if ($Content -match 'param\s*\(' -and $Content -notmatch 'ValidateScript|ValidateSet|ValidatePattern') {
            $SecurityIssues += [PSCustomObject]@{
                File = $File.Name
                Issue = 'Missing parameter validation'
                Severity = 'Medium'
                Recommendation = 'Add ValidateScript or other validation attributes'
            }
        }
    }
    
    return [PSCustomObject]@{
        WorkflowType = 'CheckSecurity'
        Path = $Path
        IssuesFound = $SecurityIssues.Count
        Issues = $SecurityIssues
        Status = if ($SecurityIssues.Count -eq 0) { 'Secure' } else { 'Issues Found' }
    }
}

function New-UsageExamples {
    param($Path, $OutputPath)
    
    $FunctionName = [System.IO.Path]::GetFileNameWithoutExtension($Path)
    $Content = Get-Content -Path $Path -Raw
    
    # Extract parameters from function
    $Parameters = @()
    if ($Content -match 'param\s*\((.*?)\)') {
        # Simple parameter extraction - could be enhanced
        $ParamBlock = $Matches[1]
        $Parameters = @('Identity', 'PassThru') # Default common parameters
    }
    
    $ExamplesContent = @"
# Usage Examples for $FunctionName

## Basic Usage
``````powershell
$FunctionName -Identity 'CN=User1,OU=Users,DC=contoso,DC=com'
``````

## Pipeline Usage
``````powershell
'CN=User1,OU=Users,DC=contoso,DC=com' | $FunctionName
``````

## Batch Processing
``````powershell
`$Users = @(
    'CN=User1,OU=Users,DC=contoso,DC=com',
    'CN=User2,OU=Users,DC=contoso,DC=com'
)
`$Users | $FunctionName -PassThru
``````

## Error Handling
``````powershell
try {
    $FunctionName -Identity 'CN=InvalidUser,OU=Users,DC=contoso,DC=com' -ErrorAction Stop
} catch {
    Write-Warning "Function failed: `$(`$_.Exception.Message)"
}
``````
"@

    $ExamplesPath = Join-Path -Path $OutputPath -ChildPath "$FunctionName.Examples.md"
    Set-Content -Path $ExamplesPath -Value $ExamplesContent -Encoding UTF8
    
    return [PSCustomObject]@{
        WorkflowType = 'GenerateExamples'
        FunctionName = $FunctionName
        OutputFile = $ExamplesPath
        Status = 'Generated'
    }
}

function Test-CopilotPatterns {
    param($Path, $McpConfig)
    
    $PatternResults = @()
    
    $Files = Get-ChildItem -Path $Path -Filter "*.ps1" -Recurse
    
    foreach ($File in $Files) {
        $Content = Get-Content -Path $File.FullName -Raw
        
        if ($McpConfig.lenses) {
            foreach ($Lens in $McpConfig.lenses) {
                $PatternMatch = $Content -match $Lens.pattern
                
                $PatternResults += [PSCustomObject]@{
                    File = $File.Name
                    Pattern = $Lens.name
                    Description = $Lens.description
                    Matched = $PatternMatch
                    Importance = $Lens.importance
                }
            }
        }
    }
    
    return [PSCustomObject]@{
        WorkflowType = 'ValidatePatterns'
        Path = $Path
        PatternsChecked = $PatternResults.Count
        Results = $PatternResults
        Status = 'Completed'
    }
}

function Optimize-PowerShellCode {
    param($Path, $OutputPath)
    
    $OptimizationResults = @()
    
    # This would integrate with PSScriptAnalyzer and apply optimizations
    # For now, return a placeholder
    
    return [PSCustomObject]@{
        WorkflowType = 'OptimizeCode'
        Path = $Path
        OptimizationsApplied = 0
        Status = 'Analyzed'
    }
}

#endregion Helper Functions

# Export the main function
if ($null -ne $ExecutionContext.SessionState.Module) {
    Export-ModuleMember -Function Invoke-CopilotWorkflow
} #end if
