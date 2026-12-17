function Test-CopilotConfiguration {
    <#
    .SYNOPSIS
        Validates GitHub Copilot configuration for PowerShell module development

    .DESCRIPTION
        This function validates the GitHub Copilot configuration files including
        mcp.json, copilot-instructions.md, and related template files to ensure
        they are properly configured for optimal AI assistance.

    .PARAMETER ConfigPath
        Path to the GitHub configuration directory containing Copilot files

    .PARAMETER Detailed
        Provide detailed analysis and recommendations

    .EXAMPLE
        Test-CopilotConfiguration -ConfigPath './.github'

        Validates the Copilot configuration in the .github directory

    .EXAMPLE
        Test-CopilotConfiguration -ConfigPath './.github' -Detailed

        Provides detailed analysis with recommendations

    .NOTES
        Used Functions:
            Name                             ║ Module/Namespace
            ═════════════════════════════════╬══════════════════════════════
            Test-Path                        ║ Microsoft.PowerShell.Management
            Get-Content                      ║ Microsoft.PowerShell.Management
            ConvertFrom-Json                 ║ Microsoft.PowerShell.Utility
            Write-Verbose                    ║ Microsoft.PowerShell.Utility

    .NOTES
        Version:         1.0
        DateModified:    7/Jan/2025
        LastModifiedBy:  Vicente Rodriguez Eguibar
                        vicente@eguibar.com
                        Eguibar IT
                        http://www.eguibarit.com

    .LINK
        https://github.com/vreguibar/EguibarIT/blob/main/.github/scripts/Test-CopilotConfiguration.ps1

    .COMPONENT
        GitHub Copilot Configuration Validation

    .ROLE
        Developer

    .FUNCTIONALITY
        Configuration Validation
    #>

    [CmdletBinding()]
    [OutputType([PSCustomObject])]

    param (
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 0,
            HelpMessage = 'Path to the GitHub configuration directory'
        )]
        [ValidateScript({
            if (-not (Test-Path -Path $_)) {
                throw "Configuration path does not exist: $_"
            }
            return $true
        })]
        [String]$ConfigPath,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            HelpMessage = 'Provide detailed analysis and recommendations'
        )]
        [Switch]$Detailed
    )

    Begin {
        Set-StrictMode -Version Latest

        Write-Verbose -Message "Starting Copilot configuration validation for: $ConfigPath"

        # Define required files and their purposes
        $RequiredFiles = @{
            'mcp.json' = 'Main Copilot configuration file'
            'copilot-instructions.md' = 'Copilot instructions and guidelines'
            'instructions/Code-Style.instructions.md' = 'PowerShell coding standards'
            'prompts/PowerShell-Function-Template.prompt.md' = 'Function template prompt'
            'prompts/test-template.prompt.md' = 'Test template prompt'
            'templates/function-template.ps1' = 'PowerShell function template'
            'templates/function-test-template.ps1' = 'Pester test template'
        }

        [System.Collections.Generic.List[object]]$ValidationResults = @()
        [System.Collections.Generic.List[object]]$Recommendations = @()

    } #end Begin

    Process {

        # Validate file existence
        Write-Verbose -Message "Checking for required configuration files..."

        foreach ($File in $RequiredFiles.Keys) {
            $FilePath = Join-Path -Path $ConfigPath -ChildPath $File
            $FileExists = Test-Path -Path $FilePath

            $ValidationResults.Add([PSCustomObject]@{
                Category = 'File Existence'
                Item = $File
                Status = if ($FileExists) { 'Present' } else { 'Missing' }
                Description = $RequiredFiles[$File]
                Severity = if ($FileExists) { 'Info' } else { 'Error' }
            })

            if (-not $FileExists) {
                $Recommendations.Add([PSCustomObject]@{
                    Category = 'Missing File'
                    Issue = "Required file missing: $File"
                    Recommendation = "Create $File file with appropriate content"
                    Priority = 'High'
                })
            }
        }

        # Validate MCP.json structure
        $McpPath = Join-Path -Path $ConfigPath -ChildPath 'mcp.json'
        if (Test-Path -Path $McpPath) {
            Write-Verbose -Message "Validating MCP.json structure..."

            try {
                $McpContent = Get-Content -Path $McpPath -Raw | ConvertFrom-Json

                # Check required MCP properties
                $RequiredMcpProperties = @(
                    'version', 'name', 'description', 'instructions',
                    'context', 'lenses', 'prompts'
                )

                foreach ($Property in $RequiredMcpProperties) {
                    $HasProperty = $null -ne $McpContent.$Property

                    $ValidationResults.Add([PSCustomObject]@{
                        Category = 'MCP Structure'
                        Item = "Property: $Property"
                        Status = if ($HasProperty) { 'Present' } else { 'Missing' }
                        Description = "Required MCP configuration property"
                        Severity = if ($HasProperty) { 'Info' } else { 'Warning' }
                    })
                }

                # Validate lenses count and quality
                if ($McpContent.lenses) {
                    $LensCount = $McpContent.lenses.Count
                    $HighImportanceLenses = ($McpContent.lenses | Where-Object { $_.importance -eq 'high' }).Count

                    $ValidationResults.Add([PSCustomObject]@{
                        Category = 'MCP Lenses'
                        Item = "Total Lenses"
                        Status = "$LensCount configured"
                        Description = "Pattern detection lenses"
                        Severity = if ($LensCount -ge 10) { 'Info' } else { 'Warning' }
                    })

                    $ValidationResults.Add([PSCustomObject]@{
                        Category = 'MCP Lenses'
                        Item = "High Priority Lenses"
                        Status = "$HighImportanceLenses configured"
                        Description = "High importance pattern detection"
                        Severity = if ($HighImportanceLenses -ge 5) { 'Info' } else { 'Warning' }
                    })

                    if ($LensCount -lt 10) {
                        $Recommendations.Add([PSCustomObject]@{
                            Category = 'MCP Enhancement'
                            Issue = "Limited number of lenses configured"
                            Recommendation = "Add more pattern detection lenses for better code analysis"
                            Priority = 'Medium'
                        })
                    }
                }

                # Validate prompts count and coverage
                if ($McpContent.prompts) {
                    $PromptCount = $McpContent.prompts.Count

                    $ValidationResults.Add([PSCustomObject]@{
                        Category = 'MCP Prompts'
                        Item = "Total Prompts"
                        Status = "$PromptCount configured"
                        Description = "AI assistance prompts"
                        Severity = if ($PromptCount -ge 4) { 'Info' } else { 'Warning' }
                    })

                    # Check for essential prompt categories
                    $EssentialPrompts = @('New-Function', 'Generate-PesterTest', 'Explain-ADSecurity', 'Refactor-Code')
                    $MissingPrompts = @()

                    foreach ($EssentialPrompt in $EssentialPrompts) {
                        if (-not ($McpContent.prompts | Where-Object { $_.name -eq $EssentialPrompt })) {
                            $MissingPrompts += $EssentialPrompt
                        }
                    }

                    if ($MissingPrompts.Count -gt 0) {
                        $Recommendations.Add([PSCustomObject]@{
                            Category = 'MCP Enhancement'
                            Issue = "Missing essential prompts: $($MissingPrompts -join ', ')"
                            Recommendation = "Add missing essential prompts for comprehensive development workflow"
                            Priority = 'High'
                        })
                    }
                }

            } catch {
                $ValidationResults.Add([PSCustomObject]@{
                    Category = 'MCP Structure'
                    Item = 'JSON Parsing'
                    Status = 'Failed'
                    Description = "Error parsing MCP.json: $($_.Exception.Message)"
                    Severity = 'Error'
                })
            }
        }

        # Validate template files content
        $TemplateFiles = @(
            'templates/function-template.ps1',
            'templates/function-test-template.ps1'
        )

        foreach ($TemplateFile in $TemplateFiles) {
            $TemplatePath = Join-Path -Path $ConfigPath -ChildPath $TemplateFile
            if (Test-Path -Path $TemplatePath) {
                Write-Verbose -Message "Validating template: $TemplateFile"

                $TemplateContent = Get-Content -Path $TemplatePath -Raw

                # Check for essential template elements
                $EssentialElements = @()

                if ($TemplateFile -like '*function-template*') {
                    $EssentialElements = @(
                        'CmdletBinding', 'OutputType', 'Parameter', 'Begin', 'Process', 'End',
                        'Set-StrictMode', 'Write-Verbose', 'ShouldProcess'
                    )
                } elseif ($TemplateFile -like '*test-template*') {
                    $EssentialElements = @(
                        'BeforeAll', 'Describe', 'Context', 'It', 'Should', 'Mock'
                    )
                }

                foreach ($Element in $EssentialElements) {
                    $ElementPresent = $TemplateContent -match $Element

                    $ValidationResults.Add([PSCustomObject]@{
                        Category = 'Template Content'
                        Item = "$TemplateFile - $Element"
                        Status = if ($ElementPresent) { 'Present' } else { 'Missing' }
                        Description = "Essential template element"
                        Severity = if ($ElementPresent) { 'Info' } else { 'Warning' }
                    })
                }
            }
        }

        # Performance and optimization checks
        Write-Verbose -Message "Checking for optimization opportunities..."

        if ($McpContent -and $McpContent.context) {
            $MaxFiles = $McpContent.context | Where-Object { $_.maxFiles } | Select-Object -First 1
            if ($MaxFiles -and $MaxFiles.maxFiles -lt 30) {
                $Recommendations.Add([PSCustomObject]@{
                    Category = 'Performance'
                    Issue = "MaxFiles setting is low ($($MaxFiles.maxFiles))"
                    Recommendation = "Consider increasing maxFiles to 35+ for better context awareness"
                    Priority = 'Medium'
                })
            }

            # Check for relevance scoring
            $RelevanceScoring = $McpContent.context | Where-Object { $_.relevanceScoring } | Select-Object -First 1
            if (-not $RelevanceScoring) {
                $Recommendations.Add([PSCustomObject]@{
                    Category = 'Performance'
                    Issue = "Relevance scoring not configured"
                    Recommendation = "Enable relevance scoring for better context prioritization"
                    Priority = 'Medium'
                })
            }
        }

    } #end Process

    End {

        # Generate summary
        $ErrorCount = @($ValidationResults | Where-Object { $_.Severity -eq 'Error' }).Count
        $WarningCount = @($ValidationResults | Where-Object { $_.Severity -eq 'Warning' }).Count
        $InfoCount = @($ValidationResults | Where-Object { $_.Severity -eq 'Info' }).Count

        $Summary = [PSCustomObject]@{
            ConfigurationPath = $ConfigPath
            TotalChecks = $ValidationResults.Count
            Errors = $ErrorCount
            Warnings = $WarningCount
            Info = $InfoCount
            OverallStatus = if ($ErrorCount -eq 0 -and $WarningCount -eq 0) { 'Excellent' }
                           elseif ($ErrorCount -eq 0) { 'Good' }
                           else { 'Needs Improvement' }
            ValidationResults = if ($Detailed) { $ValidationResults } else { $null }
            Recommendations = if ($Detailed -or $ErrorCount -gt 0 -or $WarningCount -gt 0) { $Recommendations } else { $null }
        }

        Write-Verbose -Message "Configuration validation completed"

        # Display summary
        Write-Host "`n=== Copilot Configuration Validation Summary ===" -ForegroundColor Cyan
        Write-Host "Configuration Path: $($Summary.ConfigurationPath)" -ForegroundColor White
        Write-Host "Overall Status: $($Summary.OverallStatus)" -ForegroundColor $(
            switch ($Summary.OverallStatus) {
                'Excellent' { 'Green' }
                'Good' { 'Yellow' }
                'Needs Improvement' { 'Red' }
            }
        )
        Write-Host "Total Checks: $($Summary.TotalChecks)" -ForegroundColor White
        Write-Host "Errors: $($Summary.Errors)" -ForegroundColor $(if ($Summary.Errors -gt 0) { 'Red' } else { 'Green' })
        Write-Host "Warnings: $($Summary.Warnings)" -ForegroundColor $(if ($Summary.Warnings -gt 0) { 'Yellow' } else { 'Green' })
        Write-Host "Info: $($Summary.Info)" -ForegroundColor Green

        if ($Summary.Recommendations -and $Summary.Recommendations.Count -gt 0) {
            Write-Host "`n=== Top Priority Recommendations ===" -ForegroundColor Cyan
            $TopRecommendations = $Summary.Recommendations | Where-Object { $_.Priority -eq 'High' } | Select-Object -First 3
            foreach ($Rec in $TopRecommendations) {
                Write-Host "• $($Rec.Issue)" -ForegroundColor Yellow
                Write-Host "  → $($Rec.Recommendation)" -ForegroundColor White
            }
        }

        return $Summary

    } #end End
} #end function Test-CopilotConfiguration

# Export the function only when loaded as a module
if ($null -ne $ExecutionContext.SessionState.Module) {
    Export-ModuleMember -Function Test-CopilotConfiguration
} #end if
