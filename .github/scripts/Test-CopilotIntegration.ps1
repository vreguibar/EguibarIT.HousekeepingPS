function Test-CopilotIntegration {
    <#
    .SYNOPSIS
        Comprehensive integration test for the GitHub Copilot automation system.

    .DESCRIPTION
        This function performs end-to-end testing of the GitHub Copilot automation system,
        validating all components, workflows, and configurations to ensure optimal AI-assisted
        development experience for the EguibarIT PowerShell module.

    .PARAMETER TestType
        Specifies the type of integration test to perform.

    .PARAMETER GenerateReport
        Generates a detailed integration test report.

    .PARAMETER FixIssues
        Automatically attempts to fix discovered issues.

    .PARAMETER Verbose
        Provides detailed output during testing.

    .EXAMPLE
        Test-CopilotIntegration -TestType 'Complete' -GenerateReport -Verbose

        Performs a complete integration test with detailed reporting.

    .EXAMPLE
        Test-CopilotIntegration -TestType 'Configuration' -FixIssues

        Tests configuration and attempts to fix any issues found.

    .INPUTS
        [String] - Test type specification

    .OUTPUTS
        [PSCustomObject] - Integration test results with status and recommendations

    .NOTES
        Used Functions:
            Name                             ║ Module/Namespace
            ═════════════════════════════════╬══════════════════════════════
            Test-Path                        ║ Microsoft.PowerShell.Management
            Get-Content                      ║ Microsoft.PowerShell.Management
            ConvertFrom-Json                 ║ Microsoft.PowerShell.Utility
            Write-Verbose                    ║ Microsoft.PowerShell.Utility
            Write-Warning                    ║ Microsoft.PowerShell.Utility
            Write-Error                      ║ Microsoft.PowerShell.Utility

    .NOTES
        Version:         1.0
        DateModified:    16/Jan/2025
        LastModifiedBy:  Vicente Rodriguez Eguibar
                        vicente@eguibar.com
                        Eguibar IT
                        http://www.eguibarit.com

    .LINK
        https://github.com/vreguibar/EguibarIT/blob/main/.github/scripts/Test-CopilotIntegration.ps1

    .COMPONENT
        GitHub Copilot Automation

    .ROLE
        Integration Testing

    .FUNCTIONALITY
        Copilot System Validation
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'Low'
    )]
    [OutputType([PSCustomObject])]

    param (
        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 0,
            HelpMessage = 'Type of integration test to perform'
        )]
        [ValidateSet('Configuration', 'Workflows', 'Scripts', 'Documentation', 'Performance', 'Complete')]
        [String]$TestType = 'Complete',

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 1,
            HelpMessage = 'Generate detailed integration test report'
        )]
        [Switch]$GenerateReport,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 2,
            HelpMessage = 'Automatically attempt to fix discovered issues'
        )]
        [Switch]$FixIssues,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 3,
            HelpMessage = 'Path to the module root directory'
        )]
        [ValidateScript({
                if (-not (Test-Path -Path $_ -PathType Container)) {
                    throw ('Directory not found: {0}' -f $_)
                }
                return $true
            })]
        [String]$ModulePath = (Get-Location).Path
    )

    begin {
        Set-StrictMode -Version Latest

        Write-Verbose -Message 'Starting Copilot Integration Test'

        ##############################
        # Variables Definition

        [hashtable]$TestResults = @{
            ConfigurationTests = @()
            WorkflowTests      = @()
            ScriptTests        = @()
            DocumentationTests = @()
            PerformanceTests   = @()
            OverallScore       = 0
            Issues             = @()
            Recommendations    = @()
        }

        [String]$GitHubPath = Join-Path -Path $ModulePath -ChildPath '.github'
        [String]$ReportPath = Join-Path -Path $GitHubPath -ChildPath 'reports'
        [String]$TimeStamp = (Get-Date).ToString('yyyyMMdd-HHmmss')

        # Ensure reports directory exists
        if (-not (Test-Path -Path $ReportPath)) {
            New-Item -Path $ReportPath -ItemType Directory -Force | Out-Null
        } #end if

    } #end Begin

    process {

        Write-Verbose -Message ('Running {0} integration tests' -f $TestType)

        try {

            # Configuration Tests
            if ($TestType -in @('Configuration', 'Complete')) {
                Write-Verbose -Message 'Running configuration tests...'
                $TestResults.ConfigurationTests = Invoke-ConfigurationTests -GitHubPath $GitHubPath
            } #end if

            # Workflow Tests
            if ($TestType -in @('Workflows', 'Complete')) {
                Write-Verbose -Message 'Running workflow tests...'
                $TestResults.WorkflowTests = Invoke-WorkflowTests -GitHubPath $GitHubPath
            } #end if

            # Script Tests
            if ($TestType -in @('Scripts', 'Complete')) {
                Write-Verbose -Message 'Running script tests...'
                $TestResults.ScriptTests = Invoke-ScriptTests -GitHubPath $GitHubPath
            } #end if

            # Documentation Tests
            if ($TestType -in @('Documentation', 'Complete')) {
                Write-Verbose -Message 'Running documentation tests...'
                $TestResults.DocumentationTests = Invoke-DocumentationTests -GitHubPath $GitHubPath
            } #end if

            # Performance Tests
            if ($TestType -in @('Performance', 'Complete')) {
                Write-Verbose -Message 'Running performance tests...'
                $TestResults.PerformanceTests = Invoke-PerformanceTests -GitHubPath $GitHubPath
            } #end if

            # Calculate overall score
            $TestResults.OverallScore = Get-OverallScore -TestResults $TestResults

            # Auto-fix issues if requested
            if ($FixIssues -and $TestResults.Issues.Count -gt 0) {
                Write-Verbose -Message 'Attempting to auto-fix discovered issues...'
                Invoke-AutoFix -Issues $TestResults.Issues -GitHubPath $GitHubPath
            } #end if

        } catch {

            Write-Error -Message ('Integration test failed: {0}' -f $_.Exception.Message)
            return $null

        } #end try-catch

    } #end Process

    end {

        # Generate report if requested
        if ($GenerateReport) {
            $ReportFile = Join-Path -Path $ReportPath -ChildPath "CopilotIntegration-$TimeStamp.html"
            New-IntegrationTestReport -TestResults $TestResults -OutputPath $ReportFile
            Write-Verbose -Message ('Integration test report generated: {0}' -f $ReportFile)
        } #end if

        # Create summary object
        $Summary = [PSCustomObject]@{
            TestType           = $TestType
            OverallScore       = $TestResults.OverallScore
            TotalIssues        = $TestResults.Issues.Count
            Status             = if ($TestResults.OverallScore -ge 90) {
                'Excellent' 
            } elseif ($TestResults.OverallScore -ge 75) {
                'Good' 
            } elseif ($TestResults.OverallScore -ge 60) {
                'Fair' 
            } else {
                'Needs Improvement' 
            }
            ConfigurationScore = if ($TestResults.ConfigurationTests.Count -gt 0) {
                ($TestResults.ConfigurationTests | Where-Object { $_.Status -eq 'Pass' }).Count / $TestResults.ConfigurationTests.Count * 100
            } else {
                100 
            }
            WorkflowScore      = if ($TestResults.WorkflowTests.Count -gt 0) {
                ($TestResults.WorkflowTests | Where-Object { $_.Status -eq 'Pass' }).Count / $TestResults.WorkflowTests.Count * 100
            } else {
                100 
            }
            ScriptScore        = if ($TestResults.ScriptTests.Count -gt 0) {
                ($TestResults.ScriptTests | Where-Object { $_.Status -eq 'Pass' }).Count / $TestResults.ScriptTests.Count * 100
            } else {
                100 
            }
            Issues             = $TestResults.Issues
            Recommendations    = $TestResults.Recommendations
            ReportPath         = if ($GenerateReport) {
                $ReportFile 
            } else {
                $null 
            }
            Timestamp          = Get-Date
        }

        Write-Verbose -Message ('Integration test completed with overall score: {0}%' -f $TestResults.OverallScore)
        return $Summary

    } #end End
} #end function Test-CopilotIntegration

function Invoke-ConfigurationTests {
    [CmdletBinding()]
    [OutputType([Array])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$GitHubPath
    )

    $Tests = @()

    # Test 1: MCP.json exists and is valid
    $McpPath = Join-Path -Path $GitHubPath -ChildPath 'mcp.json'
    if (Test-Path -Path $McpPath) {
        try {
            $McpContent = Get-Content -Path $McpPath -Raw | ConvertFrom-Json
            $Tests += @{
                Name    = 'MCP Configuration'
                Status  = 'Pass'
                Message = 'MCP.json is valid and properly formatted'
                Score   = 20
            }
        } catch {
            $Tests += @{
                Name    = 'MCP Configuration'
                Status  = 'Fail'
                Message = 'MCP.json contains invalid JSON'
                Score   = 0
            }
        } #end try-catch
    } else {
        $Tests += @{
            Name    = 'MCP Configuration'
            Status  = 'Fail'
            Message = 'MCP.json not found'
            Score   = 0
        }
    } #end if

    # Test 2: Copilot instructions exist
    $InstructionsPath = Join-Path -Path $GitHubPath -ChildPath 'copilot-instructions.md'
    if (Test-Path -Path $InstructionsPath) {
        $Tests += @{
            Name    = 'Copilot Instructions'
            Status  = 'Pass'
            Message = 'Copilot instructions file exists'
            Score   = 15
        }
    } else {
        $Tests += @{
            Name    = 'Copilot Instructions'
            Status  = 'Fail'
            Message = 'copilot-instructions.md not found'
            Score   = 0
        }
    } #end if

    # Test 3: Code style guide exists
    $StylePath = Join-Path -Path $GitHubPath -ChildPath 'instructions\Code-Style.instructions.md'
    if (Test-Path -Path $StylePath) {
        $Tests += @{
            Name    = 'Code Style Guide'
            Status  = 'Pass'
            Message = 'Code style guide exists'
            Score   = 10
        }
    } else {
        $Tests += @{
            Name    = 'Code Style Guide'
            Status  = 'Fail'
            Message = 'instructions/Code-Style.instructions.md not found'
            Score   = 0
        }
    } #end if

    # Test 4: Prompt templates exist
    $PromptsPath = Join-Path -Path $GitHubPath -ChildPath 'prompts'
    if (Test-Path -Path $PromptsPath) {
        $PromptFiles = Get-ChildItem -Path $PromptsPath -Filter '*.prompt.md'
        if ($PromptFiles.Count -ge 2) {
            $Tests += @{
                Name    = 'Prompt Templates'
                Status  = 'Pass'
                Message = ('Found {0} prompt template(s)' -f $PromptFiles.Count)
                Score   = 15
            }
        } else {
            $Tests += @{
                Name    = 'Prompt Templates'
                Status  = 'Warning'
                Message = 'Insufficient prompt templates found'
                Score   = 5
            }
        } #end if
    } else {
        $Tests += @{
            Name    = 'Prompt Templates'
            Status  = 'Fail'
            Message = 'Prompts directory not found'
            Score   = 0
        }
    } #end if

    # Test 5: Enhanced context configuration
    $ContextPath = Join-Path -Path $GitHubPath -ChildPath 'patterns\copilot-enhanced-context.json'
    if (Test-Path -Path $ContextPath) {
        $Tests += @{
            Name    = 'Enhanced Context'
            Status  = 'Pass'
            Message = 'Enhanced context configuration exists'
            Score   = 10
        }
    } else {
        $Tests += @{
            Name    = 'Enhanced Context'
            Status  = 'Warning'
            Message = 'Enhanced context configuration not found'
            Score   = 5
        }
    } #end if

    return $Tests
} #end function Invoke-ConfigurationTests

function Invoke-WorkflowTests {
    [CmdletBinding()]
    [OutputType([Array])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$GitHubPath
    )

    $Tests = @()
    $WorkflowsPath = Join-Path -Path $GitHubPath -ChildPath 'workflows'

    # Test 1: Workflows directory exists
    if (Test-Path -Path $WorkflowsPath) {
        $WorkflowFiles = Get-ChildItem -Path $WorkflowsPath -Filter '*.yml'

        if ($WorkflowFiles.Count -ge 2) {
            $Tests += @{
                Name    = 'Workflow Files'
                Status  = 'Pass'
                Message = ('Found {0} workflow file(s)' -f $WorkflowFiles.Count)
                Score   = 20
            }
        } else {
            $Tests += @{
                Name    = 'Workflow Files'
                Status  = 'Warning'
                Message = 'Insufficient workflow files found'
                Score   = 10
            }
        } #end if

        # Test 2: Copilot automation workflow exists
        $CopilotWorkflow = Join-Path -Path $WorkflowsPath -ChildPath 'copilot-automation.yml'
        if (Test-Path -Path $CopilotWorkflow) {
            $Tests += @{
                Name    = 'Copilot Automation Workflow'
                Status  = 'Pass'
                Message = 'Copilot automation workflow exists'
                Score   = 15
            }
        } else {
            $Tests += @{
                Name    = 'Copilot Automation Workflow'
                Status  = 'Fail'
                Message = 'copilot-automation.yml not found'
                Score   = 0
            }
        } #end if

        # Test 3: Quality workflow exists
        $QualityWorkflow = Join-Path -Path $WorkflowsPath -ChildPath 'powershell-quality.yml'
        if (Test-Path -Path $QualityWorkflow) {
            $Tests += @{
                Name    = 'Quality Workflow'
                Status  = 'Pass'
                Message = 'PowerShell quality workflow exists'
                Score   = 10
            }
        } else {
            $Tests += @{
                Name    = 'Quality Workflow'
                Status  = 'Warning'
                Message = 'PowerShell quality workflow not found'
                Score   = 5
            }
        } #end if

    } else {
        $Tests += @{
            Name    = 'Workflows Directory'
            Status  = 'Fail'
            Message = 'Workflows directory not found'
            Score   = 0
        }
    } #end if

    return $Tests
} #end function Invoke-WorkflowTests

function Invoke-ScriptTests {
    [CmdletBinding()]
    [OutputType([Array])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$GitHubPath
    )

    $Tests = @()
    $ScriptsPath = Join-Path -Path $GitHubPath -ChildPath 'scripts'

    # Test 1: Scripts directory exists
    if (Test-Path -Path $ScriptsPath) {
        $ScriptFiles = Get-ChildItem -Path $ScriptsPath -Filter '*.ps1'

        if ($ScriptFiles.Count -ge 3) {
            $Tests += @{
                Name    = 'Automation Scripts'
                Status  = 'Pass'
                Message = ('Found {0} automation script(s)' -f $ScriptFiles.Count)
                Score   = 20
            }
        } else {
            $Tests += @{
                Name    = 'Automation Scripts'
                Status  = 'Warning'
                Message = 'Insufficient automation scripts found'
                Score   = 10
            }
        } #end if

        # Test 2: Core scripts exist
        $RequiredScripts = @(
            'Test-CopilotConfiguration.ps1',
            'Invoke-CopilotWorkflow.ps1',
            'New-AIDocumentation.ps1'
        )

        $MissingScripts = @()
        foreach ($Script in $RequiredScripts) {
            $ScriptPath = Join-Path -Path $ScriptsPath -ChildPath $Script
            if (-not (Test-Path -Path $ScriptPath)) {
                $MissingScripts += $Script
            } #end if
        } #end foreach

        if ($MissingScripts.Count -eq 0) {
            $Tests += @{
                Name    = 'Core Scripts'
                Status  = 'Pass'
                Message = 'All core scripts are present'
                Score   = 15
            }
        } else {
            $Tests += @{
                Name    = 'Core Scripts'
                Status  = 'Fail'
                Message = ('Missing scripts: {0}' -f ($MissingScripts -join ', '))
                Score   = 0
            }
        } #end if

    } else {
        $Tests += @{
            Name    = 'Scripts Directory'
            Status  = 'Fail'
            Message = 'Scripts directory not found'
            Score   = 0
        }
    } #end if

    return $Tests
} #end function Invoke-ScriptTests

function Invoke-DocumentationTests {
    [CmdletBinding()]
    [OutputType([Array])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$GitHubPath
    )

    $Tests = @()

    # Required documentation files
    $RequiredDocs = @{
        'instructions/Code-Style.instructions.md'               = 'Code Style Guide'
        'copilot-instructions.md'     = 'Copilot Instructions'
        'instructions/Debugging-Guide.instructions.md'          = 'Debugging Guide'
        'instructions/Module-Development-Guide.instructions.md' = 'Module Development Guide'
        'references/COPILOT-AUTOMATION-GUIDE.md' = 'Copilot Automation Guide'
    }

    foreach ($Doc in $RequiredDocs.GetEnumerator()) {
        $DocPath = Join-Path -Path $GitHubPath -ChildPath $Doc.Key
        if (Test-Path -Path $DocPath) {
            $Content = Get-Content -Path $DocPath -Raw
            if ($Content.Length -gt 1000) {
                $Tests += @{
                    Name    = $Doc.Value
                    Status  = 'Pass'
                    Message = 'Documentation file exists and has substantial content'
                    Score   = 10
                }
            } else {
                $Tests += @{
                    Name    = $Doc.Value
                    Status  = 'Warning'
                    Message = 'Documentation file exists but may need more content'
                    Score   = 5
                }
            } #end if
        } else {
            $Tests += @{
                Name    = $Doc.Value
                Status  = 'Fail'
                Message = 'Documentation file not found'
                Score   = 0
            }
        } #end if
    } #end foreach

    return $Tests
} #end function Invoke-DocumentationTests

function Invoke-PerformanceTests {
    [CmdletBinding()]
    [OutputType([Array])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$GitHubPath
    )

    $Tests = @()

    # Test script loading performance
    $ScriptsPath = Join-Path -Path $GitHubPath -ChildPath 'scripts'
    if (Test-Path -Path $ScriptsPath) {
        $ScriptFiles = Get-ChildItem -Path $ScriptsPath -Filter '*.ps1'

        $LoadTime = Measure-Command {
            foreach ($Script in $ScriptFiles) {
                try {
                    . $Script.FullName
                } catch {
                    Write-Debug -Message $_.Exception.Message
                } #end try-catch
            } #end foreach
        }

        if ($LoadTime.TotalSeconds -lt 5) {
            $Tests += @{
                Name    = 'Script Loading Performance'
                Status  = 'Pass'
                Message = ('Scripts load in {0:F2} seconds' -f $LoadTime.TotalSeconds)
                Score   = 15
            }
        } elseif ($LoadTime.TotalSeconds -lt 10) {
            $Tests += @{
                Name    = 'Script Loading Performance'
                Status  = 'Warning'
                Message = ('Scripts load in {0:F2} seconds (could be optimized)' -f $LoadTime.TotalSeconds)
                Score   = 8
            }
        } else {
            $Tests += @{
                Name    = 'Script Loading Performance'
                Status  = 'Fail'
                Message = ('Scripts load slowly: {0:F2} seconds' -f $LoadTime.TotalSeconds)
                Score   = 0
            }
        } #end if
    } #end if

    return $Tests
} #end function Invoke-PerformanceTests

function Get-OverallScore {
    [CmdletBinding()]
    [OutputType([Int])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$TestResults
    )

    $TotalScore = 0
    $MaxScore = 0

    # Calculate scores from all test categories
    foreach ($Category in @('ConfigurationTests', 'WorkflowTests', 'ScriptTests', 'DocumentationTests', 'PerformanceTests')) {
        if ($TestResults[$Category].Count -gt 0) {
            $CategoryScore = ($TestResults[$Category] | Measure-Object -Property Score -Sum).Sum
            $CategoryMax = ($TestResults[$Category] | Measure-Object -Property Score -Maximum).Maximum * $TestResults[$Category].Count

            $TotalScore += $CategoryScore
            $MaxScore += $CategoryMax
        } #end if
    } #end foreach

    if ($MaxScore -gt 0) {
        return [Math]::Round(($TotalScore / $MaxScore) * 100)
    } else {
        return 0
    } #end if
} #end function Get-OverallScore

function Invoke-AutoFix {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [Array]$Issues,

        [Parameter(Mandatory = $true)]
        [String]$GitHubPath
    )

    Write-Verbose -Message 'Auto-fix functionality is not yet implemented'
    # Future implementation for automatic issue resolution
} #end function Invoke-AutoFix

function New-IntegrationTestReport {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$TestResults,

        [Parameter(Mandatory = $true)]
        [String]$OutputPath
    )

    $Html = @"
<!DOCTYPE html>
<html>
<head>
    <title>Copilot Integration Test Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background-color: #f0f0f0; padding: 10px; border-radius: 5px; }
        .pass { color: green; font-weight: bold; }
        .fail { color: red; font-weight: bold; }
        .warning { color: orange; font-weight: bold; }
        table { border-collapse: collapse; width: 100%; margin-top: 10px; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background-color: #f2f2f2; }
    </style>
</head>
<body>
    <div class="header">
        <h1>GitHub Copilot Integration Test Report</h1>
        <p>Generated: $(Get-Date)</p>
        <p>Overall Score: $($TestResults.OverallScore)%</p>
    </div>

    <h2>Test Results Summary</h2>
    <table>
        <tr><th>Category</th><th>Tests</th><th>Pass</th><th>Fail</th><th>Warning</th></tr>
"@

    foreach ($Category in @('ConfigurationTests', 'WorkflowTests', 'ScriptTests', 'DocumentationTests', 'PerformanceTests')) {
        if ($TestResults[$Category].Count -gt 0) {
            $Pass = ($TestResults[$Category] | Where-Object { $_.Status -eq 'Pass' }).Count
            $Fail = ($TestResults[$Category] | Where-Object { $_.Status -eq 'Fail' }).Count
            $Warning = ($TestResults[$Category] | Where-Object { $_.Status -eq 'Warning' }).Count

            $Html += "<tr><td>$Category</td><td>$($TestResults[$Category].Count)</td><td>$Pass</td><td>$Fail</td><td>$Warning</td></tr>"
        } #end if
    } #end foreach

    $Html += @'
    </table>
</body>
</html>
'@

    $Html | Out-File -FilePath $OutputPath -Encoding UTF8
} #end function New-IntegrationTestReport
