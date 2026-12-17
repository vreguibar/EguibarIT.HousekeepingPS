#Requires -Version 7.0

<#
.SYNOPSIS
    AI-powered code review for PowerShell functions (Simplified version)

.DESCRIPTION
    Simplified AI code review tool that analyzes PowerShell functions for quality,
    security, performance, and adherence to coding standards. Provides actionable
    feedback for improving code quality.

.PARAMETER ReviewType
    Type of review to perform (Quick, Security, Performance, Standards, Full)

.PARAMETER FilePath
    Path to single file to review (supports wildcards for multiple files)

.PARAMETER OutputFormat
    Output format for review results (Console, JSON, Markdown)

.PARAMETER IncludeMetrics
    Include detailed code metrics in the review

.EXAMPLE
    .\Invoke-AICodeReview-Simple.ps1 -ReviewType Quick -FilePath "Public\Get-ADUserInfo.ps1"

.EXAMPLE
    .\Invoke-AICodeReview-Simple.ps1 -ReviewType Security -FilePath "Public\*.ps1" -OutputFormat Markdown
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateSet('Quick', 'Security', 'Performance', 'Standards', 'Full')]
    [string]$ReviewType = 'Quick',

    [Parameter(Mandatory = $false)]
    [string]$FilePath = 'Public\*.ps1',

    [Parameter(Mandatory = $false)]
    [ValidateSet('Console', 'JSON', 'Markdown')]
    [string]$OutputFormat = 'Console',

    [Parameter(Mandatory = $false)]
    [switch]$IncludeMetrics
)

function Test-CodeStandards {
    param(
        [string]$Content,
        [string]$FileName
    )

    $Issues = @()
    $Score = 100

    # Check for comment-based help
    if ($Content -notmatch '\.SYNOPSIS') {
        $Issues += [PSCustomObject]@{
            Type     = 'Documentation'
            Severity = 'High'
            Message  = 'Missing comment-based help (.SYNOPSIS)'
            Line     = 1
        }
        $Score -= 15
    }

    # Check for parameter validation
    if ($Content -match '\[Parameter\(' -and $Content -notmatch 'Mandatory\s*=') {
        $Issues += [PSCustomObject]@{
            Type     = 'Standards'
            Severity = 'Medium'
            Message  = 'Parameters missing Mandatory attribute specification'
            Line     = 0
        }
        $Score -= 10
    }

    # Check for proper error handling
    if ($Content -match 'try\s*{' -and $Content -notmatch 'catch\s*\[') {
        $Issues += [PSCustomObject]@{
            Type     = 'Standards'
            Severity = 'Medium'
            Message  = 'Generic catch blocks found - use specific exception types'
            Line     = 0
        }
        $Score -= 10
    }

    # Check for Write-Host usage (should use Write-Output or Write-Verbose)
    if ($Content -match 'Write-Host') {
        $Issues += [PSCustomObject]@{
            Type     = 'Standards'
            Severity = 'Low'
            Message  = 'Avoid Write-Host - use Write-Output or Write-Verbose instead'
            Line     = 0
        }
        $Score -= 5
    }

    # Check for approved verbs
    $FunctionMatches = [regex]::Matches($Content, 'function\s+([A-Za-z-]+)')
    foreach ($Match in $FunctionMatches) {
        $FuncName = $Match.Groups[1].Value
        if ($FuncName -match '^([A-Za-z]+)-' -and $Matches[1] -notin (Get-Verb).Verb) {
            $Issues += [PSCustomObject]@{
                Type     = 'Standards'
                Severity = 'Medium'
                Message  = "Function '$FuncName' uses non-approved verb '$($Matches[1])'"
                Line     = 0
            }
            $Score -= 8
        }
    }

    return @{
        Score  = [Math]::Max($Score, 0)
        Issues = $Issues
        Grade  = switch ([Math]::Max($Score, 0)) {
            { $_ -ge 95 } {
                'A+' 
            }
            { $_ -ge 90 } {
                'A' 
            }
            { $_ -ge 85 } {
                'B+' 
            }
            { $_ -ge 80 } {
                'B' 
            }
            { $_ -ge 75 } {
                'C+' 
            }
            { $_ -ge 70 } {
                'C' 
            }
            { $_ -ge 65 } {
                'D+' 
            }
            { $_ -ge 60 } {
                'D' 
            }
            default {
                'F' 
            }
        }
    }
}

function Test-CodeSecurity {
    param(
        [string]$Content,
        [string]$FileName
    )

    $Issues = @()
    $Score = 100

    # Check for hardcoded credentials
    $CredentialPatterns = @(
        'password\s*=\s*["'']',
        'pwd\s*=\s*["'']',
        'secret\s*=\s*["'']',
        'token\s*=\s*["'']',
        'key\s*=\s*["'']'
    )

    foreach ($Pattern in $CredentialPatterns) {
        if ($Content -match $Pattern) {
            $Issues += [PSCustomObject]@{
                Type     = 'Security'
                Severity = 'Critical'
                Message  = 'Potential hardcoded credential detected'
                Line     = 0
            }
            $Score -= 25
            break
        }
    }

    # Check for Invoke-Expression usage
    if ($Content -match 'Invoke-Expression|iex\s') {
        $Issues += [PSCustomObject]@{
            Type     = 'Security'
            Severity = 'High'
            Message  = 'Invoke-Expression usage detected - security risk'
            Line     = 0
        }
        $Score -= 20
    }

    # Check for proper credential handling
    if ($Content -match 'credential|password' -and $Content -notmatch '\[PSCredential\]') {
        $Issues += [PSCustomObject]@{
            Type     = 'Security'
            Severity = 'Medium'
            Message  = 'Consider using [PSCredential] for secure credential handling'
            Line     = 0
        }
        $Score -= 10
    }

    # Check for input validation
    if ($Content -match '\[Parameter\(' -and $Content -notmatch 'Validate(Script|Set|Pattern|Range|Length|NotNull)') {
        $Issues += [PSCustomObject]@{
            Type     = 'Security'
            Severity = 'Medium'
            Message  = 'Parameters lack validation attributes for input sanitization'
            Line     = 0
        }
        $Score -= 15
    }

    return @{
        Score  = [Math]::Max($Score, 0)
        Issues = $Issues
        Grade  = switch ([Math]::Max($Score, 0)) {
            { $_ -ge 95 } {
                'A+' 
            }
            { $_ -ge 90 } {
                'A' 
            }
            { $_ -ge 85 } {
                'B+' 
            }
            { $_ -ge 80 } {
                'B' 
            }
            { $_ -ge 75 } {
                'C+' 
            }
            { $_ -ge 70 } {
                'C' 
            }
            { $_ -ge 65 } {
                'D+' 
            }
            { $_ -ge 60 } {
                'D' 
            }
            default {
                'F' 
            }
        }
    }
}

function Test-CodePerformance {
    param(
        [string]$Content,
        [string]$FileName
    )

    $Issues = @()
    $Score = 100

    # Check for inefficient AD queries
    if ($Content -match 'Get-AD\w+.*\|\s*Where-Object') {
        $Issues += [PSCustomObject]@{
            Type     = 'Performance'
            Severity = 'High'
            Message  = 'Client-side filtering detected - use LDAP filters instead'
            Line     = 0
        }
        $Score -= 20
    }

    # Check for Get-ADUser with -Properties *
    if ($Content -match 'Get-ADUser.*-Properties\s+\*') {
        $Issues += [PSCustomObject]@{
            Type     = 'Performance'
            Severity = 'Medium'
            Message  = 'Requesting all properties (*) - specify only needed properties'
            Line     = 0
        }
        $Score -= 15
    }

    # Check for ForEach-Object in large loops
    if ($Content -match 'ForEach-Object.*{.*Get-AD') {
        $Issues += [PSCustomObject]@{
            Type     = 'Performance'
            Severity = 'Medium'
            Message  = 'AD queries inside ForEach-Object may cause performance issues'
            Line     = 0
        }
        $Score -= 15
    }

    # Check for missing pagination
    if ($Content -match 'DirectorySearcher' -and $Content -notmatch 'PageSize') {
        $Issues += [PSCustomObject]@{
            Type     = 'Performance'
            Severity = 'Medium'
            Message  = 'DirectorySearcher without PageSize - add pagination for large result sets'
            Line     = 0
        }
        $Score -= 10
    }

    # Check for string concatenation in loops
    if ($Content -match 'for.*{.*\$\w+\s*\+=.*["'']') {
        $Issues += [PSCustomObject]@{
            Type     = 'Performance'
            Severity = 'Low'
            Message  = 'String concatenation in loop - consider StringBuilder for better performance'
            Line     = 0
        }
        $Score -= 5
    }

    return @{
        Score  = [Math]::Max($Score, 0)
        Issues = $Issues
        Grade  = switch ([Math]::Max($Score, 0)) {
            { $_ -ge 95 } {
                'A+' 
            }
            { $_ -ge 90 } {
                'A' 
            }
            { $_ -ge 85 } {
                'B+' 
            }
            { $_ -ge 80 } {
                'B' 
            }
            { $_ -ge 75 } {
                'C+' 
            }
            { $_ -ge 70 } {
                'C' 
            }
            { $_ -ge 65 } {
                'D+' 
            }
            { $_ -ge 60 } {
                'D' 
            }
            default {
                'F' 
            }
        }
    }
}

function Get-CodeMetrics {
    param(
        [string]$Content,
        [string]$FileName
    )

    $Lines = $Content -split "`n"
    $NonEmptyLines = ($Lines | Where-Object { $_.Trim() -ne '' }).Count
    $CommentLines = ($Lines | Where-Object { $_.Trim().StartsWith('#') }).Count
    $FunctionCount = ([regex]::Matches($Content, 'function\s+')).Count
    $ParameterCount = ([regex]::Matches($Content, '\[Parameter\(')).Count
    $CyclomaticComplexity = ([regex]::Matches($Content, '\b(if|elseif|foreach|for|while|switch|catch)\b')).Count + 1

    return [PSCustomObject]@{
        TotalLines           = $Lines.Count
        CodeLines            = $NonEmptyLines - $CommentLines
        CommentLines         = $CommentLines
        Functions            = $FunctionCount
        Parameters           = $ParameterCount
        CyclomaticComplexity = $CyclomaticComplexity
        CommentRatio         = if ($NonEmptyLines -gt 0) {
            [Math]::Round(($CommentLines / $NonEmptyLines) * 100, 1) 
        } else {
            0 
        }
    }
}

function Invoke-FileReview {
    param(
        [string]$FilePath,
        [string]$ReviewType
    )

    Write-Verbose "Reviewing file: $FilePath"

    if (-not (Test-Path $FilePath)) {
        return [PSCustomObject]@{
            FileName     = [System.IO.Path]::GetFileName($FilePath)
            Error        = 'File not found'
            OverallScore = 0
            OverallGrade = 'F'
        }
    }

    $Content = Get-Content -Path $FilePath -Raw -ErrorAction SilentlyContinue
    if (-not $Content) {
        return [PSCustomObject]@{
            FileName     = [System.IO.Path]::GetFileName($FilePath)
            Error        = 'File is empty or unreadable'
            OverallScore = 0
            OverallGrade = 'F'
        }
    }

    $FileName = [System.IO.Path]::GetFileName($FilePath)
    $Results = [PSCustomObject]@{
        FileName   = $FileName
        FilePath   = $FilePath
        ReviewType = $ReviewType
        Timestamp  = Get-Date
    }

    # Perform tests based on review type
    switch ($ReviewType) {
        'Quick' {
            $Results | Add-Member -NotePropertyName 'Standards' -NotePropertyValue (Test-CodeStandards -Content $Content -FileName $FileName)
            $Results | Add-Member -NotePropertyName 'Security' -NotePropertyValue (Test-CodeSecurity -Content $Content -FileName $FileName)
        }
        'Security' {
            $Results | Add-Member -NotePropertyName 'Security' -NotePropertyValue (Test-CodeSecurity -Content $Content -FileName $FileName)
        }
        'Performance' {
            $Results | Add-Member -NotePropertyName 'Performance' -NotePropertyValue (Test-CodePerformance -Content $Content -FileName $FileName)
        }
        'Standards' {
            $Results | Add-Member -NotePropertyName 'Standards' -NotePropertyValue (Test-CodeStandards -Content $Content -FileName $FileName)
        }
        'Full' {
            $Results | Add-Member -NotePropertyName 'Standards' -NotePropertyValue (Test-CodeStandards -Content $Content -FileName $FileName)
            $Results | Add-Member -NotePropertyName 'Security' -NotePropertyValue (Test-CodeSecurity -Content $Content -FileName $FileName)
            $Results | Add-Member -NotePropertyName 'Performance' -NotePropertyValue (Test-CodePerformance -Content $Content -FileName $FileName)
        }
    }

    # Add metrics if requested
    if ($IncludeMetrics) {
        $Results | Add-Member -NotePropertyName 'Metrics' -NotePropertyValue (Get-CodeMetrics -Content $Content -FileName $FileName)
    }

    # Calculate overall score and grade
    $Scores = @()
    if ($Results.Standards) {
        $Scores += $Results.Standards.Score 
    }
    if ($Results.Security) {
        $Scores += $Results.Security.Score 
    }
    if ($Results.Performance) {
        $Scores += $Results.Performance.Score 
    }

    $OverallScore = if ($Scores.Count -gt 0) {
        ($Scores | Measure-Object -Average).Average 
    } else {
        0 
    }
    $Results | Add-Member -NotePropertyName 'OverallScore' -NotePropertyValue ([Math]::Round($OverallScore, 1))

    $OverallGrade = switch ($OverallScore) {
        { $_ -ge 95 } {
            'A+' 
        }
        { $_ -ge 90 } {
            'A' 
        }
        { $_ -ge 85 } {
            'B+' 
        }
        { $_ -ge 80 } {
            'B' 
        }
        { $_ -ge 75 } {
            'C+' 
        }
        { $_ -ge 70 } {
            'C' 
        }
        { $_ -ge 65 } {
            'D+' 
        }
        { $_ -ge 60 } {
            'D' 
        }
        default {
            'F' 
        }
    }
    $Results | Add-Member -NotePropertyName 'OverallGrade' -NotePropertyValue $OverallGrade

    return $Results
}

function Format-ReviewResults {
    param(
        [object[]]$Results,
        [string]$Format
    )

    switch ($Format) {
        'Console' {
            Write-Output "`n=== AI CODE REVIEW RESULTS ==="
            Write-Output "Review Type: $ReviewType"
            Write-Output "Files Reviewed: $($Results.Count)"
            Write-Output "Generated: $(Get-Date)"

            foreach ($Result in $Results) {
                Write-Output "`n--- $($Result.FileName) ---"
                Write-Output "Overall Score: $($Result.OverallScore)/100 ($($Result.OverallGrade))"

                if ($Result.Standards) {
                    Write-Output "Standards: $($Result.Standards.Score)/100 ($($Result.Standards.Grade))"
                    if ($Result.Standards.Issues.Count -gt 0) {
                        $Result.Standards.Issues | ForEach-Object {
                            $Color = switch ($_.Severity) {
                                'Critical' {
                                    'Red' 
                                }
                                'High' {
                                    'Yellow' 
                                }
                                'Medium' {
                                    'Cyan' 
                                }
                                default {
                                    'White' 
                                }
                            }
                            Write-Host "  [$($_.Severity)] $($_.Message)" -ForegroundColor $Color
                        }
                    }
                }

                if ($Result.Security) {
                    Write-Output "Security: $($Result.Security.Score)/100 ($($Result.Security.Grade))"
                    if ($Result.Security.Issues.Count -gt 0) {
                        $Result.Security.Issues | ForEach-Object {
                            $Color = switch ($_.Severity) {
                                'Critical' {
                                    'Red' 
                                }
                                'High' {
                                    'Yellow' 
                                }
                                'Medium' {
                                    'Cyan' 
                                }
                                default {
                                    'White' 
                                }
                            }
                            Write-Host "  [$($_.Severity)] $($_.Message)" -ForegroundColor $Color
                        }
                    }
                }

                if ($Result.Performance) {
                    Write-Output "Performance: $($Result.Performance.Score)/100 ($($Result.Performance.Grade))"
                    if ($Result.Performance.Issues.Count -gt 0) {
                        $Result.Performance.Issues | ForEach-Object {
                            $Color = switch ($_.Severity) {
                                'Critical' {
                                    'Red' 
                                }
                                'High' {
                                    'Yellow' 
                                }
                                'Medium' {
                                    'Cyan' 
                                }
                                default {
                                    'White' 
                                }
                            }
                            Write-Host "  [$($_.Severity)] $($_.Message)" -ForegroundColor $Color
                        }
                    }
                }

                if ($Result.Metrics -and $IncludeMetrics) {
                    Write-Output "`nCode Metrics:"
                    Write-Output "  Total Lines: $($Result.Metrics.TotalLines)"
                    Write-Output "  Code Lines: $($Result.Metrics.CodeLines)"
                    Write-Output "  Comment Ratio: $($Result.Metrics.CommentRatio)%"
                    Write-Output "  Functions: $($Result.Metrics.Functions)"
                    Write-Output "  Cyclomatic Complexity: $($Result.Metrics.CyclomaticComplexity)"
                }
            }
        }

        'JSON' {
            $JsonResults = $Results | ConvertTo-Json -Depth 10
            $OutputPath = "ai-code-review-$(Get-Date -Format 'yyyyMMdd-HHmmss').json"
            $JsonResults | Out-File -FilePath $OutputPath -Encoding UTF8
            Write-Output "Results saved to: $OutputPath"
        }

        'Markdown' {
            $MarkdownContent = @"
# AI Code Review Results

**Review Type:** $ReviewType
**Files Reviewed:** $($Results.Count)
**Generated:** $(Get-Date)

"@

            foreach ($Result in $Results) {
                $MarkdownContent += @"

## $($Result.FileName)

**Overall Score:** $($Result.OverallScore)/100 ($($Result.OverallGrade))

"@

                if ($Result.Standards) {
                    $MarkdownContent += "**Standards:** $($Result.Standards.Score)/100 ($($Result.Standards.Grade))`n"
                    if ($Result.Standards.Issues.Count -gt 0) {
                        $MarkdownContent += "### Standards Issues`n"
                        $Result.Standards.Issues | ForEach-Object {
                            $MarkdownContent += "- **[$($_.Severity)]** $($_.Message)`n"
                        }
                    }
                }

                if ($Result.Security) {
                    $MarkdownContent += "**Security:** $($Result.Security.Score)/100 ($($Result.Security.Grade))`n"
                    if ($Result.Security.Issues.Count -gt 0) {
                        $MarkdownContent += "### Security Issues`n"
                        $Result.Security.Issues | ForEach-Object {
                            $MarkdownContent += "- **[$($_.Severity)]** $($_.Message)`n"
                        }
                    }
                }

                if ($Result.Performance) {
                    $MarkdownContent += "**Performance:** $($Result.Performance.Score)/100 ($($Result.Performance.Grade))`n"
                    if ($Result.Performance.Issues.Count -gt 0) {
                        $MarkdownContent += "### Performance Issues`n"
                        $Result.Performance.Issues | ForEach-Object {
                            $MarkdownContent += "- **[$($_.Severity)]** $($_.Message)`n"
                        }
                    }
                }

                if ($Result.Metrics -and $IncludeMetrics) {
                    $MarkdownContent += @"
### Code Metrics
- **Total Lines:** $($Result.Metrics.TotalLines)
- **Code Lines:** $($Result.Metrics.CodeLines)
- **Comment Ratio:** $($Result.Metrics.CommentRatio)%
- **Functions:** $($Result.Metrics.Functions)
- **Cyclomatic Complexity:** $($Result.Metrics.CyclomaticComplexity)

"@
                }
            }

            $OutputPath = "ai-code-review-$(Get-Date -Format 'yyyyMMdd-HHmmss').md"
            $MarkdownContent | Out-File -FilePath $OutputPath -Encoding UTF8
            Write-Output "Results saved to: $OutputPath"
        }
    }
}

# Main execution
try {
    Write-Output 'Starting AI Code Review (Simplified)'
    Write-Output "Review Type: $ReviewType"
    Write-Output "File Pattern: $FilePath"

    # Get files to review
    $FilesToReview = @()
    if ($FilePath.Contains('*') -or $FilePath.Contains('?')) {
        $FilesToReview = Get-ChildItem -Path $FilePath -ErrorAction SilentlyContinue | Where-Object { -not $_.PSIsContainer }
    } elseif (Test-Path $FilePath) {
        $FilesToReview = @(Get-Item $FilePath)
    }

    if ($FilesToReview.Count -eq 0) {
        Write-Warning "No files found matching pattern: $FilePath"
        exit 1
    }

    Write-Output "Found $($FilesToReview.Count) file(s) to review"

    # Review each file
    $AllResults = @()
    foreach ($File in $FilesToReview) {
        $Result = Invoke-FileReview -FilePath $File.FullName -ReviewType $ReviewType
        $AllResults += $Result
    }

    # Format and output results
    Format-ReviewResults -Results $AllResults -Format $OutputFormat

    $OverallScore = ($AllResults | Measure-Object -Property OverallScore -Average).Average
    Write-Output "`nReview completed. Overall Average Score: $([Math]::Round($OverallScore, 1))/100"

} catch {
    Write-Error "AI Code Review failed: $($_.Exception.Message)"
    exit 1
}
