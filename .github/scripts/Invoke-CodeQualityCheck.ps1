function Invoke-CodeQualityCheck {
    <#
    .SYNOPSIS
        Validates PowerShell code quality against EguibarIT module standards
    
    .DESCRIPTION
        This function performs comprehensive quality checks on PowerShell code to ensure
        it meets the coding standards defined in the EguibarIT module development guide.
    
    .PARAMETER FilePath
        Path to the PowerShell file to analyze
    
    .PARAMETER CheckType
        Type of quality check to perform: 'All', 'Syntax', 'Style', 'Security', 'Performance'
    
    .EXAMPLE
        Invoke-CodeQualityCheck -FilePath 'C:\Scripts\Get-ADUserInfo.ps1' -CheckType All
        
        Performs all quality checks on the specified file
    
    .NOTES
        Version:         1.0
        DateModified:    27/May/2025
        LastModifiedBy:  Vicente Rodriguez Eguibar
                        vicente@eguibar.com
                        Eguibar IT
                        http://www.eguibarit.com
    #>
    
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            Position = 0,
            HelpMessage = 'Path to the PowerShell file to analyze'
        )]
        [ValidateScript({
            if (-not (Test-Path -Path $_ -PathType Leaf)) {
                throw "File not found: $_"
            }
            if ((Get-Item $_).Extension -notin @('.ps1', '.psm1', '.psd1')) {
                throw "File must be a PowerShell file: $_"
            }
            return $true
        })]
        [string]$FilePath,
        
        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 1,
            HelpMessage = 'Type of quality check to perform'
        )]
        [ValidateSet('All', 'Syntax', 'Style', 'Security', 'Performance')]
        [string]$CheckType = 'All'
    )
    
    Begin {
        Set-StrictMode -Version Latest
        
        # Quality check rules
        $QualityRules = @{
            'RequiredHelp' = @(
                'Synopsis', 'Description', 'Parameter', 'Example', 'Notes'
            )
            'RequiredBlocks' = @(
                'Begin', 'Process', 'End'
            )
            'SecurityPatterns' = @(
                'ValidateScript', 'PSCredential', 'SecureString'
            )
            'PerformancePatterns' = @(
                'LDAPFilter', 'PageSize', 'Splatting'
            )
        }
        
        # Initialize results
        $Results = [PSCustomObject]@{
            FilePath = $FilePath
            OverallScore = 0
            Checks = @()
            Recommendations = @()
            Errors = @()
            Warnings = @()
        }
    }
    
    Process {
        try {
            Write-Verbose -Message "Starting quality check for: $FilePath"
            
            # Read file content
            $Content = Get-Content -Path $FilePath -Raw
            
            # Syntax Check
            if ($CheckType -in @('All', 'Syntax')) {
                Write-Verbose -Message "Performing syntax check..."
                $SyntaxCheck = Test-PowerShellSyntax -Content $Content
                $Results.Checks += $SyntaxCheck
            }
            
            # Style Check
            if ($CheckType -in @('All', 'Style')) {
                Write-Verbose -Message "Performing style check..."
                $StyleCheck = Test-PowerShellStyle -Content $Content
                $Results.Checks += $StyleCheck
            }
            
            # Security Check
            if ($CheckType -in @('All', 'Security')) {
                Write-Verbose -Message "Performing security check..."
                $SecurityCheck = Test-PowerShellSecurity -Content $Content
                $Results.Checks += $SecurityCheck
            }
            
            # Performance Check
            if ($CheckType -in @('All', 'Performance')) {
                Write-Verbose -Message "Performing performance check..."
                $PerformanceCheck = Test-PowerShellPerformance -Content $Content
                $Results.Checks += $PerformanceCheck
            }
            
            # Calculate overall score
            $PassedChecks = ($Results.Checks | Where-Object { $_.Status -eq 'Pass' }).Count
            $TotalChecks = $Results.Checks.Count
            
            if ($TotalChecks -gt 0) {
                $Results.OverallScore = [math]::Round(($PassedChecks / $TotalChecks) * 100, 2)
            }
            
            Write-Verbose -Message "Quality check completed. Overall score: $($Results.OverallScore)%"
            
        } catch {
            $Results.Errors += "Error during quality check: $($_.Exception.Message)"
            Write-Error -Message "Error during quality check: $($_.Exception.Message)"
        }
    }
    
    End {
        return $Results
    }
}

function Test-PowerShellSyntax {
    param([string]$Content)
    
    $Checks = @()
    
    try {
        # Parse PowerShell syntax
        $Tokens = $null
        $Errors = $null
        $AST = [System.Management.Automation.Language.Parser]::ParseInput($Content, [ref]$Tokens, [ref]$Errors)
        
        if ($Errors.Count -eq 0) {
            $Checks += [PSCustomObject]@{
                Name = 'Syntax Validation'
                Status = 'Pass'
                Message = 'No syntax errors found'
            }
        } else {
            $Checks += [PSCustomObject]@{
                Name = 'Syntax Validation'
                Status = 'Fail'
                Message = "Syntax errors found: $($Errors -join '; ')"
            }
        }
        
    } catch {
        $Checks += [PSCustomObject]@{
            Name = 'Syntax Validation'
            Status = 'Error'
            Message = "Unable to parse: $($_.Exception.Message)"
        }
    }
    
    return $Checks
}

function Test-PowerShellStyle {
    param([string]$Content)
    
    $Checks = @()
    
    # Check for comment-based help
    if ($Content -match '(?s)<#.*?\.SYNOPSIS.*?#>') {
        $Checks += [PSCustomObject]@{
            Name = 'Comment-Based Help'
            Status = 'Pass'
            Message = 'Comment-based help found'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'Comment-Based Help'
            Status = 'Fail'
            Message = 'Missing comment-based help'
        }
    }
    
    # Check for Begin/Process/End blocks
    $HasBegin = $Content -match '\s*Begin\s*{'
    $HasProcess = $Content -match '\s*Process\s*{'
    $HasEnd = $Content -match '\s*End\s*{'
    
    if ($HasBegin -and $HasProcess -and $HasEnd) {
        $Checks += [PSCustomObject]@{
            Name = 'Begin/Process/End Blocks'
            Status = 'Pass'
            Message = 'All required blocks present'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'Begin/Process/End Blocks'
            Status = 'Fail'
            Message = 'Missing required blocks'
        }
    }
    
    # Check for proper parameter validation
    if ($Content -match '\[Parameter\(' -and $Content -match '\[Validate') {
        $Checks += [PSCustomObject]@{
            Name = 'Parameter Validation'
            Status = 'Pass'
            Message = 'Parameter validation found'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'Parameter Validation'
            Status = 'Warning'
            Message = 'Consider adding parameter validation'
        }
    }
    
    return $Checks
}

function Test-PowerShellSecurity {
    param([string]$Content)
    
    $Checks = @()
    
    # Check for credential handling
    if ($Content -match '\[PSCredential\]' -or $Content -match 'SecureString') {
        $Checks += [PSCustomObject]@{
            Name = 'Secure Credential Handling'
            Status = 'Pass'
            Message = 'Secure credential patterns found'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'Secure Credential Handling'
            Status = 'Info'
            Message = 'No credential handling detected'
        }
    }
    
    # Check for input validation
    if ($Content -match 'ValidateScript' -or $Content -match 'ValidateSet') {
        $Checks += [PSCustomObject]@{
            Name = 'Input Validation'
            Status = 'Pass'
            Message = 'Input validation patterns found'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'Input Validation'
            Status = 'Warning'
            Message = 'Consider adding input validation'
        }
    }
    
    # Check for Invoke-Expression usage
    if ($Content -match 'Invoke-Expression' -or $Content -match 'iex\s') {
        $Checks += [PSCustomObject]@{
            Name = 'Invoke-Expression Usage'
            Status = 'Fail'
            Message = 'Avoid using Invoke-Expression for security reasons'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'Invoke-Expression Usage'
            Status = 'Pass'
            Message = 'No Invoke-Expression usage found'
        }
    }
    
    return $Checks
}

function Test-PowerShellPerformance {
    param([string]$Content)
    
    $Checks = @()
    
    # Check for LDAP filters
    if ($Content -match '-LDAPFilter') {
        $Checks += [PSCustomObject]@{
            Name = 'LDAP Filter Usage'
            Status = 'Pass'
            Message = 'LDAP filters found for efficient AD queries'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'LDAP Filter Usage'
            Status = 'Info'
            Message = 'No LDAP filters detected'
        }
    }
    
    # Check for splatting
    if ($Content -match '@\w+\s*=\s*@{') {
        $Checks += [PSCustomObject]@{
            Name = 'Parameter Splatting'
            Status = 'Pass'
            Message = 'Splatting patterns found'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'Parameter Splatting'
            Status = 'Info'
            Message = 'Consider using splatting for better readability'
        }
    }
    
    # Check for progress reporting
    if ($Content -match 'Write-Progress') {
        $Checks += [PSCustomObject]@{
            Name = 'Progress Reporting'
            Status = 'Pass'
            Message = 'Progress reporting found'
        }
    } else {
        $Checks += [PSCustomObject]@{
            Name = 'Progress Reporting'
            Status = 'Info'
            Message = 'Consider adding progress reporting for long operations'
        }
    }
    
    return $Checks
}

# Export the main function
if ($null -ne $ExecutionContext.SessionState.Module) {
    Export-ModuleMember -Function Invoke-CodeQualityCheck
} #end if
