function Get-RemoteDnsServerAddress {

    <#
        .SYNOPSIS
            Retrieves DNS server addresses from remote computers.

        .DESCRIPTION
            The Get-RemoteDnsServerAddress function remotely queries one or more computers to retrieve their
            configured DNS server addresses. It verifies connectivity before attempting to query DNS settings,
            and supports multiple input formats including single computer names, arrays, and pipeline input from
            cmdlets like Get-ADComputer.

        .PARAMETER ComputerName
            Specifies one or more computer names to query. Accepts single names, arrays, or comma-separated lists.
            Can also accept objects with Name, DNSHostName, or CN properties from the pipeline.

        .PARAMETER Credential
            Specifies a user account that has permission to perform this action. The default is the current user.

        .PARAMETER TimeoutSeconds
            Specifies the timeout in seconds for connectivity checks. Default is 5 seconds.

        .PARAMETER IncludeIPv6
            If specified, includes IPv6 DNS server addresses. By default, only IPv4 addresses are returned.

        .EXAMPLE
            Get-RemoteDnsServerAddress -ComputerName 'Server01'

            Retrieves DNS server addresses from Server01.

        .EXAMPLE
            Get-RemoteDnsServerAddress -ComputerName 'Server01', 'Server02', 'Server03'

            Retrieves DNS server addresses from multiple servers.

        .EXAMPLE
            'Server01', 'Server02' | Get-RemoteDnsServerAddress

            Pipes computer names to retrieve DNS server addresses.

        .EXAMPLE
            Get-ADComputer -Filter {OperatingSystem -like '*Server*'} | Get-RemoteDnsServerAddress

            Retrieves DNS server addresses from all servers in Active Directory.

        .EXAMPLE
            Get-RemoteDnsServerAddress -ComputerName 'Server01' -Credential (Get-Credential) -IncludeIPv6

            Retrieves both IPv4 and IPv6 DNS server addresses using alternate credentials.

        .INPUTS
            [String]
            You can pipe computer names to this function.

            [Microsoft.ActiveDirectory.Management.ADComputer]
            You can pipe AD computer objects to this function.

        .OUTPUTS
            [PSCustomObject]
            Returns custom objects with computer name, interface, DNS servers, and connectivity status.

        .NOTES
            Used Functions:
                Name                             ║ Module/Namespace
                ═════════════════════════════════╬══════════════════════════════
                Test-Connection                  ║ Microsoft.PowerShell.Management
                Invoke-Command                   ║ Microsoft.PowerShell.Core
                Get-DnsClientServerAddress       ║ DnsClient
                Write-Verbose                    ║ Microsoft.PowerShell.Utility
                Write-Warning                    ║ Microsoft.PowerShell.Utility
                Write-Error                      ║ Microsoft.PowerShell.Utility
                Write-Progress                   ║ Microsoft.PowerShell.Utility
                Get-Date                         ║ Microsoft.PowerShell.Utility
                Get-FunctionDisplay              ║ EguibarIT.HousekeepingPS

        .NOTES
            Version:         1.0
            DateModified:    04/Feb/2026
            LastModifiedBy:  Vicente Rodriguez Eguibar
                            vicente@eguibar.com
                            Eguibar IT
                            http://www.eguibarit.com

        .LINK
            https://github.com/vreguibar/EguibarIT.HousekeepingPS

        .COMPONENT
            Network Management

        .ROLE
            Administrator

        .FUNCTIONALITY
            Retrieves DNS client server addresses from remote computers with connectivity validation.
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'Low'
    )]
    [OutputType([PSCustomObject])]

    param(
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            Position = 0,
            HelpMessage = 'Computer name(s) to query for DNS server addresses'
        )]
        [ValidateNotNullOrEmpty()]
        [Alias('Name', 'DNSHostName', 'CN', 'Computer', 'Server')]
        [String[]]
        $ComputerName,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            HelpMessage = 'Credentials for remote connection'
        )]
        [ValidateNotNull()]
        [System.Management.Automation.PSCredential]
        [System.Management.Automation.Credential()]
        $Credential,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            HelpMessage = 'Timeout in seconds for connectivity checks'
        )]
        [ValidateRange(1, 60)]
        [PSDefaultValue(Help = 'Default timeout is 5 seconds', Value = 5)]
        [Int]
        $TimeoutSeconds = 5,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            HelpMessage = 'Include IPv6 DNS server addresses'
        )]
        [Switch]
        $IncludeIPv6

    )

    begin {
        Set-StrictMode -Version Latest

        # Display function header if variables exist
        if ($null -ne $Variables -and
            $null -ne $Variables.HeaderHousekeeping) {

            $txt = ($Variables.HeaderHousekeeping -f
                (Get-Date).ToString('dd/MMM/yyyy'),
                $MyInvocation.Mycommand,
                (Get-FunctionDisplay -Hashtable $PsBoundParameters -Verbose:$False)
            )
            Write-Verbose -Message $txt
        } #end If

        ##############################
        # Module imports

        # No explicit imports needed - using built-in cmdlets

        ##############################
        # Variables Definition

        [hashtable]$Splat = [hashtable]::New([StringComparer]::OrdinalIgnoreCase)
        [hashtable]$SplatProgress = [hashtable]::New([StringComparer]::OrdinalIgnoreCase)
        [hashtable]$SplatInvoke = [hashtable]::New([StringComparer]::OrdinalIgnoreCase)

        # Initialize results collection
        [System.Collections.Generic.List[PSCustomObject]]$Results = [System.Collections.Generic.List[PSCustomObject]]::new()

        # Counter for progress bar
        [int]$i = 0
        [int]$TotalComputers = 0

        # Build Invoke-Command splat with credentials if provided
        if ($PSBoundParameters.ContainsKey('Credential')) {
            $SplatInvoke.Add('Credential', $Credential)
        } #end if

        Write-Verbose -Message 'Starting DNS server address retrieval from remote computers'

    } #end Begin

    process {

        # Calculate total for progress bar (only on first pass)
        if ($TotalComputers -eq 0) {
            $TotalComputers = $ComputerName.Count
        } #end if

        foreach ($Computer in $ComputerName) {

            $i++

            # Clean up computer name (remove domain suffix if present, trim whitespace)
            $CleanComputerName = $Computer.Trim().Split('.')[0]

            $SplatProgress = @{
                Activity        = 'Retrieving DNS server addresses'
                Status          = ('Processing {0} ({1} of {2})' -f $CleanComputerName, $i, $TotalComputers)
                PercentComplete = (($i / $TotalComputers) * 100)
            }
            Write-Progress @SplatProgress

            Write-Verbose -Message ('Processing computer: {0}' -f $CleanComputerName)

            # Initialize result object for this computer
            $ResultObject = [PSCustomObject]@{
                ComputerName = $CleanComputerName
                IsReachable  = $false
                Interfaces   = $null
                Error        = $null
                Timestamp    = Get-Date
            }

            try {

                # Test connectivity first
                Write-Verbose -Message (
                    'Testing connectivity to {0} with timeout of {1} seconds' -f $CleanComputerName, $TimeoutSeconds
                )

                $Splat = @{
                    ComputerName   = $CleanComputerName
                    Count          = 1
                    TimeoutSeconds = $TimeoutSeconds
                    Quiet          = $true
                    ErrorAction    = 'Stop'
                }

                $IsReachable = Test-Connection @Splat

                if (-not $IsReachable) {

                    Write-Warning -Message ('Computer {0} is not reachable' -f $CleanComputerName)
                    $ResultObject.Error = 'Computer is not reachable'
                    $Results.Add($ResultObject)
                    continue

                } #end if

                $ResultObject.IsReachable = $true
                Write-Verbose -Message ('Computer {0} is reachable' -f $CleanComputerName)

                if ($PSCmdlet.ShouldProcess($CleanComputerName, 'Retrieve DNS server addresses')) {

                    # Build scriptblock for remote execution
                    $ScriptBlock = {
                        param($IncludeIPv6Flag)

                        try {
                            # Get DNS client server addresses
                            $DnsAddresses = Get-DnsClientServerAddress

                            # Filter results
                            $FilteredAddresses = $DnsAddresses | Where-Object {
                                # Exclude empty server addresses
                                $_.ServerAddresses.Count -gt 0 -and
                                # Include IPv6 only if requested
                                ($IncludeIPv6Flag -or $_.AddressFamily -eq 2)
                            }

                            # Build result objects
                            $InterfaceResults = foreach ($Interface in $FilteredAddresses) {
                                [PSCustomObject]@{
                                    InterfaceAlias  = $Interface.InterfaceAlias
                                    InterfaceIndex  = $Interface.InterfaceIndex
                                    AddressFamily   = if ($Interface.AddressFamily -eq 2) {
                                        'IPv4'
                                    } else {
                                        'IPv6'
                                    }
                                    ServerAddresses = $Interface.ServerAddresses -join ', '
                                }
                            }

                            return $InterfaceResults

                        } catch {
                            throw ('Failed to retrieve DNS addresses: {0}' -f $_.Exception.Message)
                        } #end try-catch
                    }

                    # Prepare Invoke-Command parameters
                    $SplatInvoke['ComputerName'] = $CleanComputerName
                    $SplatInvoke['ScriptBlock'] = $ScriptBlock
                    $SplatInvoke['ArgumentList'] = @($IncludeIPv6.IsPresent)
                    $SplatInvoke['ErrorAction'] = 'Stop'

                    Write-Verbose -Message ('Invoking remote command on {0}' -f $CleanComputerName)

                    # Execute remote command
                    $RemoteResult = Invoke-Command @SplatInvoke

                    if ($RemoteResult) {

                        $ResultObject.Interfaces = $RemoteResult
                        Write-Verbose -Message ('Successfully retrieved DNS addresses from {0}' -f $CleanComputerName)

                    } else {

                        Write-Warning -Message ('No DNS server addresses found on {0}' -f $CleanComputerName)
                        $ResultObject.Error = 'No DNS server addresses configured'

                    } #end if-else

                } #end if ShouldProcess

            } catch [System.Management.Automation.Remoting.PSRemotingTransportException] {

                Write-Warning -Message ('PowerShell remoting failed for {0}: {1}' -f $CleanComputerName, $_.Exception.Message)
                $ResultObject.Error = 'PowerShell remoting not available or access denied'

            } catch [System.UnauthorizedAccessException] {

                Write-Warning -Message ('Access denied to {0}' -f $CleanComputerName)
                $ResultObject.Error = 'Access denied'

            } catch {

                Write-Error -Message ('Error processing {0}: {1}' -f $CleanComputerName, $_.Exception.Message)
                $ResultObject.Error = $_.Exception.Message

            } #end try-catch

            # Add result to collection
            $Results.Add($ResultObject)

        } #end ForEach

    } #end Process

    end {

        Write-Progress -Activity 'Retrieving DNS server addresses' -Completed

        Write-Verbose -Message ('Processed {0} computers' -f $Results.Count)
        Write-Verbose -Message ('Successful: {0}, Failed: {1}' -f
            ($Results | Where-Object { $_.Interfaces }).Count,
            ($Results | Where-Object { $_.Error }).Count
        )

        # Display function footer if variables exist
        if ($null -ne $Variables -and
            $null -ne $Variables.FooterHousekeeping) {

            $txt = ($Variables.FooterHousekeeping -f $MyInvocation.InvocationName,
                'retrieving DNS server addresses from remote computers.'
            )
            Write-Verbose -Message $txt
        } #end If

        # Return results
        return $Results

    } #end End

} #end function Get-RemoteDnsServerAddress
