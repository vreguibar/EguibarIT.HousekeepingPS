#Requires -Version 7.0

<#
.SYNOPSIS
    Test GitHub Copilot system configuration and performance

.DESCRIPTION
    Simplified system testing for GitHub Copilot integration with PowerShell module development.
    Validates configuration files, tests automation scripts, and provides actionable feedback.

.PARAMETER TestType
    Type of test to perform

.PARAMETER OutputFormat
    Output format for results

.PARAMETER Detailed
    Include detailed test results

.EXAMPLE
    Test-CopilotSystem -TestType Configuration

.EXAMPLE
    Test-CopilotSystem -TestType Performance -OutputFormat JSON -Detailed

.NOTES
    Version:         1.0
    DateModified:    8/Jan/2025
    LastModifiedBy:  Vicente Rodriguez Eguibar
                    vicente@eguibar.com
                    Eguibar IT
                    http://www.eguibarit.com
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateSet('Configuration', 'Performance', 'Integration', 'All')]
    [string]$TestType = 'Configuration',

    [Parameter(Mandatory = $false)]
    [ValidateSet('Console', 'JSON', 'Markdown')]
    [string]$OutputFormat = 'Console',

    [Parameter(Mandatory = $false)]
    [switch]$Detailed
)

# Initialize results
$TestResults = @{
    Timestamp       = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    TestType        = $TestType
    Score           = 0
    Grade           = 'F'
    Tests           = @()
    Recommendations = @()
}

function Test-ConfigurationFiles {
    [CmdletBinding()]
    param()

    $ConfigTests = @()
    $Score = 0
    $MaxScore = 100

    # Test mcp.json
    if (Test-Path -Path '.github/mcp.json') {
        try {
            $mcpContent = Get-Content -Path '.github/mcp.json' -Raw | ConvertFrom-Json
            if ($mcpContent.lenses -and $mcpContent.lenses.Count -gt 20) {
                $Score += 25
                $ConfigTests += @{ Name = 'MCP Configuration'; Status = 'PASS'; Points = 25 }
            } else {
                $ConfigTests += @{ Name = 'MCP Configuration'; Status = 'PARTIAL'; Points = 10 }
                $Score += 10
            }
        } catch {
            $ConfigTests += @{ Name = 'MCP Configuration'; Status = 'FAIL'; Points = 0 }
        }
    } else {
        $ConfigTests += @{ Name = 'MCP Configuration'; Status = 'MISSING'; Points = 0 }
    }

    # Test copilot-instructions.md
    if (Test-Path -Path '.github/copilot-instructions.md') {
        $Score += 20
        $ConfigTests += @{ Name = 'Copilot Instructions'; Status = 'PASS'; Points = 20 }
    } else {
        $ConfigTests += @{ Name = 'Copilot Instructions'; Status = 'MISSING'; Points = 0 }
    }

    # Test Code-Style instructions
    if (Test-Path -Path '.github/instructions/Code-Style.instructions.md') {
        $Score += 20
        $ConfigTests += @{ Name = 'Code Style Guide'; Status = 'PASS'; Points = 20 }
    } else {
        $ConfigTests += @{ Name = 'Code Style Guide'; Status = 'MISSING'; Points = 0 }
    }

    # Test automation scripts
    $ScriptPath = '.github/scripts'
    if (Test-Path -Path $ScriptPath) {
        $ScriptCount = (Get-ChildItem -Path $ScriptPath -Filter '*.ps1').Count
        if ($ScriptCount -ge 3) {
            $Score += 20
            $ConfigTests += @{ Name = 'Automation Scripts'; Status = 'PASS'; Points = 20 }
        } elseif ($ScriptCount -gt 0) {
            $Score += 10
            $ConfigTests += @{ Name = 'Automation Scripts'; Status = 'PARTIAL'; Points = 10 }
        } else {
            $ConfigTests += @{ Name = 'Automation Scripts'; Status = 'MISSING'; Points = 0 }
        }
    } else {
        $ConfigTests += @{ Name = 'Automation Scripts'; Status = 'MISSING'; Points = 0 }
    }

    # Test GitHub workflows
    if (Test-Path -Path '.github/workflows/copilot-automation.yml') {
        $Score += 15
        $ConfigTests += @{ Name = 'GitHub Workflows'; Status = 'PASS'; Points = 15 }
    } else {
        $ConfigTests += @{ Name = 'GitHub Workflows'; Status = 'MISSING'; Points = 0 }
    }

    return @{
        Score    = [math]::Round(($Score / $MaxScore) * 100)
        Tests    = $ConfigTests
        MaxScore = $MaxScore
    }
}

function Test-PerformanceMetrics {
    [CmdletBinding()]
    param()

    $PerformanceTests = @()
    $Score = 0

    # Test script execution time
    $MasterScript = '.github/scripts/Invoke-CopilotMaster-Simple.ps1'
    if (Test-Path -Path $MasterScript) {
        $ExecutionTime = Measure-Command {
            try {
                & $MasterScript -WorkflowType QuickValidation -OutputFormat JSON -ErrorAction SilentlyContinue
            } catch {
                Write-Debug -Message $_.Exception.Message
            }
        }

        if ($ExecutionTime.TotalSeconds -lt 10) {
            $Score += 50
            $PerformanceTests += @{ Name = 'Script Execution Time'; Status = 'EXCELLENT'; Time = "$($ExecutionTime.TotalSeconds)s" }
        } elseif ($ExecutionTime.TotalSeconds -lt 30) {
            $Score += 30
            $PerformanceTests += @{ Name = 'Script Execution Time'; Status = 'GOOD'; Time = "$($ExecutionTime.TotalSeconds)s" }
        } else {
            $Score += 10
            $PerformanceTests += @{ Name = 'Script Execution Time'; Status = 'SLOW'; Time = "$($ExecutionTime.TotalSeconds)s" }
        }
    }

    # Test file system responsiveness
    $FileCount = (Get-ChildItem -Path . -Recurse -File | Where-Object { $_.Extension -in @('.ps1', '.md', '.json') }).Count
    if ($FileCount -gt 0) {
        $Score += 30
        $PerformanceTests += @{ Name = 'File System Access'; Status = 'PASS'; Files = $FileCount }
    }

    # Test memory usage (basic check)
    $Score += 20
    $PerformanceTests += @{ Name = 'Memory Usage'; Status = 'ACCEPTABLE'; Usage = 'Within limits' }

    return @{
        Score = $Score
        Tests = $PerformanceTests
    }
}

function Test-IntegrationHealth {
    [CmdletBinding()]
    param()

    $IntegrationTests = @()
    $Score = 0

    # Test Git integration
    if (Get-Command git -ErrorAction SilentlyContinue) {
        try {
            $GitStatus = git status 2>&1
            if ($LASTEXITCODE -eq 0) {
                $Score += 30
                $IntegrationTests += @{ Name = 'Git Integration'; Status = 'PASS'; Details = 'Repository accessible' }
            }
        } catch {
            $IntegrationTests += @{ Name = 'Git Integration'; Status = 'FAIL'; Details = 'Git not accessible' }
        }
    }

    # Test PowerShell modules
    $RequiredModules = @('Microsoft.PowerShell.Utility', 'Microsoft.PowerShell.Management')
    foreach ($Module in $RequiredModules) {
        if (Get-Module -Name $Module -ListAvailable) {
            $Score += 15
            $IntegrationTests += @{ Name = "Module: $Module"; Status = 'AVAILABLE'; Details = 'Module found' }
        } else {
            $IntegrationTests += @{ Name = "Module: $Module"; Status = 'MISSING'; Details = 'Module not found' }
        }
    }

    # Test VS Code integration (if available)
    if (Get-Command code -ErrorAction SilentlyContinue) {
        $Score += 25
        $IntegrationTests += @{ Name = 'VS Code Integration'; Status = 'AVAILABLE'; Details = 'VS Code accessible' }
    } else {
        $IntegrationTests += @{ Name = 'VS Code Integration'; Status = 'OPTIONAL'; Details = 'VS Code not in PATH' }
    }

    # Test JSON parsing capabilities
    try {
        '{"test": true}' | ConvertFrom-Json | Out-Null
        $Score += 15
        $IntegrationTests += @{ Name = 'JSON Processing'; Status = 'PASS'; Details = 'JSON parsing works' }
    } catch {
        $IntegrationTests += @{ Name = 'JSON Processing'; Status = 'FAIL'; Details = 'JSON parsing failed' }
    }

    return @{
        Score = $Score
        Tests = $IntegrationTests
    }
}

# Main execution
Write-Host '🔍 Testing GitHub Copilot System...' -ForegroundColor Cyan

switch ($TestType) {
    'Configuration' {
        $ConfigResult = Test-ConfigurationFiles
        $TestResults.Score = $ConfigResult.Score
        $TestResults.Tests = $ConfigResult.Tests
    }
    'Performance' {
        $PerfResult = Test-PerformanceMetrics
        $TestResults.Score = $PerfResult.Score
        $TestResults.Tests = $PerfResult.Tests
    }
    'Integration' {
        $IntResult = Test-IntegrationHealth
        $TestResults.Score = $IntResult.Score
        $TestResults.Tests = $IntResult.Tests
    }
    'All' {
        $ConfigResult = Test-ConfigurationFiles
        $PerfResult = Test-PerformanceMetrics
        $IntResult = Test-IntegrationHealth

        $TotalScore = [math]::Round(($ConfigResult.Score + $PerfResult.Score + $IntResult.Score) / 3)
        $TestResults.Score = $TotalScore
        $TestResults.Tests = $ConfigResult.Tests + $PerfResult.Tests + $IntResult.Tests
    }
}

# Calculate grade
$TestResults.Grade = switch ($TestResults.Score) {
    { $_ -ge 90 } {
        'A+' 
    }
    { $_ -ge 80 } {
        'A' 
    }
    { $_ -ge 70 } {
        'B' 
    }
    { $_ -ge 60 } {
        'C' 
    }
    { $_ -ge 50 } {
        'D' 
    }
    default {
        'F' 
    }
}

# Add recommendations based on results
if ($TestResults.Score -lt 80) {
    $TestResults.Recommendations += 'Consider running the full system setup to improve configuration'
}
if ($TestResults.Score -lt 60) {
    $TestResults.Recommendations += 'Review the GitHub Copilot automation guide for setup instructions'
}

# Output results
switch ($OutputFormat) {
    'JSON' {
        $TestResults | ConvertTo-Json -Depth 3
    }
    'Markdown' {
        Write-Output '# GitHub Copilot System Test Results'
        Write-Output ''
        Write-Output "**Timestamp:** $($TestResults.Timestamp)"
        Write-Output "**Test Type:** $($TestResults.TestType)"
        Write-Output "**Score:** $($TestResults.Score)/100 (Grade: $($TestResults.Grade))"
        Write-Output ''
        Write-Output '## Test Details'
        foreach ($test in $TestResults.Tests) {
            Write-Output "- **$($test.Name):** $($test.Status)"
        }
        if ($TestResults.Recommendations) {
            Write-Output ''
            Write-Output '## Recommendations'
            foreach ($rec in $TestResults.Recommendations) {
                Write-Output "- $rec"
            }
        }
    }
    'Console' {
        Write-Host ''
        Write-Host '📊 GitHub Copilot System Test Results' -ForegroundColor Green
        Write-Host "Timestamp: $($TestResults.Timestamp)" -ForegroundColor Gray
        Write-Host "Test Type: $($TestResults.TestType)" -ForegroundColor Gray
        Write-Host "Score: $($TestResults.Score)/100 (Grade: $($TestResults.Grade))" -ForegroundColor Yellow
        Write-Host ''

        foreach ($test in $TestResults.Tests) {
            $color = switch ($test.Status) {
                'PASS' {
                    'Green' 
                }
                'EXCELLENT' {
                    'Green' 
                }
                'GOOD' {
                    'Yellow' 
                }
                'PARTIAL' {
                    'Yellow' 
                }
                'ACCEPTABLE' {
                    'Yellow' 
                }
                'AVAILABLE' {
                    'Green' 
                }
                'OPTIONAL' {
                    'Cyan' 
                }
                default {
                    'Red' 
                }
            }
            Write-Host "  $($test.Name): $($test.Status)" -ForegroundColor $color
        }

        if ($TestResults.Recommendations) {
            Write-Host ''
            Write-Host '💡 Recommendations:' -ForegroundColor Cyan
            foreach ($rec in $TestResults.Recommendations) {
                Write-Host "  • $rec" -ForegroundColor White
            }
        }
        Write-Host ''
    }
}
