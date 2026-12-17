function Invoke-AICodeReview {
    <#
    .SYNOPSIS
        AI-powered code review assistant for PowerShell functions following EguibarIT standards.

    .DESCRIPTION
        This function performs comprehensive code analysis using AI-driven patterns to identify
        potential issues, improvements, and adherence to coding standards. It provides detailed
        feedback and actionable recommendations for PowerShell functions.

    .PARAMETER FilePath
        Path to the PowerShell file to review. Can be a single file or directory.

    .PARAMETER ReviewType
        Type of review to perform.

    .PARAMETER OutputFormat
        Format for the review output.

    .PARAMETER IncludeMetrics
        Include detailed metrics and scoring in the review.

    .PARAMETER GenerateReport
        Generate a comprehensive HTML report of the review.

    .PARAMETER FixableIssues
        Attempt to auto-fix common issues that can be safely corrected.

    .EXAMPLE
        Invoke-AICodeReview -FilePath 'C:\Module\Public\Get-UserInfo.ps1' -ReviewType 'Complete'

        Performs a complete code review of the specified PowerShell function.

    .EXAMPLE
        Invoke-AICodeReview -FilePath 'C:\Module\Public\' -ReviewType 'Security' -GenerateReport

        Reviews all PowerShell files in the directory for security issues and generates an HTML report.

    .INPUTS
        [String] - File path or directory path

    .OUTPUTS
        [PSCustomObject] - Review results with recommendations and metrics

    .NOTES
        Used Functions:
            Name                             ║ Module/Namespace
            ═════════════════════════════════╬══════════════════════════════
            Get-Content                      ║ Microsoft.PowerShell.Management
            Test-Path                        ║ Microsoft.PowerShell.Management
            Write-Verbose                    ║ Microsoft.PowerShell.Utility
            Select-String                    ║ Microsoft.PowerShell.Utility

    .NOTES
        Version:         1.0
        DateModified:    07/Jan/2025
        LastModifiedBy:  Vicente Rodriguez Eguibar
                        vicente@eguibar.com
                        Eguibar IT
                        http://www.eguibarit.com

    .LINK
        https://github.com/vreguibar/EguibarIT/blob/main/.github/scripts/Invoke-AICodeReview.ps1

    .COMPONENT
        GitHub Copilot Automation

    .ROLE
        Developer

    .FUNCTIONALITY
        Code Quality Assurance
    #>

    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            Position = 0,
            HelpMessage = 'Path to PowerShell file or directory to review'
        )]
        [ValidateScript({
                if (-not (Test-Path -Path $_)) {
                    throw "Path does not exist: $_"
                }
                return $true
            })]
        [String]$FilePath,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 1,
            HelpMessage = 'Type of code review to perform'
        )]
        [ValidateSet('Complete', 'Security', 'Performance', 'Style', 'Documentation', 'Testing')]
        [String]$ReviewType = 'Complete',

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 2,
            HelpMessage = 'Output format for review results'
        )]
        [ValidateSet('Console', 'JSON', 'HTML', 'Markdown')]
        [String]$OutputFormat = 'Console',

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 3,
            HelpMessage = 'Include detailed metrics and scoring'
        )]
        [Switch]$IncludeMetrics,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 4,
            HelpMessage = 'Generate comprehensive HTML report'
        )]
        [Switch]$GenerateReport,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 5,
            HelpMessage = 'Attempt to auto-fix common issues'
        )]
        [Switch]$FixableIssues
    )

    begin {
        Set-StrictMode -Version Latest

        Write-Verbose -Message 'Starting AI-powered code review process'
        Write-Verbose -Message "Review Type: $ReviewType"
        Write-Verbose -Message "Output Format: $OutputFormat"

        ##############################
        # Variables Definition

        [System.Collections.Generic.List[PSCustomObject]]$ReviewResults = @()
        [System.Collections.Generic.List[String]]$ProcessedFiles = @()
        [Int32]$TotalIssues = 0
        [Int32]$CriticalIssues = 0
        [Int32]$FixedIssues = 0

        # Review patterns and weights
        [Hashtable]$ReviewPatterns = @{
            Security      = @{                'Hardcoded_Credentials' = @{
                    Pattern  = 'password\s*=\s*["\''`"].*["\''`"]|credential\s*=\s*["\''`"].*["\''`"]'
                    Severity = 'Critical'
                    Message  = 'Potential hardcoded credentials detected'
                    Weight   = 10
                }
                'Invoke_Expression'                              = @{
                    Pattern  = 'Invoke-Expression|iex\s+'
                    Severity = 'High'
                    Message  = 'Invoke-Expression usage detected - security risk'
                    Weight   = 8
                }
                'SQL_Injection_Risk'                             = @{
                    Pattern  = '\$.*\+.*["''].*SELECT|INSERT|UPDATE|DELETE.*["'']'
                    Severity = 'High'
                    Message  = 'Potential SQL injection vulnerability'
                    Weight   = 9
                }
                'Unsafe_Deserialization'                         = @{
                    Pattern  = 'ConvertFrom-Json.*-InputObject\s*\$'
                    Severity = 'Medium'
                    Message  = 'Potentially unsafe JSON deserialization'
                    Weight   = 6
                }
            }
            Performance   = @{
                'Client_Side_Filtering' = @{
                    Pattern  = 'Get-AD\w+.*\|\s*Where-Object'
                    Severity = 'Medium'
                    Message  = 'Client-side filtering detected - use LDAP filters instead'
                    Weight   = 6
                }
                'Missing_Pagination'    = @{
                    Pattern  = 'Get-AD\w+.*-Filter.*\*'
                    Severity = 'Medium'
                    Message  = 'Potential large result set without pagination'
                    Weight   = 5
                }
                'Inefficient_Loops'     = @{
                    Pattern  = 'foreach.*Get-AD\w+'
                    Severity = 'Medium'
                    Message  = 'Potentially inefficient loop with AD queries'
                    Weight   = 6
                }
                'Missing_ErrorAction'   = @{
                    Pattern  = 'Get-AD\w+(?!.*-ErrorAction)'
                    Severity = 'Low'
                    Message  = 'Missing ErrorAction parameter for AD cmdlets'
                    Weight   = 3
                }
            }
            Style         = @{
                'Missing_Block_Comments' = @{
                    Pattern  = '}\s*$(?!.*#end)'
                    Severity = 'Low'
                    Message  = 'Missing block ending comment'
                    Weight   = 2
                }
                'Inconsistent_Bracing'   = @{
                    Pattern  = '^\s*{'
                    Severity = 'Low'
                    Message  = 'Opening brace should be on same line'
                    Weight   = 1
                }
                'Long_Lines'             = @{
                    Pattern  = '^.{121,}'
                    Severity = 'Low'
                    Message  = 'Line exceeds 120 characters'
                    Weight   = 1
                }
                'Missing_Type_Hints'     = @{
                    Pattern  = '\$\w+(?!\s*=.*\[)'
                    Severity = 'Low'
                    Message  = 'Consider adding type hints for variables'
                    Weight   = 2
                }
            }
            Documentation = @{
                'Missing_Synopsis'        = @{
                    Pattern  = '\.SYNOPSIS\s*$'
                    Severity = 'Medium'
                    Message  = 'Empty or missing synopsis'
                    Weight   = 4
                }
                'Missing_Examples'        = @{
                    Pattern  = 'function\s+\w+(?!.*\.EXAMPLE)'
                    Severity = 'Medium'
                    Message  = 'Function missing examples'
                    Weight   = 4
                }
                'Missing_Parameters_Help' = @{
                    Pattern  = '\[Parameter\((?!.*HelpMessage)'
                    Severity = 'Low'
                    Message  = 'Parameter missing HelpMessage'
                    Weight   = 2
                }
                'Outdated_Version_Info'   = @{
                    Pattern  = 'Version:\s*0\.|DateModified:\s*\d{1,2}/\w{3}/202[0-3]'
                    Severity = 'Low'
                    Message  = 'Version information may be outdated'
                    Weight   = 1
                }
            }
            Testing       = @{
                'Missing_Test_File'      = @{
                    Pattern  = 'function\s+([A-Za-z0-9-]+)'
                    Severity = 'Medium'
                    Message  = 'Function may be missing corresponding test file'
                    Weight   = 5
                }
                'No_ShouldProcess_Tests' = @{
                    Pattern  = 'ShouldProcess\s*=\s*\$true'
                    Severity = 'Low'
                    Message  = 'ShouldProcess functions should have WhatIf tests'
                    Weight   = 3
                }
                'Missing_Error_Tests'    = @{
                    Pattern  = 'try\s*{.*catch'
                    Severity = 'Low'
                    Message  = 'Error handling should have corresponding tests'
                    Weight   = 3
                }
            }
        }

    } #end Begin

    process {
        try {
            Write-Verbose -Message "Processing path: $FilePath"

            # Get files to review
            if (Test-Path -Path $FilePath -PathType Container) {
                $FilesToReview = Get-ChildItem -Path $FilePath -Filter '*.ps1' -Recurse -File
                Write-Verbose -Message "Found $($FilesToReview.Count) PowerShell files to review"
            } else {
                $FilesToReview = @(Get-Item -Path $FilePath)
                Write-Verbose -Message "Reviewing single file: $FilePath"
            } #end if

            # Process each file
            foreach ($File in $FilesToReview) {
                Write-Verbose -Message "Reviewing file: $($File.Name)"

                if ($PSCmdlet.ShouldProcess($File.FullName, 'Perform AI code review')) {

                    $FileReview = Invoke-FileReview -File $File -ReviewType $ReviewType -Patterns $ReviewPatterns
                    $ReviewResults.Add($FileReview)
                    $ProcessedFiles.Add($File.FullName)

                    # Update counters
                    $TotalIssues += $FileReview.Issues.Count
                    $CriticalIssues += ($FileReview.Issues | Where-Object Severity -EQ 'Critical').Count

                    # Attempt fixes if requested
                    if ($FixableIssues -and $FileReview.FixableIssues.Count -gt 0) {
                        $FixResult = Invoke-AutoFix -File $File -Issues $FileReview.FixableIssues
                        $FixedIssues += $FixResult.FixedCount
                        Write-Verbose -Message "Fixed $($FixResult.FixedCount) issues in $($File.Name)"
                    } #end if

                } #end if ShouldProcess

            } #end foreach

        } catch {
            Write-Error -Message "Error during code review: $($_.Exception.Message)"
            throw
        } #end try-catch

    } #end Process

    end {
        Write-Verbose -Message 'Code review completed'
        Write-Verbose -Message "Files processed: $($ProcessedFiles.Count)"
        Write-Verbose -Message "Total issues found: $TotalIssues"
        Write-Verbose -Message "Critical issues: $CriticalIssues"

        # Calculate overall score
        $MaxPossibleScore = $ProcessedFiles.Count * 100
        $PenaltyScore = ($ReviewResults | ForEach-Object {
                ($_.Issues | ForEach-Object { $_.Weight }) | Measure-Object -Sum
            }).Sum | ForEach-Object Sum
        $OverallScore = [Math]::Max(0, $MaxPossibleScore - $PenaltyScore) / $MaxPossibleScore * 100

        # Create summary result
        $ReviewSummary = [PSCustomObject]@{
            Timestamp       = Get-Date
            ReviewType      = $ReviewType
            FilesProcessed  = $ProcessedFiles.Count
            TotalIssues     = $TotalIssues
            CriticalIssues  = $CriticalIssues
            FixedIssues     = $FixedIssues
            OverallScore    = [Math]::Round($OverallScore, 2)
            ScoreGrade      = Get-ScoreGrade -Score $OverallScore
            FileResults     = $ReviewResults
            ProcessedFiles  = $ProcessedFiles
            Recommendations = Get-ReviewRecommendations -Results $ReviewResults -Score $OverallScore
        }

        # Generate output based on format
        switch ($OutputFormat) {
            'Console' {
                Format-ConsoleOutput -ReviewSummary $ReviewSummary -IncludeMetrics:$IncludeMetrics
            }
            'JSON' {
                $ReviewSummary | ConvertTo-Json -Depth 10
            }
            'HTML' {
                if ($GenerateReport) {
                    $ReportPath = New-HTMLReport -ReviewSummary $ReviewSummary -OutputPath $FilePath
                    Write-Host "HTML report generated: $ReportPath" -ForegroundColor Green
                }
                Format-HTMLOutput -ReviewSummary $ReviewSummary
            }
            'Markdown' {
                Format-MarkdownOutput -ReviewSummary $ReviewSummary
            }
        } #end switch

        return $ReviewSummary

    } #end End
} #end function Invoke-AICodeReview

#region Helper Functions

function Invoke-FileReview {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $true)]
        [System.IO.FileInfo]$File,

        [Parameter(Mandatory = $true)]
        [String]$ReviewType,

        [Parameter(Mandatory = $true)]
        [Hashtable]$Patterns
    )

    try {
        $Content = Get-Content -Path $File.FullName -Raw -ErrorAction Stop
        $Lines = Get-Content -Path $File.FullName -ErrorAction Stop
        [System.Collections.Generic.List[PSCustomObject]]$Issues = @()
        [System.Collections.Generic.List[PSCustomObject]]$FixableIssues = @()

        # Determine which patterns to check
        $PatternsToCheck = if ($ReviewType -eq 'Complete') {
            $Patterns.GetEnumerator()
        } else {
            $Patterns[$ReviewType]
        }

        # Check patterns
        foreach ($Category in $PatternsToCheck) {
            foreach ($PatternInfo in $Category.Value.GetEnumerator()) {
                $PatternName = $PatternInfo.Key
                $PatternData = $PatternInfo.Value

                $Matches = Select-String -InputObject $Content -Pattern $PatternData.Pattern -AllMatches

                foreach ($Match in $Matches) {
                    $LineNumber = ($Content.Substring(0, $Match.Matches[0].Index) -split "`n").Count

                    $Issue = [PSCustomObject]@{
                        File        = $File.Name
                        Category    = $Category.Key
                        Rule        = $PatternName
                        Severity    = $PatternData.Severity
                        Message     = $PatternData.Message
                        LineNumber  = $LineNumber
                        MatchedText = $Match.Matches[0].Value.Trim()
                        Weight      = $PatternData.Weight
                        Fixable     = $PatternData.ContainsKey('AutoFix')
                    }

                    $Issues.Add($Issue)

                    if ($Issue.Fixable) {
                        $FixableIssues.Add($Issue)
                    } #end if

                } #end foreach match

            } #end foreach pattern

        } #end foreach category

        # Calculate file metrics
        $Metrics = Get-FileMetrics -File $File -Content $Content -Lines $Lines

        return [PSCustomObject]@{
            File          = $File.Name
            FullPath      = $File.FullName
            Issues        = $Issues
            FixableIssues = $FixableIssues
            IssueCount    = $Issues.Count
            Metrics       = $Metrics
            Score         = Calculate-FileScore -Issues $Issues -Metrics $Metrics
        }

    } catch {
        Write-Warning -Message "Error reviewing file $($File.Name): $($_.Exception.Message)"
        return [PSCustomObject]@{
            File          = $File.Name
            FullPath      = $File.FullName
            Issues        = @()
            FixableIssues = @()
            IssueCount    = 0
            Metrics       = @{}
            Score         = 0
            Error         = $_.Exception.Message
        }
    } #end try-catch

} #end function Invoke-FileReview

function Get-FileMetrics {
    [CmdletBinding()]
    [OutputType([Hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [System.IO.FileInfo]$File,

        [Parameter(Mandatory = $true)]
        [String]$Content,

        [Parameter(Mandatory = $true)]
        [String[]]$Lines
    )

    $Metrics = @{
        LineCount              = $Lines.Count
        NonEmptyLines          = ($Lines | Where-Object { $_.Trim() -ne '' }).Count
        CommentLines           = ($Lines | Where-Object { $_.Trim() -match '^\s*#' }).Count
        FunctionCount          = ([regex]::Matches($Content, 'function\s+[\w-]+') | Measure-Object).Count
        ClassCount             = ([regex]::Matches($Content, 'class\s+\w+') | Measure-Object).Count
        ParameterCount         = ([regex]::Matches($Content, '\[Parameter\(') | Measure-Object).Count
        TryCatchBlocks         = ([regex]::Matches($Content, 'try\s*{.*?catch') | Measure-Object).Count
        HasCommentHelp         = $Content -match '\.SYNOPSIS'
        HasBeginProcessEnd     = $Content -match 'Begin\s*{.*Process\s*{.*End\s*{'
        HasParameterValidation = $Content -match '\[Validate\w+\]'
        HasShouldProcess       = $Content -match 'ShouldProcess'
        AverageLineLength      = if ($Lines.Count -gt 0) {
            [Math]::Round(($Lines | ForEach-Object Length | Measure-Object -Average).Average, 2)
        } else {
            0 
        }
        CyclomaticComplexity   = Get-CyclomaticComplexity -Content $Content
        FileSize               = $File.Length
    }

    return $Metrics

} #end function Get-FileMetrics

function Get-CyclomaticComplexity {
    [CmdletBinding()]
    [OutputType([Int32])]
    param (
        [Parameter(Mandatory = $true)]
        [String]$Content
    )

    $ComplexityKeywords = @('if', 'elseif', 'foreach', 'for', 'while', 'switch', 'catch', 'trap')
    $Complexity = 1  # Base complexity

    foreach ($Keyword in $ComplexityKeywords) {
        $Matches = [regex]::Matches($Content, "\b$Keyword\b", 'IgnoreCase')
        $Complexity += $Matches.Count
    } #end foreach

    return $Complexity

} #end function Get-CyclomaticComplexity

function Calculate-FileScore {
    [CmdletBinding()]
    [OutputType([Double])]
    param (
        [Parameter(Mandatory = $true)]
        [System.Collections.Generic.List[PSCustomObject]]$Issues,

        [Parameter(Mandatory = $true)]
        [Hashtable]$Metrics
    )

    $BaseScore = 100
    $PenaltyPoints = ($Issues | ForEach-Object Weight | Measure-Object -Sum).Sum

    # Bonus points for good practices
    $BonusPoints = 0
    if ($Metrics.HasCommentHelp) {
        $BonusPoints += 5 
    }
    if ($Metrics.HasBeginProcessEnd) {
        $BonusPoints += 5 
    }
    if ($Metrics.HasParameterValidation) {
        $BonusPoints += 3 
    }
    if ($Metrics.HasShouldProcess) {
        $BonusPoints += 3 
    }
    if ($Metrics.TryCatchBlocks -gt 0) {
        $BonusPoints += 2 
    }

    $FinalScore = $BaseScore - $PenaltyPoints + $BonusPoints
    return [Math]::Max(0, [Math]::Min(100, $FinalScore))

} #end function Calculate-FileScore

function Get-ScoreGrade {
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Mandatory = $true)]
        [Double]$Score
    )

    switch ($Score) {
        { $_ -ge 90 } {
            return 'A+' 
        }
        { $_ -ge 80 } {
            return 'A' 
        }
        { $_ -ge 70 } {
            return 'B' 
        }
        { $_ -ge 60 } {
            return 'C' 
        }
        { $_ -ge 50 } {
            return 'D' 
        }
        default {
            return 'F' 
        }
    } #end switch

} #end function Get-ScoreGrade

function Get-ReviewRecommendations {
    [CmdletBinding()]
    [OutputType([String[]])]
    param (
        [Parameter(Mandatory = $true)]
        [System.Collections.Generic.List[PSCustomObject]]$Results,

        [Parameter(Mandatory = $true)]
        [Double]$Score
    )

    [System.Collections.Generic.List[String]]$Recommendations = @()

    # Analyze common issues across files
    $AllIssues = $Results | ForEach-Object { $_.Issues }
    $CriticalIssues = $AllIssues | Where-Object Severity -EQ 'Critical'
    $SecurityIssues = $AllIssues | Where-Object Category -EQ 'Security'
    $PerformanceIssues = $AllIssues | Where-Object Category -EQ 'Performance'

    if ($CriticalIssues.Count -gt 0) {
        $Recommendations.Add("❌ Critical: Address $($CriticalIssues.Count) critical security issues immediately")
    }

    if ($SecurityIssues.Count -gt 0) {
        $Recommendations.Add("🔒 Security: Review $($SecurityIssues.Count) security-related findings")
    }

    if ($PerformanceIssues.Count -gt 0) {
        $Recommendations.Add("⚡ Performance: Optimize $($PerformanceIssues.Count) performance issues")
    }

    if ($Score -lt 70) {
        $Recommendations.Add('📚 Training: Consider additional PowerShell best practices training')
        $Recommendations.Add('🔍 Review: Schedule comprehensive code review sessions')
    }

    if ($Recommendations.Count -eq 0) {
        $Recommendations.Add('✅ Excellent: Code meets high quality standards!')
    }

    return $Recommendations.ToArray()

} #end function Get-ReviewRecommendations

function Format-ConsoleOutput {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [PSCustomObject]$ReviewSummary,

        [Parameter(Mandatory = $false)]
        [Switch]$IncludeMetrics
    )

    Write-Host "`n" -NoNewline
    Write-Host '🤖 AI Code Review Results' -ForegroundColor Cyan
    Write-Host '=========================' -ForegroundColor Cyan
    Write-Host 'Review Type: ' -NoNewline -ForegroundColor Gray
    Write-Host $ReviewSummary.ReviewType -ForegroundColor White
    Write-Host 'Files Processed: ' -NoNewline -ForegroundColor Gray
    Write-Host $ReviewSummary.FilesProcessed -ForegroundColor White
    Write-Host 'Overall Score: ' -NoNewline -ForegroundColor Gray

    $ScoreColor = switch ($ReviewSummary.OverallScore) {
        { $_ -ge 80 } {
            'Green' 
        }
        { $_ -ge 60 } {
            'Yellow' 
        }
        default {
            'Red' 
        }
    }
    Write-Host "$($ReviewSummary.OverallScore)% ($($ReviewSummary.ScoreGrade))" -ForegroundColor $ScoreColor

    Write-Host "`nIssue Summary:" -ForegroundColor Yellow
    Write-Host "  Total Issues: $($ReviewSummary.TotalIssues)" -ForegroundColor White
    Write-Host "  Critical: $($ReviewSummary.CriticalIssues)" -ForegroundColor Red
    Write-Host "  Fixed: $($ReviewSummary.FixedIssues)" -ForegroundColor Green

    if ($ReviewSummary.Recommendations.Count -gt 0) {
        Write-Host "`nRecommendations:" -ForegroundColor Magenta
        foreach ($Recommendation in $ReviewSummary.Recommendations) {
            Write-Host "  $Recommendation" -ForegroundColor White
        } #end foreach
    } #end if

    if ($IncludeMetrics) {
        Write-Host "`nDetailed Results:" -ForegroundColor Yellow
        foreach ($FileResult in $ReviewSummary.FileResults) {
            Write-Host "  📄 $($FileResult.File) (Score: $($FileResult.Score))" -ForegroundColor Cyan
            if ($FileResult.Issues.Count -gt 0) {
                foreach ($Issue in $FileResult.Issues) {
                    $SeverityColor = switch ($Issue.Severity) {
                        'Critical' {
                            'Red' 
                        }
                        'High' {
                            'DarkRed' 
                        }
                        'Medium' {
                            'Yellow' 
                        }
                        'Low' {
                            'Gray' 
                        }
                    }
                    Write-Host "    [$($Issue.Severity)] $($Issue.Message) (Line $($Issue.LineNumber))" -ForegroundColor $SeverityColor
                } #end foreach
            } #end if
        } #end foreach
    } #end if

} #end function Format-ConsoleOutput

function Invoke-AutoFix {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $true)]
        [System.IO.FileInfo]$File,

        [Parameter(Mandatory = $true)]
        [System.Collections.Generic.List[PSCustomObject]]$Issues
    )

    $FixedCount = 0
    [System.Collections.Generic.List[String]]$FixedIssues = @()

    try {
        $Content = Get-Content -Path $File.FullName -Raw
        $OriginalContent = $Content

        foreach ($Issue in $Issues | Where-Object Fixable -EQ $true) {
            # Apply simple fixes based on issue type
            switch ($Issue.Rule) {
                'Missing_Block_Comments' {
                    # Add #end comments where missing
                    $Content = $Content -replace '}\s*$', '} #end'
                    $FixedCount++
                    $FixedIssues.Add($Issue.Rule)
                }
                'Long_Lines' {
                    # This would require more complex logic
                    Write-Verbose -Message 'Auto-fix for long lines requires manual intervention'
                }
                default {
                    Write-Verbose -Message "No auto-fix available for $($Issue.Rule)"
                }
            } #end switch
        } #end foreach

        # Save changes if any fixes were applied
        if ($Content -ne $OriginalContent) {
            # Create backup
            $BackupPath = "$($File.FullName).backup"
            Copy-Item -Path $File.FullName -Destination $BackupPath -Force

            # Save fixed content
            Set-Content -Path $File.FullName -Value $Content -Encoding UTF8
            Write-Verbose -Message "Applied $FixedCount fixes to $($File.Name). Backup created at $BackupPath"
        } #end if

        return [PSCustomObject]@{
            FixedCount  = $FixedCount
            FixedIssues = $FixedIssues
            BackupPath  = if ($Content -ne $OriginalContent) {
                $BackupPath 
            } else {
                $null 
            }
        }

    } catch {
        Write-Warning -Message "Error applying auto-fixes to $($File.Name): $($_.Exception.Message)"
        return [PSCustomObject]@{
            FixedCount  = 0
            FixedIssues = @()
            Error       = $_.Exception.Message
        }
    } #end try-catch

} #end function Invoke-AutoFix

function New-HTMLReport {
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Mandatory = $true)]
        [PSCustomObject]$ReviewSummary,

        [Parameter(Mandatory = $true)]
        [String]$OutputPath
    )

    $Timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $ReportPath = Join-Path -Path (Split-Path $OutputPath -Parent) -ChildPath "CodeReview_$Timestamp.html"

    $HTMLContent = @"
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>AI Code Review Report</title>
    <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; margin: 20px; background-color: #f5f5f5; }
        .container { max-width: 1200px; margin: 0 auto; background: white; padding: 30px; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        h1 { color: #2c3e50; border-bottom: 3px solid #3498db; padding-bottom: 10px; }
        h2 { color: #34495e; margin-top: 30px; }
        .summary { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 20px; margin: 20px 0; }
        .metric { background: #ecf0f1; padding: 15px; border-radius: 8px; text-align: center; }
        .metric-value { font-size: 2em; font-weight: bold; color: #2c3e50; }
        .metric-label { color: #7f8c8d; font-size: 0.9em; }
        .score-a { color: #27ae60; }
        .score-b { color: #f39c12; }
        .score-c { color: #e74c3c; }
        .issue { margin: 10px 0; padding: 10px; border-left: 4px solid #bdc3c7; background: #f8f9fa; }
        .critical { border-left-color: #e74c3c; background-color: #fdf2f2; }
        .high { border-left-color: #e67e22; background-color: #fef9f5; }
        .medium { border-left-color: #f39c12; background-color: #fffbf0; }
        .low { border-left-color: #95a5a6; background-color: #f8f9fa; }
        .file-section { margin: 20px 0; padding: 15px; border: 1px solid #ddd; border-radius: 5px; }
        .recommendations { background: #e8f4fd; padding: 15px; border-radius: 5px; margin: 20px 0; }
        .timestamp { color: #7f8c8d; font-size: 0.9em; text-align: right; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🤖 AI Code Review Report</h1>
        <div class="timestamp">Generated: $($ReviewSummary.Timestamp)</div>

        <div class="summary">
            <div class="metric">
                <div class="metric-value score-$(($ReviewSummary.ScoreGrade -replace '\+').ToLower())">$($ReviewSummary.OverallScore)%</div>
                <div class="metric-label">Overall Score ($($ReviewSummary.ScoreGrade))</div>
            </div>
            <div class="metric">
                <div class="metric-value">$($ReviewSummary.FilesProcessed)</div>
                <div class="metric-label">Files Reviewed</div>
            </div>
            <div class="metric">
                <div class="metric-value">$($ReviewSummary.TotalIssues)</div>
                <div class="metric-label">Total Issues</div>
            </div>
            <div class="metric">
                <div class="metric-value">$($ReviewSummary.CriticalIssues)</div>
                <div class="metric-label">Critical Issues</div>
            </div>
        </div>

        <h2>📋 Recommendations</h2>
        <div class="recommendations">
            $(($ReviewSummary.Recommendations | ForEach-Object { "<p>$_</p>" }) -join "`n")
        </div>

        <h2>📁 File Details</h2>
        $(foreach ($FileResult in $ReviewSummary.FileResults) {
            "<div class='file-section'>"
            "<h3>📄 $($FileResult.File) (Score: $($FileResult.Score))</h3>"
            if ($FileResult.Issues.Count -gt 0) {
                foreach ($Issue in $FileResult.Issues) {
                    "<div class='issue $($Issue.Severity.ToLower())'>"
                    "<strong>[$($Issue.Severity)] $($Issue.Rule)</strong><br>"
                    "$($Issue.Message)<br>"
                    "<em>Line $($Issue.LineNumber): $($Issue.MatchedText)</em>"
                    '</div>'
                }
            } else {
                '<p>✅ No issues found</p>'
            }
            '</div>'
        })

        <div class="timestamp">
            Report generated by EguibarIT AI Code Review System v1.0
        </div>
    </div>
</body>
</html>
"@

    try {
        Set-Content -Path $ReportPath -Value $HTMLContent -Encoding UTF8
        return $ReportPath
    } catch {
        Write-Error -Message "Failed to generate HTML report: $($_.Exception.Message)"
        return $null
    } #end try-catch

} #end function New-HTMLReport

#endregion Helper Functions

# Export the main function
if ($null -ne $ExecutionContext.SessionState.Module) {
    Export-ModuleMember -Function Invoke-AICodeReview
} #end if
