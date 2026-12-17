function Invoke-CopilotMaster {
    <#
    .SYNOPSIS
        Master orchestrator for GitHub Copilot automation workflows in PowerShell module development.

    .DESCRIPTION
        This function serves as the central command center for all GitHub Copilot automation tools.
        It provides unified access to configuration validation, code review, documentation generation,
        health monitoring, and quality assurance workflows for the EguibarIT PowerShell module.

    .PARAMETER Workflow
        The specific automation workflow to execute.

    .PARAMETER ModulePath
        Path to the PowerShell module root directory.

    .PARAMETER Target
        Specific target for the workflow (file, directory, or function name).

    .PARAMETER OutputFormat
        Format for workflow output and reports.

    .PARAMETER GenerateReports
        Generate comprehensive HTML reports for all applicable workflows.

    .PARAMETER AutoFix
        Attempt to automatically fix issues where possible.

    .PARAMETER Parallel
        Execute compatible workflows in parallel for better performance.

    .PARAMETER ConfigFile
        Path to custom configuration file for workflow parameters.

    .EXAMPLE
        Invoke-CopilotMaster -Workflow 'FullSystemCheck'

        Performs a complete system health check including configuration validation,
        code review, documentation verification, and performance analysis.

    .EXAMPLE
        Invoke-CopilotMaster -Workflow 'CodeReview' -Target 'Public\Get-UserInfo.ps1' -AutoFix

        Performs AI-powered code review on a specific file with automatic issue fixing.

    .EXAMPLE
        Invoke-CopilotMaster -Workflow 'Documentation' -GenerateReports -OutputFormat 'HTML'

        Generates comprehensive documentation with HTML reports.

    .INPUTS
        [String] - Workflow type and target specifications

    .OUTPUTS
        [PSCustomObject] - Workflow execution results and comprehensive status information

    .NOTES
        Used Functions:
            Name                             ║ Module/Namespace
            ═════════════════════════════════╬══════════════════════════════
            Test-CopilotConfiguration        ║ EguibarIT.Scripts
            Test-CopilotIntegration          ║ EguibarIT.Scripts
            Invoke-AICodeReview              ║ EguibarIT.Scripts
            New-AIDocumentation              ║ EguibarIT.Scripts
            New-ModuleHealthDashboard        ║ EguibarIT.Scripts
            Invoke-CopilotWorkflow           ║ EguibarIT.Scripts
            Write-Verbose                    ║ Microsoft.PowerShell.Utility

    .NOTES
        Version:         1.0
        DateModified:    07/Jan/2025
        LastModifiedBy:  Vicente Rodriguez Eguibar
                        vicente@eguibar.com
                        Eguibar IT
                        http://www.eguibarit.com

    .LINK
        https://github.com/vreguibar/EguibarIT/blob/main/.github/scripts/Invoke-CopilotMaster.ps1

    .COMPONENT
        GitHub Copilot Automation

    .ROLE
        Developer

    .FUNCTIONALITY
        Workflow Orchestration
    #>

    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            Position = 0,
            HelpMessage = 'Automation workflow to execute'
        )]        [ValidateSet(
            'Complete', 'Quick', 'CodeReview', 'Security', 'Documentation'
        )]
        [String]$Workflow,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $true,
            Position = 1,
            HelpMessage = 'Path to PowerShell module root directory'
        )]
        [ValidateScript({
                if (-not (Test-Path -Path $_)) {
                    throw "Module path does not exist: $_"
                }
                return $true
            })]
        [String]$ModulePath = (Get-Location).Path,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $true,
            Position = 2,
            HelpMessage = 'Specific target for workflow execution'
        )]
        [String]$Target,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 3,
            HelpMessage = 'Output format for reports and results'
        )]
        [ValidateSet('Console', 'JSON', 'HTML', 'Markdown', 'All')]
        [String]$OutputFormat = 'Console',

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 4,
            HelpMessage = 'Generate comprehensive HTML reports'
        )]
        [Switch]$GenerateReports,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 5,
            HelpMessage = 'Attempt automatic fixes where possible'
        )]
        [Switch]$AutoFix,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 6,
            HelpMessage = 'Execute compatible workflows in parallel'
        )]
        [Switch]$Parallel,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 7,
            HelpMessage = 'Path to custom configuration file'
        )]
        [ValidateScript({
                if (-not (Test-Path -Path $_)) {
                    throw "Configuration file does not exist: $_"
                }
                return $true
            })]
        [String]$ConfigFile
    )

    Begin {
        Set-StrictMode -Version Latest

        Write-Verbose -Message "🚀 Initializing Copilot Master Orchestrator"
        Write-Verbose -Message "Workflow: $Workflow"
        Write-Verbose -Message "Module Path: $ModulePath"
        Write-Verbose -Message "Output Format: $OutputFormat"

        ##############################
        # Variables Definition

        [System.Collections.Generic.List[PSCustomObject]]$WorkflowResults = @()
        [Hashtable]$ExecutionMetrics = @{
            StartTime      = Get-Date
            TotalSteps     = 0
            CompletedSteps = 0
            FailedSteps    = 0
            SkippedSteps   = 0
        }

        # Workflow definitions - Simplified approach
        [Hashtable]$WorkflowDefinitions = @{
            Complete      = @{
                Description   = 'Complete system validation with all checks'
                Steps         = @('Configuration', 'Integration', 'CodeReview', 'Security', 'Documentation')
                Parallel      = $true
                RequiredTools = @(
                    'Test-CopilotConfiguration',
                    'Test-CopilotIntegration',
                    'Invoke-AICodeReview',
                    'New-AIDocumentation'
                )
            }
            Quick         = @{
                Description   = 'Fast validation of essential components only'
                Steps         = @('Configuration', 'Integration')
                Parallel      = $true
                RequiredTools = @('Test-CopilotConfiguration', 'Test-CopilotIntegration')
            }
            CodeReview    = @{
                Description   = 'AI-powered code analysis and recommendations'
                Steps         = @('CodeReview')
                Parallel      = $false
                RequiredTools = @('Invoke-AICodeReview')
            }
            Security      = @{
                Description   = 'Security-focused analysis and vulnerability detection'
                Steps         = @('Security')
                Parallel      = $false
                RequiredTools = @('Invoke-AICodeReview')
            }
            Documentation = @{
                Description   = 'Generate and validate comprehensive documentation'
                Steps         = @('Documentation')
                Parallel      = $false
                RequiredTools = @('New-AIDocumentation')
            }
        }

        # Load custom configuration if provided
        if ($ConfigFile) {
            try {
                $CustomConfig = Get-Content -Path $ConfigFile -Raw | ConvertFrom-Json
                Write-Verbose -Message "Loaded custom configuration from: $ConfigFile"
            } catch {
                Write-Warning -Message "Failed to load configuration file: $($_.Exception.Message)"
                $CustomConfig = @{}
            } #end try-catch
        } else {
            $CustomConfig = @{}
        } #end if

        # Validate required tools availability
        $CurrentWorkflow = $WorkflowDefinitions[$Workflow]
        $ExecutionMetrics.TotalSteps = $CurrentWorkflow.Steps.Count

    } #end Begin

    Process {
        try {
            Write-Information ">> Executing Workflow: $Workflow" -InformationAction Continue
            Write-Verbose "Description: $($CurrentWorkflow.Description)"
            Write-Verbose "Steps: $($CurrentWorkflow.Steps.Count)"
            Write-Information "" -InformationAction Continue

            if ($PSCmdlet.ShouldProcess("$Workflow workflow", 'Execute automation workflow')) {

                # Execute workflow steps
                if ($Parallel -and $CurrentWorkflow.Parallel) {
                    $WorkflowResults = Invoke-ParallelWorkflow `
                        -WorkflowSteps $CurrentWorkflow.Steps `
                        -ModulePath $ModulePath `
                        -Target $Target `
                        -CustomConfig $CustomConfig
                } else {
                    $WorkflowResults = Invoke-SequentialWorkflow `
                        -WorkflowSteps $CurrentWorkflow.Steps `
                        -ModulePath $ModulePath `
                        -Target $Target `
                        -CustomConfig $CustomConfig
                } #end if

                # Generate consolidated results
                $ConsolidatedResults = New-ConsolidatedResults `
                    -WorkflowResults $WorkflowResults `
                    -Workflow $Workflow `
                    -ExecutionMetrics $ExecutionMetrics                # Generate reports if requested
                if ($GenerateReports) {
                    $ReportResults = New-WorkflowReport `
                        -Results $ConsolidatedResults `
                        -OutputFormat $OutputFormat `
                        -ModulePath $ModulePath
                    $ConsolidatedResults.Reports = $ReportResults
                } #end if

                # Display results based on output format
                Show-WorkflowResult -Results $ConsolidatedResults -OutputFormat $OutputFormat

            } #end if ShouldProcess

        } catch {
            Write-Error -Message "Workflow execution failed: $($_.Exception.Message)"
            $ExecutionMetrics.FailedSteps++
            throw
        } #end try-catch

    } #end Process

    End {
        $ExecutionMetrics.EndTime = Get-Date
        $ExecutionMetrics.TotalDuration = $ExecutionMetrics.EndTime - $ExecutionMetrics.StartTime

        Write-Verbose -Message "🏁 Workflow execution completed"
        Write-Verbose -Message "Total Duration: $($ExecutionMetrics.TotalDuration.TotalSeconds) seconds"
        Write-Verbose -Message "Completed Steps: $($ExecutionMetrics.CompletedSteps)/$($ExecutionMetrics.TotalSteps)"

        # Return final results
        return $ConsolidatedResults

    } #end End
} #end function Invoke-CopilotMaster

#region Workflow Execution Functions

function Invoke-SequentialWorkflow {
    [CmdletBinding()]
    [OutputType([System.Collections.Generic.List[PSCustomObject]])]
    param (
        [Parameter(Mandatory = $true)]
        [String[]]$WorkflowSteps,

        [Parameter(Mandatory = $true)]
        [String]$ModulePath,

        [Parameter(Mandatory = $false)]
        [String]$Target,

        [Parameter(Mandatory = $false)]
        [Hashtable]$CustomConfig
    )

    [System.Collections.Generic.List[PSCustomObject]]$Results = @()
    [Int32]$StepCounter = 0

    foreach ($Step in $WorkflowSteps) {
        $StepCounter++
        Write-Progress -Activity "Executing Workflow" `
            -Status "Step $StepCounter/$($WorkflowSteps.Count): $Step" `
            -PercentComplete (($StepCounter / $WorkflowSteps.Count) * 100)

        try {
            Write-Information "  Step $StepCounter`: $Step" -InformationAction Continue

            $StepResult = Invoke-WorkflowStep -Step $Step -ModulePath $ModulePath -Target $Target -CustomConfig $CustomConfig
            $Results.Add($StepResult)

            $Script:ExecutionMetrics.CompletedSteps++
            Write-Information "    ✅ Completed" -InformationAction Continue

        } catch {
            Write-Error "    ❌ Failed: $($_.Exception.Message)"
            $StepResult = [PSCustomObject]@{
                Step     = $Step
                Status   = 'Failed'
                Error    = $_.Exception.Message
                Duration = 0
            }
            $Results.Add($StepResult)
            $Script:ExecutionMetrics.FailedSteps++
        } #end try-catch

    } #end foreach

    Write-Progress -Activity "Executing Workflow" -Completed
    return $Results

} #end function Invoke-SequentialWorkflow

function Invoke-ParallelWorkflow {
    [CmdletBinding()]
    [OutputType([System.Collections.Generic.List[PSCustomObject]])]
    param (
        [Parameter(Mandatory = $true)]
        [String[]]$WorkflowSteps,

        [Parameter(Mandatory = $true)]
        [String]$ModulePath,

        [Parameter(Mandatory = $false)]
        [String]$Target,

        [Parameter(Mandatory = $false)]
        [Hashtable]$CustomConfig    )

    Write-Information "  🚀 Executing $($WorkflowSteps.Count) steps in parallel" -InformationAction Continue

    $Jobs = @()
    foreach ($Step in $WorkflowSteps) {
        $Job = Start-Job -ScriptBlock {
            param($StepName, $ModPath, $StepTarget, $Config)

            try {
                # Import the step execution function
                . "$using:PSScriptRoot\Invoke-WorkflowStep.ps1"
                return Invoke-WorkflowStep -Step $StepName -ModulePath $ModPath -Target $StepTarget -CustomConfig $Config
            } catch {
                return [PSCustomObject]@{
                    Step     = $StepName
                    Status   = 'Failed'
                    Error    = $_.Exception.Message
                    Duration = 0
                }
            }
        } -ArgumentList $Step, $ModulePath, $Target, $CustomConfig

        $Jobs += $Job
        Write-Verbose -Message "Started job for step: $Step"
    } #end foreach

    # Wait for all jobs to complete with progress indication
    $Completed = 0
    do {
        Start-Sleep -Seconds 1
        $CompletedJobs = $Jobs | Where-Object State -EQ 'Completed'
        $FailedJobs = $Jobs | Where-Object State -EQ 'Failed'
        $NewCompleted = $CompletedJobs.Count + $FailedJobs.Count

        if ($NewCompleted -gt $Completed) {
            $Completed = $NewCompleted
            Write-Progress -Activity "Parallel Workflow Execution" `
                -Status "$Completed/$($Jobs.Count) steps completed" `
                -PercentComplete (($Completed / $Jobs.Count) * 100)
        }
    } while ($Completed -lt $Jobs.Count)

    Write-Progress -Activity "Parallel Workflow Execution" -Completed

    # Collect results
    [System.Collections.Generic.List[PSCustomObject]]$Results = @()
    foreach ($Job in $Jobs) {
        try {
            $Result = Receive-Job -Job $Job -ErrorAction Stop
            $Results.Add($Result)

            if ($Result.Status -eq 'Completed') {
                $Script:ExecutionMetrics.CompletedSteps++
                Write-Information "    ✅ $($Result.Step): Completed" -InformationAction Continue
            } else {
                $Script:ExecutionMetrics.FailedSteps++
                Write-Error "    ❌ $($Result.Step): Failed"
            }
        } catch {
            $Script:ExecutionMetrics.FailedSteps++
            Write-Error "    ❌ Job failed: $($_.Exception.Message)"
        } finally {
            Remove-Job -Job $Job -Force
        }
    } #end foreach

    return $Results

} #end function Invoke-ParallelWorkflow

function Invoke-WorkflowStep {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$Step,

        [Parameter(Mandatory = $true)]
        [String]$ModulePath,

        [Parameter(Mandatory = $false)]
        [String]$Target,

        [Parameter(Mandatory = $false)]
        [Hashtable]$CustomConfig
    )

    $StartTime = Get-Date
    $StepResult = [PSCustomObject]@{
        Step      = $Step
        Status    = 'Unknown'
        Results   = $null
        Duration  = 0
        Timestamp = $StartTime
    }

    try {
        switch ($Step) {
            'Configuration' {
                $StepResult.Results = Test-CopilotConfiguration -ModulePath $ModulePath -GenerateReport
                $StepResult.Status = 'Completed'
            }
            'Integration' {
                $StepResult.Results = Test-CopilotIntegration -TestType 'Complete' -GenerateReport
                $StepResult.Status = 'Completed'
            }
            'CodeReview' {
                $ReviewType = if ($Step -eq 'Security') { 'Security' } else { 'Complete' }
                $FilePath = if ($Target) { Join-Path $ModulePath $Target } else { $ModulePath }
                $StepResult.Results = Invoke-AICodeReview `
                    -FilePath $FilePath `
                    -ReviewType $ReviewType `
                    -GenerateReport:$GenerateReports `
                    -FixableIssues:$AutoFix
                $StepResult.Status = 'Completed'
            }
            'Security' {
                $FilePath = if ($Target) { Join-Path $ModulePath $Target } else { $ModulePath }
                $StepResult.Results = Invoke-AICodeReview `
                    -FilePath $FilePath `
                    -ReviewType 'Security' `
                    -GenerateReport:$GenerateReports
                $StepResult.Status = 'Completed'
            }
            'Documentation' {
                $StepResult.Results = New-AIDocumentation -ModulePath $ModulePath -DocumentationType 'Complete' -GenerateExamples
                $StepResult.Status = 'Completed'
            }
            'HealthCheck' {
                $StepResult.Results = New-ModuleHealthDashboard -ModulePath $ModulePath -IncludeMetrics
                $StepResult.Status = 'Completed'
            }
            'Performance' {
                $StepResult.Results = Invoke-CopilotWorkflow -WorkflowType 'AnalyzePerformance' -ModulePath $ModulePath
                $StepResult.Status = 'Completed'
            }
            'Testing' {
                $StepResult.Results = Invoke-CopilotWorkflow -WorkflowType 'GenerateTests' -ModulePath $ModulePath
                $StepResult.Status = 'Completed'
            }
            default {
                throw "Unknown workflow step: $Step"
            }
        } #end switch

    } catch {
        $StepResult.Status = 'Failed'
        $StepResult.Error = $_.Exception.Message
        Write-Verbose -Message "Step $Step failed: $($_.Exception.Message)"
    } #end try-catch

    $StepResult.Duration = ((Get-Date) - $StartTime).TotalSeconds
    return $StepResult

} #end function Invoke-WorkflowStep

#endregion Workflow Execution Functions

#region Results Processing Functions

function New-ConsolidatedResult {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $true)]
        [System.Collections.Generic.List[PSCustomObject]]$WorkflowResults,

        [Parameter(Mandatory = $true)]
        [String]$Workflow,

        [Parameter(Mandatory = $true)]
        [Hashtable]$ExecutionMetrics
    )

    # Calculate overall metrics
    $SuccessfulSteps = ($WorkflowResults | Where-Object Status -EQ 'Completed').Count
    $FailedSteps = ($WorkflowResults | Where-Object Status -EQ 'Failed').Count
    # Aggregate key metrics from individual steps
    $SuccessRate = if ($WorkflowResults.Count -gt 0) { 
        ($SuccessfulSteps / $WorkflowResults.Count) * 100 
    } else { 0 }
    $AggregatedMetrics = @{
        TotalIssues         = 0
        CriticalIssues      = 0
        SecurityIssues      = 0
        PerformanceIssues   = 0
        DocumentationIssues = 0
        OverallScore        = 0
        ScoreCount          = 0
    }

    foreach ($Result in $WorkflowResults) {
        if ($Result.Results -and $Result.Results.PSObject.Properties.Name -contains 'TotalIssues') {
            $AggregatedMetrics.TotalIssues += $Result.Results.TotalIssues
            $AggregatedMetrics.CriticalIssues += $Result.Results.CriticalIssues
        }

        if ($Result.Results -and $Result.Results.PSObject.Properties.Name -contains 'OverallScore') {
            $AggregatedMetrics.OverallScore += $Result.Results.OverallScore
            $AggregatedMetrics.ScoreCount++
        }
    } #end foreach

    # Calculate average score
    $AverageScore = if ($AggregatedMetrics.ScoreCount -gt 0) {
        $AggregatedMetrics.OverallScore / $AggregatedMetrics.ScoreCount
    } else { 0 }    # Generate overall recommendations
    $Recommendations = Get-ConsolidatedRecommendation -Results $WorkflowResults -Metrics $AggregatedMetrics
    if ($PSCmdlet.ShouldProcess("Consolidated Result for $Workflow", 'Create consolidated result object')) {
        return [PSCustomObject]@{
            Workflow          = $Workflow
            ExecutionTime     = $ExecutionMetrics.EndTime
            Duration          = $ExecutionMetrics.TotalDuration
            SuccessRate       = [Math]::Round($SuccessRate, 2)
            StepsCompleted    = $SuccessfulSteps
            StepsFailed       = $FailedSteps
            TotalSteps        = $WorkflowResults.Count
            OverallScore      = [Math]::Round($AverageScore, 2)
            AggregatedMetrics = $AggregatedMetrics
            Recommendations   = $Recommendations
            StepResults       = $WorkflowResults
            Summary           = Get-WorkflowSummary `
                -SuccessRate $SuccessRate `
                -AverageScore $AverageScore `
                -TotalIssues $AggregatedMetrics.TotalIssues
        }
    } #end if ShouldProcess
} #end function New-ConsolidatedResult

function Get-ConsolidatedRecommendation {
    [CmdletBinding()]
    [OutputType([String[]])]
    param (
        [Parameter(Mandatory = $true)]
        [System.Collections.Generic.List[PSCustomObject]]$Results,

        [Parameter(Mandatory = $true)]
        [Hashtable]$Metrics
    )

    [System.Collections.Generic.List[String]]$Recommendations = @()

    if ($Metrics.CriticalIssues -gt 0) {
        $Recommendations.Add("🚨 CRITICAL: Address $($Metrics.CriticalIssues) critical issues immediately")
    }

    if ($Metrics.TotalIssues -gt 50) {
        $Recommendations.Add("📊 HIGH VOLUME: $($Metrics.TotalIssues) total issues detected - consider phased resolution")
    }

    $FailedSteps = $Results | Where-Object Status -EQ 'Failed'
    if ($FailedSteps.Count -gt 0) {
        $Recommendations.Add("🔧 FAILURES: $($FailedSteps.Count) workflow steps failed - check error details")
    }

    if ($Metrics.ScoreCount -gt 0) {
        $AverageScore = $Metrics.OverallScore / $Metrics.ScoreCount
        if ($AverageScore -lt 70) {
            $Recommendations.Add("📈 IMPROVEMENT: Overall quality score is $([Math]::Round($AverageScore, 1))% - target 80%+")
        }
    }

    if ($Recommendations.Count -eq 0) {
        $Recommendations.Add("✅ EXCELLENT: All workflows completed successfully with high quality scores!")
    }

    return $Recommendations.ToArray()

} #end function Get-ConsolidatedRecommendation

function Get-WorkflowSummary {
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Mandatory = $true)]
        [Double]$SuccessRate,

        [Parameter(Mandatory = $true)]
        [Double]$AverageScore,

        [Parameter(Mandatory = $true)]
        [Int32]$TotalIssues
    )

    $HealthStatus = switch ($true) {
        { $SuccessRate -eq 100 -and $AverageScore -ge 90 -and $TotalIssues -eq 0 } { "🌟 EXCELLENT" }
        { $SuccessRate -ge 90 -and $AverageScore -ge 80 -and $TotalIssues -le 5 } { "✅ GOOD" }
        { $SuccessRate -ge 80 -and $AverageScore -ge 70 -and $TotalIssues -le 15 } { "⚠️ FAIR" }
        { $SuccessRate -ge 60 -and $AverageScore -ge 60 -and $TotalIssues -le 30 } { "🔶 POOR" }
        default { "🚨 CRITICAL" }
    }

    return "$HealthStatus - Success: $SuccessRate%, Score: $([Math]::Round($AverageScore, 1))%, Issues: $TotalIssues"

} #end function Get-WorkflowSummary

function Show-WorkflowResult {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [PSCustomObject]$Results,

        [Parameter(Mandatory = $true)]
        [String]$OutputFormat
    )

    switch ($OutputFormat) {
        'Console' {
            Write-Host "`n🎯 Workflow Results: $($Results.Workflow)" -ForegroundColor Cyan
            Write-Host "=" * 50 -ForegroundColor Cyan
            Write-Host "Status: $($Results.Summary)" -ForegroundColor White
            Write-Host "Duration: $($Results.Duration.TotalSeconds) seconds" -ForegroundColor Gray
            Write-Host "Success Rate: $($Results.SuccessRate)%" `
                -ForegroundColor $(if ($Results.SuccessRate -ge 80) { 'Green' } else { 'Yellow' })
            Write-Host "Overall Score: $($Results.OverallScore)%" `
                -ForegroundColor $(if ($Results.OverallScore -ge 80) { 'Green' } else { 'Yellow' })

            if ($Results.Recommendations.Count -gt 0) {
                Write-Host "`n📋 Recommendations:" -ForegroundColor Magenta
                foreach ($Rec in $Results.Recommendations) {
                    Write-Host "  $Rec" -ForegroundColor White
                }
            }

            Write-Host "`n📊 Step Details:" -ForegroundColor Yellow
            foreach ($Step in $Results.StepResults) {
                $StatusColor = if ($Step.Status -eq 'Completed') { 'Green' } else { 'Red' }
                $Duration = [Math]::Round($Step.Duration, 2)
                Write-Host "  [$($Step.Status)] $($Step.Step) ($($Duration)s)" -ForegroundColor $StatusColor
            }
        }
        'JSON' {
            $Results | ConvertTo-Json -Depth 10
        }
        'HTML' {
            # HTML output would be handled by report generation
            Write-Host "HTML output available in generated reports" -ForegroundColor Green
        }
        'Markdown' {
            $Markdown = @"
# Workflow Results: $($Results.Workflow)

**Status:** $($Results.Summary)
**Duration:** $($Results.Duration.TotalSeconds) seconds
**Success Rate:** $($Results.SuccessRate)%
**Overall Score:** $($Results.OverallScore)%

## Recommendations
$(($Results.Recommendations | ForEach-Object { "- $_" }) -join "`n")

## Step Details
| Step | Status | Duration |
|------|--------|----------|
$(($Results.StepResults | ForEach-Object { "| $($_.Step) | $($_.Status) | $([Math]::Round($_.Duration, 2))s |" }) -join "`n")
"@
            Write-Output $Markdown
        }        'All' {
            Show-WorkflowResult -Results $Results -OutputFormat 'Console'
            Write-Host "`n" + "=" * 50
            Write-Host "JSON Output:" -ForegroundColor Cyan
            Show-WorkflowResult -Results $Results -OutputFormat 'JSON'
        }
    } #end switch

} #end function Show-WorkflowResult

function New-WorkflowReport {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([PSCustomObject])]
    param (        [Parameter(Mandatory = $true)]
        [PSCustomObject]$Results,

        [Parameter(Mandatory = $true)]
        [String]$OutputFormat,

        [Parameter(Mandatory = $true)]
        [String]$ModulePath
    )

    if ($PSCmdlet.ShouldProcess("Workflow Report for $($Results.Workflow)", 'Generate workflow report')) {
        $ReportResults = [PSCustomObject]@{
            GeneratedReports = @()
            ReportDirectory  = Join-Path $ModulePath "Reports"
            Timestamp        = Get-Date -Format "yyyyMMdd_HHmmss"
        }

        try {
            # Ensure reports directory exists
            if (-not (Test-Path $ReportResults.ReportDirectory)) {
                New-Item -Path $ReportResults.ReportDirectory -ItemType Directory -Force | Out-Null
            }

            # Generate master workflow report
            $MasterReportPath = Join-Path $ReportResults.ReportDirectory `
                "WorkflowReport_$($Results.Workflow)_$($ReportResults.Timestamp).html"
            $MasterReport = New-MasterWorkflowReport -Results $Results -OutputPath $MasterReportPath
            $ReportResults.GeneratedReports += $MasterReport

            Write-Information "📄 Generated master workflow report: $MasterReportPath" -InformationAction Continue
            return $ReportResults

        } catch {
            Write-Warning -Message "Failed to generate workflow reports: $($_.Exception.Message)"
            return $ReportResults
        }
    } #end if ShouldProcess

} #end function New-WorkflowReport

function New-MasterWorkflowReport {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([String])]
    param (
        [Parameter(Mandatory = $true)]
        [PSCustomObject]$Results,

        [Parameter(Mandatory = $true)]
        [String]$OutputPath    )

    if ($PSCmdlet.ShouldProcess($OutputPath, 'Generate master workflow report')) {
        $HTMLContent = @"
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Copilot Master Workflow Report</title>
    <style>
        body { 
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
            margin: 0; padding: 20px; background-color: #f5f7fa; 
        }
        .container { 
            max-width: 1200px; margin: 0 auto; background: white; 
            padding: 30px; border-radius: 12px; box-shadow: 0 4px 20px rgba(0,0,0,0.1); 
        }
        h1 { color: #2c3e50; border-bottom: 4px solid #3498db; padding-bottom: 15px; margin-bottom: 30px; }
        .header-info { 
            display: grid; 
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); 
            gap: 20px; margin-bottom: 30px; 
        }
        .info-card { 
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); 
            color: white; padding: 20px; border-radius: 10px; text-align: center; 
        }
        .info-value { font-size: 2em; font-weight: bold; margin-bottom: 5px; }
        .info-label { font-size: 0.9em; opacity: 0.9; }
        .status-excellent { background: linear-gradient(135deg, #11998e 0%, #38ef7d 100%); }
        .status-good { background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); }
        .status-fair { background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%); }
        .status-poor { background: linear-gradient(135deg, #ff9a9e 0%, #fecfef 100%); color: #333; }
        .status-critical { background: linear-gradient(135deg, #ff416c 0%, #ff4b2b 100%); }
        .recommendations { 
            background: #e8f4fd; border-left: 5px solid #3498db; 
            padding: 20px; margin: 20px 0; border-radius: 5px; 
        }
        .step-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr)); gap: 20px; margin: 30px 0; }
        .step-card { background: #f8f9fa; border: 1px solid #dee2e6; border-radius: 8px; padding: 15px; }
        .step-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 10px; }
        .step-title { font-weight: bold; color: #2c3e50; }
        .step-status { padding: 5px 12px; border-radius: 20px; font-size: 0.8em; font-weight: bold; }
        .status-completed { background-color: #d4edda; color: #155724; }
        .status-failed { background-color: #f8d7da; color: #721c24; }
        .duration { color: #6c757d; font-size: 0.9em; }
        .timestamp { color: #7f8c8d; font-size: 0.9em; text-align: right; margin-top: 30px; }
        .metric-section { background: #f8f9fa; padding: 20px; border-radius: 8px; margin: 20px 0; }
        .progress-bar { background-color: #e9ecef; border-radius: 10px; overflow: hidden; height: 20px; margin: 10px 0; }
        .progress-fill { height: 100%; transition: width 0.3s ease; }
        .progress-excellent { background: linear-gradient(90deg, #11998e, #38ef7d); }
        .progress-good { background: linear-gradient(90deg, #667eea, #764ba2); }
        .progress-fair { background: linear-gradient(90deg, #f093fb, #f5576c); }
        .progress-poor { background: linear-gradient(90deg, #ff9a9e, #fecfef); }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Copilot Master Workflow Report</h1>

        <div class="header-info">
            <div class="info-card status-$(($Results.Summary -split ' ')[0].ToLower() -replace '🌟|✅|⚠️|🔶|🚨', '')">
                <div class="info-value">$($Results.Workflow)</div>
                <div class="info-label">Workflow Type</div>
            </div>
            <div class="info-card">
                <div class="info-value">$($Results.SuccessRate)%</div>
                <div class="info-label">Success Rate</div>
            </div>
            <div class="info-card">
                <div class="info-value">$($Results.OverallScore)%</div>
                <div class="info-label">Quality Score</div>
            </div>
            <div class="info-card">
                <div class="info-value">$([Math]::Round($Results.Duration.TotalSeconds, 1))s</div>
                <div class="info-label">Duration</div>
            </div>
        </div>

        <div class="metric-section">
            <h3>📊 Performance Metrics</h3>
            <div>
                <strong>Success Rate Progress:</strong>
                <div class="progress-bar">
                    <div class="progress-fill progress-$(if($Results.SuccessRate -ge 90){'excellent'}elseif($Results.SuccessRate -ge 75){'good'}elseif($Results.SuccessRate -ge 60){'fair'}else{'poor'})" style="width: $($Results.SuccessRate)%"></div>
                </div>
                $($Results.StepsCompleted) of $($Results.TotalSteps) steps completed successfully
            </div>
            <div style="margin-top: 15px;">
                <strong>Quality Score Progress:</strong>
                <div class="progress-bar">
                    <div class="progress-fill progress-$(if($Results.OverallScore -ge 85){'excellent'}elseif($Results.OverallScore -ge 70){'good'}elseif($Results.OverallScore -ge 55){'fair'}else{'poor'})" style="width: $($Results.OverallScore)%"></div>
                </div>
                Overall quality assessment: $($Results.OverallScore)%
            </div>
        </div>

        $(if ($Results.Recommendations.Count -gt 0) {
            "<div class='recommendations'>"
            "<h3>💡 Recommendations</h3>"
            foreach ($Rec in $Results.Recommendations) {
                "<p>$Rec</p>"
            }
            "</div>"
        })

        <h3>🔧 Workflow Steps</h3>
        <div class="step-grid">
            $(foreach ($Step in $Results.StepResults) {
                "<div class='step-card'>"
                "<div class='step-header'>"
                "<span class='step-title'>$($Step.Step)</span>"
                "<span class='step-status status-$($Step.Status.ToLower())'>$($Step.Status)</span>"
                "</div>"
                "<div class='duration'>Duration: $([Math]::Round($Step.Duration, 2)) seconds</div>"
                if ($Step.Error) {
                    "<div style='color: #dc3545; margin-top: 10px; font-size: 0.9em;'>Error: $($Step.Error)</div>"
                }
                "</div>"
            })
        </div>

        <div class="timestamp">
            Generated: $($Results.ExecutionTime) | EguibarIT Copilot Master v1.0
        </div>
    </div>
</body>
</html>
"@

        try {
            Set-Content -Path $OutputPath -Value $HTMLContent -Encoding UTF8
            return $OutputPath
        } catch {
            Write-Error -Message "Failed to generate master workflow report: $($_.Exception.Message)"
            return $null
        }
    } #end if ShouldProcess

} #end function New-MasterWorkflowReport

#endregion Results Processing Functions

# Export the main function
if ($null -ne $ExecutionContext.SessionState.Module) {
    Export-ModuleMember -Function Invoke-CopilotMaster
} #end if
