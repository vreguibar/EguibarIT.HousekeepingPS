function Get-Function {
    <#
        .SYNOPSIS
            Brief description of function purpose.

        .DESCRIPTION
            Detailed description of what this function does.

        .PARAMETER Identity
            Specifies the identity of the target object. Can be a distinguished name (DN), GUID, SID, or sAMAccountName.

        .PARAMETER PassThru
            Returns processed result objects when specified.

        .EXAMPLE
            Get-Function -Identity 'CN=User1,OU=Users,DC=EguibarIT,DC=local'

            Retrieves information about the specified AD object.

        .EXAMPLE
            'CN=User1,OU=Users,DC=EguibarIT,DC=local' | Get-Function -PassThru

            Pipes identity values to the function and returns processed results.

        .INPUTS
            [string[]]

        .OUTPUTS
            [PSCustomObject]

        .NOTES
            Used Functions:
                Name                             ║ Module/Namespace
                ═════════════════════════════════╬══════════════════════════════
                Import-MyModule                  ║ EguibarIT
                Get-AdObjectType                 ║ EguibarIT
                Get-ADObject                     ║ ActiveDirectory
                Get-FunctionDisplay              ║ EguibarIT
                Write-Verbose                    ║ Microsoft.PowerShell.Utility
                Write-Progress                   ║ Microsoft.PowerShell.Utility

        .NOTES
            Version:         1.0
            DateModified:    dd/MMM/yyyy
            LastModifiedBy:  Vicente Rodriguez Eguibar
                            vicente@eguibar.com
                            Eguibar IT
                            http://www.eguibarit.com

        .LINK
            https://github.com/vreguibar/EguibarIT/blob/main/Public/{{functionName}}.ps1

        .COMPONENT
            Active Directory

        .ROLE
            Identity Management

        .FUNCTIONALITY
            Retrieves and validates AD objects.
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'Medium',
        DefaultParameterSetName = 'Default'
    )]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            Position = 0,
            HelpMessage = 'Identity of the target object (DN, GUID, SID, sAMAccountName)'
        )]
        [ValidateNotNullOrEmpty()]
        [Alias('DN', 'DistinguishedName')]
        [string[]]
        $Identity,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            HelpMessage = 'Return processed objects.'
        )]
        [switch]
        $PassThru
    )

    begin {
        Set-StrictMode -Version Latest

        if ($null -ne $Variables -and $null -ne $Variables.Header) {
            $txt = ($Variables.Header -f
                (Get-Date).ToString('dd/MMM/yyyy'),
                $MyInvocation.MyCommand,
                (Get-FunctionDisplay -Hashtable $PsBoundParameters -Verbose:$false)
            )
            Write-Verbose -Message $txt
        } #end If

        ##############################
        # Module imports

        try {
            $SplatParams = @{
                Name        = 'ActiveDirectory'
                Force       = $true
                Verbose     = $false
                ErrorAction = 'Stop'
            }
            Import-MyModule @SplatParams
        } catch {
            $PSCmdlet.ThrowTerminatingError(
                [System.Management.Automation.ErrorRecord]::new(
                    $_.Exception,
                    'DependencyImportFailed',
                    [System.Management.Automation.ErrorCategory]::ResourceUnavailable,
                    'ActiveDirectory'
                )
            )
        } #end Try-Catch

        ##############################
        # Variables Definition

        [hashtable]$SplatParams = @{}
        [hashtable]$SplatProgress = @{}
        [int]$ProcessedCount = 0
        [int]$TotalCount = 0
        [System.Collections.Generic.List[PSCustomObject]]$ResultObjects = [System.Collections.Generic.List[PSCustomObject]]::new()
    } #end Begin

    process {
        [string[]]$CurrentBatch = @($Identity)
        $TotalCount += $CurrentBatch.Count

        foreach ($CurrentIdentity in $CurrentBatch) {
            $ProcessedCount++
            $Percent = 0
            if ($TotalCount -gt 0) {
                $Percent = [Math]::Min(100, [int](($ProcessedCount / $TotalCount) * 100))
            } #end If

            $SplatProgress = @{
                Activity        = 'Processing objects'
                Status          = ('Processing {0}' -f $CurrentIdentity)
                PercentComplete = $Percent
            }
            Write-Progress @SplatProgress

            try {
                $SplatParams = @{
                    Identity    = $CurrentIdentity
                    ErrorAction = 'Stop'
                }
                $ResolvedObject = Get-AdObjectType @SplatParams

                if ($PSCmdlet.ShouldProcess($CurrentIdentity, 'Retrieve AD object')) {
                    $SplatParams = @{
                        Identity    = $ResolvedObject.DistinguishedName
                        Properties  = '*'
                        ErrorAction = 'Stop'
                    }
                    $ADObject = Get-ADObject @SplatParams

                    if ($PassThru) {
                        $ResultObjects.Add([PSCustomObject]@{
                                Identity = $CurrentIdentity
                                Object   = $ADObject
                                Success  = $true
                            }
                        )
                    } #end If
                } #end If
            } catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] {
                Write-Warning -Message ('Identity not found: {0}' -f $CurrentIdentity)
                if ($PassThru) {
                    $ResultObjects.Add([PSCustomObject]@{
                            Identity = $CurrentIdentity
                            Object   = $null
                            Success  = $false
                            Error    = 'Identity not found'
                        }
                    )
                } #end If
            } catch {
                $PSCmdlet.ThrowTerminatingError(
                    [System.Management.Automation.ErrorRecord]::new(
                        $_.Exception,
                        'GetFunctionFailed',
                        [System.Management.Automation.ErrorCategory]::NotSpecified,
                        $CurrentIdentity
                    )
                )
            } #end Try-Catch
        } #end ForEach
    } #end Process

    end {
        Write-Progress -Activity 'Processing objects' -Completed

        if ($null -ne $Variables -and $null -ne $Variables.Footer) {
            $txt = ($Variables.Footer -f
                $MyInvocation.InvocationName,
                'processing objects.'
            )
            Write-Verbose -Message $txt
        } #end If

        if ($PassThru) {
            $ResultObjects
        } #end If
    } #end End
} #end Function Get-Function
