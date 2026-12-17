function New-ModuleHealthDashboard {
    <#
    .SYNOPSIS
        Generates a comprehensive health dashboard for the EguibarIT PowerShell module.

    .DESCRIPTION
        This function creates an interactive HTML dashboard that provides real-time insights
        into module health, including function analysis, test coverage, performance metrics,
        security status, and Copilot automation system health.

    .PARAMETER ModulePath
        Path to the PowerShell module root directory.

    .PARAMETER OutputPath
        Path where the dashboard HTML file will be generated.

    .PARAMETER IncludeMetrics
        Include detailed performance and quality metrics.

    .PARAMETER RefreshInterval
        Auto-refresh interval for the dashboard in seconds (0 = no refresh).

    .PARAMETER Theme
        Dashboard color theme.

    .EXAMPLE
        New-ModuleHealthDashboard -ModulePath 'C:\Modules\EguibarIT' -OutputPath 'C:\Reports\dashboard.html'

        Generates a basic health dashboard for the module.

    .EXAMPLE
        New-ModuleHealthDashboard -IncludeMetrics -Theme 'Dark' -RefreshInterval 300

        Creates a comprehensive dashboard with metrics, dark theme, and 5-minute refresh.

    .INPUTS
        [String] - Module path specification

    .OUTPUTS
        [PSCustomObject] - Dashboard generation results and statistics

    .NOTES
        Used Functions:
            Name                             ║ Module/Namespace
            ═════════════════════════════════╬══════════════════════════════
            Get-ChildItem                    ║ Microsoft.PowerShell.Management
            Get-Content                      ║ Microsoft.PowerShell.Management
            Test-Path                        ║ Microsoft.PowerShell.Management
            ConvertTo-Html                   ║ Microsoft.PowerShell.Utility
            Write-Verbose                    ║ Microsoft.PowerShell.Utility

    .NOTES
        Version:         1.0
        DateModified:    16/Jan/2025
        LastModifiedBy:  Vicente Rodriguez Eguibar
                        vicente@eguibar.com
                        Eguibar IT
                        http://www.eguibarit.com

    .LINK
        https://github.com/vreguibar/EguibarIT/blob/main/.github/scripts/New-ModuleHealthDashboard.ps1

    .COMPONENT
        Module Health Monitoring

    .ROLE
        Health Dashboard Generation

    .FUNCTIONALITY
        Module Status Reporting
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
            HelpMessage = 'Path to the PowerShell module root directory'
        )]
        [ValidateScript({
                if (-not (Test-Path -Path $_ -PathType Container)) {
                    throw ('Directory not found: {0}' -f $_)
                }
                return $true
            })]
        [String]$ModulePath = (Get-Location).Path,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 1,
            HelpMessage = 'Output path for the dashboard HTML file'
        )]
        [String]$OutputPath = (Join-Path -Path $ModulePath -ChildPath '.github\reports\health-dashboard.html'),

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 2,
            HelpMessage = 'Include detailed performance and quality metrics'
        )]
        [Switch]$IncludeMetrics,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 3,
            HelpMessage = 'Auto-refresh interval in seconds (0 = no refresh)'
        )]
        [ValidateRange(0, 3600)]
        [Int]$RefreshInterval = 0,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 4,
            HelpMessage = 'Dashboard color theme'
        )]
        [ValidateSet('Light', 'Dark', 'Blue', 'Green')]
        [String]$Theme = 'Light'
    )

    begin {
        Set-StrictMode -Version Latest

        Write-Verbose -Message 'Starting Module Health Dashboard generation'

        ##############################
        # Variables Definition

        [hashtable]$HealthData = @{
            ModuleInfo         = @{}
            FunctionStats      = @{}
            TestCoverage       = @{}
            SecurityStatus     = @{}
            PerformanceMetrics = @{}
            CopilotHealth      = @{}
            Issues             = @()
            Recommendations    = @()
        }

        [String]$TimeStamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        [String]$ReportsDir = Split-Path -Path $OutputPath -Parent

        # Ensure reports directory exists
        if (-not (Test-Path -Path $ReportsDir)) {
            New-Item -Path $ReportsDir -ItemType Directory -Force | Out-Null
        } #end if

        # Define theme colors
        [hashtable]$ThemeColors = @{
            Light = @{
                Primary    = '#0078d4'
                Secondary  = '#f3f2f1'
                Success    = '#107c10'
                Warning    = '#ff8c00'
                Danger     = '#d13438'
                Background = '#ffffff'
                Text       = '#323130'
            }
            Dark  = @{
                Primary    = '#0078d4'
                Secondary  = '#323130'
                Success    = '#00bcf2'
                Warning    = '#ffb900'
                Danger     = '#f7630c'
                Background = '#1b1a19'
                Text       = '#ffffff'
            }
            Blue  = @{
                Primary    = '#004578'
                Secondary  = '#deecf9'
                Success    = '#0078d4'
                Warning    = '#fde300'
                Danger     = '#d13438'
                Background = '#f8f9fa'
                Text       = '#323130'
            }
            Green = @{
                Primary    = '#107c10'
                Secondary  = '#f3f9f1'
                Success    = '#00bcf2'
                Warning    = '#ff8c00'
                Danger     = '#d13438'
                Background = '#ffffff'
                Text       = '#323130'
            }
        }

    } #end Begin

    process {

        Write-Verbose -Message 'Collecting module health data...'

        try {

            # Collect module information
            $HealthData.ModuleInfo = Get-ModuleInformation -ModulePath $ModulePath

            # Analyze functions
            $HealthData.FunctionStats = Get-FunctionStatistics -ModulePath $ModulePath

            # Check test coverage
            $HealthData.TestCoverage = Get-TestCoverageData -ModulePath $ModulePath

            # Security assessment
            $HealthData.SecurityStatus = Get-SecurityStatus -ModulePath $ModulePath

            # Performance metrics (if requested)
            if ($IncludeMetrics) {
                $HealthData.PerformanceMetrics = Get-PerformanceMetrics -ModulePath $ModulePath
            } #end if

            # Copilot system health
            $HealthData.CopilotHealth = Get-CopilotSystemHealth -ModulePath $ModulePath

            # Generate dashboard HTML
            if ($PSCmdlet.ShouldProcess($OutputPath, 'Generate health dashboard')) {
                $DashboardHtml = New-DashboardHtml -HealthData $HealthData -Theme $ThemeColors[$Theme] -RefreshInterval $RefreshInterval
                $DashboardHtml | Out-File -FilePath $OutputPath -Encoding UTF8 -Force
                Write-Verbose -Message ('Dashboard generated: {0}' -f $OutputPath)
            } #end if

        } catch {

            Write-Error -Message ('Failed to generate health dashboard: {0}' -f $_.Exception.Message)
            return $null

        } #end try-catch

    } #end Process

    end {

        # Create summary object
        $Summary = [PSCustomObject]@{
            ModuleName      = $HealthData.ModuleInfo.Name
            TotalFunctions  = $HealthData.FunctionStats.TotalFunctions
            TestCoverage    = $HealthData.TestCoverage.CoveragePercentage
            SecurityScore   = $HealthData.SecurityStatus.OverallScore
            CopilotHealth   = $HealthData.CopilotHealth.OverallHealth
            IssuesFound     = $HealthData.Issues.Count
            DashboardPath   = $OutputPath
            GeneratedAt     = $TimeStamp
            RefreshInterval = $RefreshInterval
            Theme           = $Theme
        }

        Write-Verbose -Message 'Module Health Dashboard generation completed'
        return $Summary

    } #end End
} #end function New-ModuleHealthDashboard

function Get-ModuleInformation {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$ModulePath
    )

    $ModuleInfo = @{
        Name              = Split-Path -Path $ModulePath -Leaf
        Path              = $ModulePath
        Version           = 'Unknown'
        Author            = 'Unknown'
        Description       = 'No description available'
        PowerShellVersion = 'Unknown'
        LastModified      = (Get-Date)
    }

    # Try to get information from module manifest
    $ManifestPath = Get-ChildItem -Path $ModulePath -Filter '*.psd1' | Select-Object -First 1
    if ($ManifestPath) {
        try {
            $Manifest = Import-PowerShellDataFile -Path $ManifestPath.FullName
            $ModuleInfo.Version = $Manifest.ModuleVersion
            $ModuleInfo.Author = $Manifest.Author
            $ModuleInfo.Description = $Manifest.Description
            $ModuleInfo.PowerShellVersion = $Manifest.PowerShellVersion
        } catch {
            Write-Warning -Message ('Could not read module manifest: {0}' -f $_.Exception.Message)
        } #end try-catch
    } #end if

    # Get last modified date
    $LastModified = Get-ChildItem -Path $ModulePath -Recurse -File |
        Sort-Object LastWriteTime -Descending |
            Select-Object -First 1 -ExpandProperty LastWriteTime

    if ($LastModified) {
        $ModuleInfo.LastModified = $LastModified
    } #end if

    return $ModuleInfo
} #end function Get-ModuleInformation

function Get-FunctionStatistics {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$ModulePath
    )

    $Stats = @{
        TotalFunctions      = 0
        PublicFunctions     = 0
        PrivateFunctions    = 0
        FunctionsWithHelp   = 0
        FunctionsWithTests  = 0
        AverageLineCount    = 0
        ComplexFunctions    = 0
        FunctionsByCategory = @{}
    }

    # Analyze public functions
    $PublicPath = Join-Path -Path $ModulePath -ChildPath 'Public'
    if (Test-Path -Path $PublicPath) {
        $PublicFunctions = Get-ChildItem -Path $PublicPath -Filter '*.ps1' -Recurse
        $Stats.PublicFunctions = $PublicFunctions.Count

        foreach ($Function in $PublicFunctions) {
            $Content = Get-Content -Path $Function.FullName -Raw

            # Check for help
            if ($Content -match '\.SYNOPSIS') {
                $Stats.FunctionsWithHelp++
            } #end if

            # Count lines
            $LineCount = ($Content -split "`n").Count
            $Stats.AverageLineCount += $LineCount

            # Check complexity (simple heuristic)
            if ($LineCount -gt 200 -or ($Content -split 'if|foreach|while|switch').Count -gt 10) {
                $Stats.ComplexFunctions++
            } #end if
        } #end foreach
    } #end if

    # Analyze private functions
    $PrivatePath = Join-Path -Path $ModulePath -ChildPath 'Private'
    if (Test-Path -Path $PrivatePath) {
        $PrivateFunctions = Get-ChildItem -Path $PrivatePath -Filter '*.ps1' -Recurse
        $Stats.PrivateFunctions = $PrivateFunctions.Count
    } #end if

    $Stats.TotalFunctions = $Stats.PublicFunctions + $Stats.PrivateFunctions

    if ($Stats.TotalFunctions -gt 0) {
        $Stats.AverageLineCount = [Math]::Round($Stats.AverageLineCount / $Stats.TotalFunctions)
    } #end if

    # Check test coverage
    $TestsPath = Join-Path -Path $ModulePath -ChildPath 'Tests'
    if (Test-Path -Path $TestsPath) {
        $TestFiles = Get-ChildItem -Path $TestsPath -Filter '*.Tests.ps1'
        $Stats.FunctionsWithTests = $TestFiles.Count
    } #end if

    return $Stats
} #end function Get-FunctionStatistics

function Get-TestCoverageData {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$ModulePath
    )

    $Coverage = @{
        TotalTests         = 0
        PassingTests       = 0
        FailingTests       = 0
        CoveragePercentage = 0
        TestFiles          = 0
        LastTestRun        = 'Never'
    }

    $TestsPath = Join-Path -Path $ModulePath -ChildPath 'Tests'
    if (Test-Path -Path $TestsPath) {
        $TestFiles = Get-ChildItem -Path $TestsPath -Filter '*.Tests.ps1'
        $Coverage.TestFiles = $TestFiles.Count

        # Simple heuristic for coverage - actual implementation would run Pester
        $PublicPath = Join-Path -Path $ModulePath -ChildPath 'Public'
        if (Test-Path -Path $PublicPath) {
            $PublicFunctions = Get-ChildItem -Path $PublicPath -Filter '*.ps1' -Recurse
            if ($PublicFunctions.Count -gt 0) {
                $Coverage.CoveragePercentage = [Math]::Round(($TestFiles.Count / $PublicFunctions.Count) * 100)
            } #end if
        } #end if
    } #end if

    return $Coverage
} #end function Get-TestCoverageData

function Get-SecurityStatus {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$ModulePath
    )

    $Security = @{
        OverallScore             = 0
        SecurityIssues           = @()
        SecureCredentialHandling = $false
        InputValidation          = $false
        ErrorHandling            = $false
        NoHardcodedSecrets       = $true
    }

    # Scan for security patterns
    $AllPowerShellFiles = Get-ChildItem -Path $ModulePath -Filter '*.ps1' -Recurse

    foreach ($File in $AllPowerShellFiles) {
        $Content = Get-Content -Path $File.FullName -Raw

        # Check for credential handling
        if ($Content -match '\[PSCredential\]|\[System\.Management\.Automation\.PSCredential\]') {
            $Security.SecureCredentialHandling = $true
        } #end if

        # Check for input validation
        if ($Content -match '\[Validate\w+\]') {
            $Security.InputValidation = $true
        } #end if

        # Check for error handling
        if ($Content -match 'try\s*{[\s\S]*?}\s*catch') {
            $Security.ErrorHandling = $true
        } #end if

        # Check for hardcoded secrets (simple patterns)
        if ($Content -match 'password\s*=\s*["''][^"'']+ ["'']|apikey\s*=\s*["''][^"'']+ ["'']' -and
            $Content -notmatch 'example|sample|demo') {
            $Security.NoHardcodedSecrets = $false
            $Security.SecurityIssues += ('Potential hardcoded secret in {0}' -f $File.Name)
        } #end if
    } #end foreach

    # Calculate overall score
    $Score = 0
    if ($Security.SecureCredentialHandling) {
        $Score += 25 
    }
    if ($Security.InputValidation) {
        $Score += 25 
    }
    if ($Security.ErrorHandling) {
        $Score += 25 
    }
    if ($Security.NoHardcodedSecrets) {
        $Score += 25 
    }

    $Security.OverallScore = $Score

    return $Security
} #end function Get-SecurityStatus

function Get-PerformanceMetrics {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$ModulePath
    )

    $Metrics = @{
        ModuleLoadTime    = 0
        FunctionCount     = 0
        AverageComplexity = 0
        LargestFunction   = @{
            Name      = 'Unknown'
            LineCount = 0
        }
        PerformanceIssues = @()
    }

    # Measure module load time
    $ModuleFile = Get-ChildItem -Path $ModulePath -Filter '*.psm1' | Select-Object -First 1
    if ($ModuleFile) {
        $LoadTime = Measure-Command {
            try {
                . $ModuleFile.FullName
            } catch {
                Write-Debug -Message $_.Exception.Message
            } #end try-catch
        }
        $Metrics.ModuleLoadTime = [Math]::Round($LoadTime.TotalSeconds, 3)
    } #end if

    # Analyze function complexity
    $AllFunctions = Get-ChildItem -Path $ModulePath -Filter '*.ps1' -Recurse
    $TotalComplexity = 0

    foreach ($Function in $AllFunctions) {
        $Content = Get-Content -Path $Function.FullName -Raw
        $LineCount = ($Content -split "`n").Count

        # Simple complexity calculation
        $Complexity = ($Content -split 'if|foreach|while|switch|try|catch').Count
        $TotalComplexity += $Complexity

        # Track largest function
        if ($LineCount -gt $Metrics.LargestFunction.LineCount) {
            $Metrics.LargestFunction.Name = $Function.BaseName
            $Metrics.LargestFunction.LineCount = $LineCount
        } #end if

        # Identify potential performance issues
        if ($Content -match 'Get-ADUser.*-Filter \*' -or $Content -match 'Where-Object.*\$_') {
            $Metrics.PerformanceIssues += ('Potential performance issue in {0}' -f $Function.Name)
        } #end if
    } #end foreach

    $Metrics.FunctionCount = $AllFunctions.Count
    if ($AllFunctions.Count -gt 0) {
        $Metrics.AverageComplexity = [Math]::Round($TotalComplexity / $AllFunctions.Count, 1)
    } #end if

    return $Metrics
} #end function Get-PerformanceMetrics

function Get-CopilotSystemHealth {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$ModulePath
    )

    $Health = @{
        OverallHealth       = 'Unknown'
        ConfigurationStatus = 'Not Checked'
        WorkflowStatus      = 'Not Checked'
        ScriptStatus        = 'Not Checked'
        DocumentationStatus = 'Not Checked'
        Issues              = @()
    }

    $GitHubPath = Join-Path -Path $ModulePath -ChildPath '.github'

    if (Test-Path -Path $GitHubPath) {
        $Score = 0
        $MaxScore = 4

        # Check MCP configuration
        $McpPath = Join-Path -Path $GitHubPath -ChildPath 'mcp.json'
        if (Test-Path -Path $McpPath) {
            $Health.ConfigurationStatus = 'OK'
            $Score++
        } else {
            $Health.ConfigurationStatus = 'Missing'
            $Health.Issues += 'MCP configuration file not found'
        } #end if

        # Check workflows
        $WorkflowsPath = Join-Path -Path $GitHubPath -ChildPath 'workflows'
        if (Test-Path -Path $WorkflowsPath) {
            $WorkflowFiles = Get-ChildItem -Path $WorkflowsPath -Filter '*.yml'
            if ($WorkflowFiles.Count -ge 2) {
                $Health.WorkflowStatus = 'OK'
                $Score++
            } else {
                $Health.WorkflowStatus = 'Incomplete'
                $Health.Issues += 'Insufficient workflow files'
            } #end if
        } else {
            $Health.WorkflowStatus = 'Missing'
            $Health.Issues += 'Workflows directory not found'
        } #end if

        # Check scripts
        $ScriptsPath = Join-Path -Path $GitHubPath -ChildPath 'scripts'
        if (Test-Path -Path $ScriptsPath) {
            $ScriptFiles = Get-ChildItem -Path $ScriptsPath -Filter '*.ps1'
            if ($ScriptFiles.Count -ge 3) {
                $Health.ScriptStatus = 'OK'
                $Score++
            } else {
                $Health.ScriptStatus = 'Incomplete'
                $Health.Issues += 'Insufficient automation scripts'
            } #end if
        } else {
            $Health.ScriptStatus = 'Missing'
            $Health.Issues += 'Scripts directory not found'
        } #end if

        # Check documentation
        $RequiredDocs = @('instructions\Code-Style.instructions.md', 'copilot-instructions.md')
        $MissingDocs = @()
        foreach ($Doc in $RequiredDocs) {
            if (-not (Test-Path -Path (Join-Path -Path $GitHubPath -ChildPath $Doc))) {
                $MissingDocs += $Doc
            } #end if
        } #end foreach

        if ($MissingDocs.Count -eq 0) {
            $Health.DocumentationStatus = 'OK'
            $Score++
        } else {
            $Health.DocumentationStatus = 'Incomplete'
            $Health.Issues += ('Missing documentation: {0}' -f ($MissingDocs -join ', '))
        } #end if

        # Calculate overall health
        $HealthPercentage = ($Score / $MaxScore) * 100
        $Health.OverallHealth = if ($HealthPercentage -eq 100) {
            'Excellent' 
        } elseif ($HealthPercentage -ge 75) {
            'Good' 
        } elseif ($HealthPercentage -ge 50) {
            'Fair' 
        } else {
            'Poor' 
        }

    } else {
        $Health.OverallHealth = 'Critical'
        $Health.Issues += '.github directory not found'
    } #end if

    return $Health
} #end function Get-CopilotSystemHealth

function New-DashboardHtml {
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$HealthData,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $true)]
        [Int]$RefreshInterval
    )

    $RefreshTag = if ($RefreshInterval -gt 0) {
        "<meta http-equiv='refresh' content='$RefreshInterval'>"
    } else {
        ''
    }

    $Html = @"
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>EguibarIT Module Health Dashboard</title>
    $RefreshTag
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background-color: $($Theme.Background);
            color: $($Theme.Text);
            line-height: 1.6;
        }

        .container {
            max-width: 1200px;
            margin: 0 auto;
            padding: 20px;
        }

        .header {
            background: linear-gradient(135deg, $($Theme.Primary), $($Theme.Secondary));
            color: white;
            padding: 30px;
            border-radius: 10px;
            margin-bottom: 30px;
            box-shadow: 0 4px 15px rgba(0,0,0,0.1);
        }

        .header h1 {
            font-size: 2.5em;
            margin-bottom: 10px;
        }

        .header .subtitle {
            font-size: 1.2em;
            opacity: 0.9;
        }

        .grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
            gap: 20px;
            margin-bottom: 30px;
        }

        .card {
            background: $($Theme.Secondary);
            padding: 25px;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
            transition: transform 0.3s ease;
        }

        .card:hover {
            transform: translateY(-5px);
        }

        .card h3 {
            color: $($Theme.Primary);
            font-size: 1.3em;
            margin-bottom: 15px;
            border-bottom: 2px solid $($Theme.Primary);
            padding-bottom: 5px;
        }

        .metric {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 10px;
            padding: 8px 0;
        }

        .metric-label {
            font-weight: 500;
        }

        .metric-value {
            font-weight: bold;
            font-size: 1.1em;
        }

        .status-excellent { color: $($Theme.Success); }
        .status-good { color: $($Theme.Success); }
        .status-fair { color: $($Theme.Warning); }
        .status-poor { color: $($Theme.Danger); }
        .status-critical { color: $($Theme.Danger); }

        .progress-bar {
            width: 100%;
            height: 8px;
            background-color: rgba(0,0,0,0.1);
            border-radius: 4px;
            overflow: hidden;
            margin-top: 5px;
        }

        .progress-fill {
            height: 100%;
            background: linear-gradient(90deg, $($Theme.Success), $($Theme.Primary));
            transition: width 0.3s ease;
        }

        .issues-list {
            background: rgba(255,0,0,0.1);
            border-left: 4px solid $($Theme.Danger);
            padding: 15px;
            border-radius: 5px;
            margin-top: 15px;
        }

        .issues-list ul {
            margin-left: 20px;
        }

        .issues-list li {
            margin-bottom: 5px;
        }

        .footer {
            text-align: center;
            margin-top: 30px;
            padding: 20px;
            color: rgba(0,0,0,0.6);
            font-size: 0.9em;
        }

        .timestamp {
            font-style: italic;
            opacity: 0.8;
        }

        @media (max-width: 768px) {
            .grid {
                grid-template-columns: 1fr;
            }

            .header h1 {
                font-size: 2em;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🚀 EguibarIT Module Health Dashboard</h1>
            <div class="subtitle">Comprehensive module status and health monitoring</div>
            <div class="timestamp">Last updated: $(Get-Date)</div>
        </div>

        <div class="grid">
            <!-- Module Information -->
            <div class="card">
                <h3>📦 Module Information</h3>
                <div class="metric">
                    <span class="metric-label">Module Name:</span>
                    <span class="metric-value">$($HealthData.ModuleInfo.Name)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Version:</span>
                    <span class="metric-value">$($HealthData.ModuleInfo.Version)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Author:</span>
                    <span class="metric-value">$($HealthData.ModuleInfo.Author)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Last Modified:</span>
                    <span class="metric-value">$($HealthData.ModuleInfo.LastModified.ToString('yyyy-MM-dd'))</span>
                </div>
            </div>

            <!-- Function Statistics -->
            <div class="card">
                <h3>⚡ Function Statistics</h3>
                <div class="metric">
                    <span class="metric-label">Total Functions:</span>
                    <span class="metric-value">$($HealthData.FunctionStats.TotalFunctions)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Public Functions:</span>
                    <span class="metric-value">$($HealthData.FunctionStats.PublicFunctions)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Private Functions:</span>
                    <span class="metric-value">$($HealthData.FunctionStats.PrivateFunctions)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">With Help:</span>
                    <span class="metric-value">$($HealthData.FunctionStats.FunctionsWithHelp)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Average Lines:</span>
                    <span class="metric-value">$($HealthData.FunctionStats.AverageLineCount)</span>
                </div>
            </div>

            <!-- Test Coverage -->
            <div class="card">
                <h3>🧪 Test Coverage</h3>
                <div class="metric">
                    <span class="metric-label">Test Files:</span>
                    <span class="metric-value">$($HealthData.TestCoverage.TestFiles)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Coverage:</span>
                    <span class="metric-value">$($HealthData.TestCoverage.CoveragePercentage)%</span>
                </div>
                <div class="progress-bar">
                    <div class="progress-fill" style="width: $($HealthData.TestCoverage.CoveragePercentage)%"></div>
                </div>
            </div>

            <!-- Security Status -->
            <div class="card">
                <h3>🔒 Security Status</h3>
                <div class="metric">
                    <span class="metric-label">Security Score:</span>
                    <span class="metric-value status-$(if($HealthData.SecurityStatus.OverallScore -ge 75){'good'}elseif($HealthData.SecurityStatus.OverallScore -ge 50){'fair'}else{'poor'})">$($HealthData.SecurityStatus.OverallScore)%</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Credential Handling:</span>
                    <span class="metric-value status-$(if($HealthData.SecurityStatus.SecureCredentialHandling){'good'}else{'poor'})">$(if($HealthData.SecurityStatus.SecureCredentialHandling){'✓ Secure'}else{'✗ Issues'})</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Input Validation:</span>
                    <span class="metric-value status-$(if($HealthData.SecurityStatus.InputValidation){'good'}else{'poor'})">$(if($HealthData.SecurityStatus.InputValidation){'✓ Present'}else{'✗ Missing'})</span>
                </div>
                <div class="progress-bar">
                    <div class="progress-fill" style="width: $($HealthData.SecurityStatus.OverallScore)%"></div>
                </div>
            </div>

            <!-- Copilot Health -->
            <div class="card">
                <h3>🤖 Copilot System Health</h3>
                <div class="metric">
                    <span class="metric-label">Overall Health:</span>
                    <span class="metric-value status-$(($HealthData.CopilotHealth.OverallHealth).ToLower())">$($HealthData.CopilotHealth.OverallHealth)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Configuration:</span>
                    <span class="metric-value">$($HealthData.CopilotHealth.ConfigurationStatus)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Workflows:</span>
                    <span class="metric-value">$($HealthData.CopilotHealth.WorkflowStatus)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Scripts:</span>
                    <span class="metric-value">$($HealthData.CopilotHealth.ScriptStatus)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Documentation:</span>
                    <span class="metric-value">$($HealthData.CopilotHealth.DocumentationStatus)</span>
                </div>
            </div>
"@

    # Add performance metrics if available
    if ($HealthData.PerformanceMetrics.Count -gt 0) {
        $Html += @"
            <!-- Performance Metrics -->
            <div class="card">
                <h3>📊 Performance Metrics</h3>
                <div class="metric">
                    <span class="metric-label">Module Load Time:</span>
                    <span class="metric-value">$($HealthData.PerformanceMetrics.ModuleLoadTime)s</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Average Complexity:</span>
                    <span class="metric-value">$($HealthData.PerformanceMetrics.AverageComplexity)</span>
                </div>
                <div class="metric">
                    <span class="metric-label">Largest Function:</span>
                    <span class="metric-value">$($HealthData.PerformanceMetrics.LargestFunction.Name) ($($HealthData.PerformanceMetrics.LargestFunction.LineCount) lines)</span>
                </div>
            </div>
"@
    } #end if

    $Html += @'
        </div>

        <!-- Issues Section -->
'@

    # Add issues if any exist
    $AllIssues = @()
    $AllIssues += $HealthData.SecurityStatus.SecurityIssues
    $AllIssues += $HealthData.CopilotHealth.Issues
    if ($HealthData.PerformanceMetrics.PerformanceIssues) {
        $AllIssues += $HealthData.PerformanceMetrics.PerformanceIssues
    }

    if ($AllIssues.Count -gt 0) {
        $Html += @'
        <div class="card">
            <h3>⚠️ Issues Found</h3>
            <div class="issues-list">
                <ul>
'@
        foreach ($Issue in $AllIssues) {
            $Html += "<li>$Issue</li>"
        }
        $Html += @'
                </ul>
            </div>
        </div>
'@
    } #end if

    $Html += @"

        <div class="footer">
            <p>Generated by EguibarIT Module Health Dashboard | $(Get-Date)</p>
            <p>Auto-refresh: $(if($RefreshInterval -gt 0){"Every $RefreshInterval seconds"}else{'Disabled'})</p>
        </div>
    </div>
</body>
</html>
"@

    return $Html
} #end function New-DashboardHtml
