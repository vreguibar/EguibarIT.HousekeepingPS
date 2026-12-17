function Start-ArcServerOnboarding {

    <#
        .SYNOPSIS
            Onboards the local Windows Server to Azure Arc (Connected Machine) in an idempotent and secure way.

        .DESCRIPTION
            The Start-ArcServerOnboarding function installs the Azure Connected Machine Agent (azcmagent) when required
            and connects the local server to Azure Arc using a Service Principal. It is idempotent (detects an existing
            connection), supports safe execution with ShouldProcess (-WhatIf/-Confirm), and handles optional proxy and
            tags. No secrets are hard-coded; supply a PSCredential where the UserName is the App Registration (Client)
            ID and the Password is its client secret.

        .PARAMETER TenantId
            Azure Active Directory tenant ID (GUID) where the connected machine resource will be associated.

        .PARAMETER SubscriptionId
            Azure subscription ID (GUID) that will own the connected machine resource.

        .PARAMETER ResourceGroup
            Azure resource group name to place the connected machine resource in.

        .PARAMETER Location
            Azure region (e.g., 'westeurope') for the connected machine resource.

        .PARAMETER ServicePrincipalCredential
            PSCredential with UserName = Service Principal (App Registration) ID and Password = secret.

        .PARAMETER Cloud
            Azure cloud environment. Defaults to 'AzureCloud'.

        .PARAMETER Tags
            Optional tags to apply to the connected machine. Provide as a hashtable: @{ key = 'value' }.

        .PARAMETER Proxy
            Optional HTTP(S) proxy URL (e.g., 'http://proxy:8080'). Will be passed to download and connect steps.
            When specified with NoProxy, uses the 'WithProxy' parameter set.

        .PARAMETER NoProxy
            Optional comma-separated list of addresses to bypass proxy (e.g., '.company.local,10.,172.').
            Only available when Proxy parameter is specified (requires 'WithProxy' parameter set).
            When using this parameter, Proxy becomes mandatory.

        .PARAMETER AgentInstallerPath
            Optional path to a pre-downloaded installer (MSI or PS1). If not supplied, the official installer script
            will be downloaded from Microsoft.

        .PARAMETER SkipInstall
            Skip installing the agent if it's not already present.

        .PARAMETER ForceReconnect
            If the machine is already connected, forces a disconnect followed by a reconnect.

        .PARAMETER CorrelationId
            Optional correlation ID for tracking. If not specified, a new GUID is generated.

        .EXAMPLE
            Start-ArcServerOnboarding -TenantId '00000000-0000-0000-0000-000000000000' `
                -SubscriptionId '11111111-1111-1111-1111-111111111111' `
                -ResourceGroup 'RG_Arc' -Location 'westeurope' `
                -ServicePrincipalCredential (Get-Credential) -Verbose

            Installs azcmagent if needed and connects this server to Azure Arc.

        .EXAMPLE
            $Tags = @{ environment = 'prod'; role = 'domaincontroller' }
            Start-ArcServerOnboarding -TenantId '00000000-0000-0000-0000-000000000000' `
                -SubscriptionId '11111111-1111-1111-1111-111111111111' `
                -ResourceGroup 'RG_Arc' -Location 'westeurope' `
                -ServicePrincipalCredential $spCred -Tags $Tags `
                -Proxy 'http://proxy.company.local:9400' `
                -NoProxy '.company.local,10.,172.' `
                -Verbose -WhatIf

            Demonstrates behavior with tags, proxy with no-proxy bypass list, and WhatIf.

        .INPUTS
            None

        .OUTPUTS
            [PSCustomObject]
            Returns an object with properties: Installed, Connected, Action, CorrelationId.

        .NOTES
            Used Functions:
                Name                                       ║ Module/Namespace
                ════════════════════════════════════════════╬══════════════════════════════
                Test-Path                                   ║ Microsoft.PowerShell.Management
                Start-Process                               ║ Microsoft.PowerShell.Management
                Invoke-WebRequest                           ║ Microsoft.PowerShell.Utility
                Join-Path                                   ║ Microsoft.PowerShell.Management
                Get-Date                                    ║ Microsoft.PowerShell.Utility
                Write-Progress                              ║ Microsoft.PowerShell.Utility
                Write-Verbose                               ║ Microsoft.PowerShell.Utility
                Write-Error                                 ║ Microsoft.PowerShell.Utility
                Get-FunctionDisplay                         ║ EguibarIT.HousekeepingPS

        .NOTES
            Version:         1.0
            DateModified:    21/Oct/2025
            LastModifiedBy:  Vicente Rodriguez Eguibar
                          vicente@eguibarit.com
                          Eguibar IT
                          http://www.eguibarit.com

        .LINK
            https://learn.microsoft.com/azure/azure-arc/servers/

        .COMPONENT
            Azure Arc Onboarding

        .ROLE
            Tiering Administration

        .FUNCTIONALITY
            Installs and connects Azure Connected Machine Agent (azcmagent) for Azure Arc onboarding.
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'High',
        DefaultParameterSetName = 'NoProxy'
    )]
    [OutputType([PSCustomObject])]

    param(
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Azure AD tenant ID (GUID)',
            Position = 0 )]
        [ValidatePattern('^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$')]
        [ValidateNotNullOrEmpty()]
        [string]
        $TenantId,

        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Azure subscription ID (GUID)',
            Position = 1 )]
        [ValidatePattern('^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$')]
        [ValidateNotNullOrEmpty()]
        [string]
        $SubscriptionId,

        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Azure resource group name',
            Position = 2 )]
        [ValidateNotNullOrEmpty()]
        [string]
        $ResourceGroup,

        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Azure region (e.g., westeurope)',
            Position = 3 )]
        [ValidateNotNullOrEmpty()]
        [string]
        $Location,

        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'PSCredential with UserName = App (Client) ID and Password = client secret',
            Position = 4 )]
        [ValidateNotNull()]
        [System.Management.Automation.PSCredential]
        $ServicePrincipalCredential,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Azure cloud environment',
            Position = 5 )]
        [PSDefaultValue(
            Help = 'Default is AzureCloud',
            Value = 'AzureCloud' )]
        [ValidateSet('AzureCloud', 'AzureUSGovernment', 'AzureChinaCloud', 'AzureGermanCloud')]
        [string]
        $Cloud = 'AzureCloud',

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Hashtable of tags to apply (e.g., @{ environment = ''prod'' })',
            Position = 6 )]
        [hashtable]
        $Tags,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Proxy URL (http or https)',
            Position = 7,
            ParameterSetName = 'NoProxy' )]
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Proxy URL (http or https)',
            Position = 7,
            ParameterSetName = 'WithProxy' )]
        [ValidatePattern('^(http|https)://')]
        [string]
        $Proxy,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Comma-separated list of addresses to bypass proxy (e.g., ".company.local,10.,172.")',
            Position = 8,
            ParameterSetName = 'WithProxy' )]
        [string]
        $NoProxy,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Path to pre-downloaded agent installer (MSI or PS1)',
            Position = 9 )]
        [ValidateScript({ Test-Path -Path $_ })]
        [string]
        $AgentInstallerPath,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Skip installing the agent',
            Position = 10 )]
        [switch]
        $SkipInstall,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Force disconnect and reconnect if already connected',
            Position = 11 )]
        [switch]
        $ForceReconnect,

        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            ValueFromRemainingArguments = $true,
            HelpMessage = 'Optional correlation ID (GUID)',
            Position = 12 )]
        [PSDefaultValue(Help = 'Generated if not provided')]
        [Guid]
        $CorrelationId
    )

    begin {

        Set-StrictMode -Version Latest

        if (-not $PSBoundParameters.ContainsKey('CorrelationId')) {
            $CorrelationId = [Guid]::NewGuid()
        } #end If

        # Display function header if variables exist
        if ($null -ne $Variables -and $null -ne $Variables.HeaderHousekeeping) {
            $txt = ($Variables.HeaderHousekeeping -f
                (Get-Date).ToString('dd/MMM/yyyy'),
                $MyInvocation.Mycommand,
                (Get-FunctionDisplay -Hashtable $PsBoundParameters -Verbose:$False)
            )
            Write-Verbose -Message $txt
        } #end If

        ##############################
        # Variables Definition
        [hashtable]$SplatProgress = [hashtable]::New([StringComparer]::OrdinalIgnoreCase)
        [boolean]$Installed = $false
        [boolean]$Connected = $false
        [string]$Action = 'None'
        [string]$AzcmExe = ('{0}\AzureConnectedMachineAgent\azcmagent.exe' -f $env:ProgramW6432)

        # Admin rights validation (allow -WhatIf to pass without error)
        $currentIdentity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $currentPrincipal = [Security.Principal.WindowsPrincipal] $currentIdentity
        $IsAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        if (-not $IsAdmin -and -not $WhatIfPreference) {
            Write-Error -ErrorAction Stop -Message (
                'Administrator privileges are required to install/connect the Azure Connected Machine Agent.'
            )
        } #end If

        # Ensure TLS 1.2 for downloads
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072

        function Invoke-ProcCaptureOutput {
            param(
                [Parameter(Mandatory = $true)] [string] $FilePath,
                [Parameter(Mandatory = $true)] [string] $Arguments
            )
            $tmp = [System.IO.Path]::GetTempFileName()
            try {
                $psStart = @{
                    FilePath               = $FilePath
                    ArgumentList           = $Arguments
                    NoNewWindow            = $true
                    Wait                   = $true
                    RedirectStandardOutput = $tmp
                    ErrorAction            = 'Stop'
                }
                Start-Process @psStart | Out-Null
                return (Get-Content -Path $tmp -Raw)
            } finally {
                Remove-Item -Path $tmp -ErrorAction SilentlyContinue
            } #end try-finally
        } #end function Invoke-ProcCaptureOutput

    } #end Begin

    process {

        try {
            # Set proxy environment variables if Proxy is specified
            if ($Proxy) {
                Write-Verbose -Message ('Setting proxy environment variables to {0}' -f $Proxy)
                $env:proxy = $Proxy
                $env:Proxy = $Proxy
                $env:HTTPS_PROXY = $Proxy
                $env:HTTP_PROXY = $Proxy
                $env:ALL_PROXY = $Proxy

                if ($NoProxy) {
                    Write-Verbose -Message ('Setting NO_PROXY environment variable to {0}' -f $NoProxy)
                    $env:NO_PROXY = $NoProxy
                } #end if
            } #end if

            # Progress: check installation
            $SplatProgress = @{
                Activity        = 'Azure Arc Onboarding'
                Status          = 'Checking agent installation'
                PercentComplete = 10
            }
            Write-Progress @SplatProgress

            if (Test-Path -Path $AzcmExe) {

                $Installed = $true
                Write-Verbose -Message 'Azure Connected Machine Agent already installed.'

            } elseif (-not $SkipInstall) {

                if ($PSCmdlet.ShouldProcess('LocalMachine', 'Install Azure Connected Machine Agent')) {

                    # Download or use provided installer
                    [string]$InstallerPath = $AgentInstallerPath
                    [bool]$InstallerIsScript = $false

                    if (-not $InstallerPath) {
                        $InstallerPath = Join-Path -Path $env:TEMP -ChildPath 'install_windows_azcmagent.ps1'
                        Write-Verbose -Message ('Downloading installer script to {0}' -f $InstallerPath)
                        $WebSplat = @{
                            Uri             = 'https://aka.ms/azcmagent-windows'
                            UseBasicParsing = $true
                            OutFile         = $InstallerPath
                            ErrorAction     = 'Stop'
                        }
                        if ($Proxy) {
                            $WebSplat['Proxy'] = $Proxy
                        } #end if
                        Invoke-WebRequest @WebSplat
                        $InstallerIsScript = $true

                    } else {

                        $InstallerIsScript = ([IO.Path]::GetExtension($InstallerPath)).ToLowerInvariant() -eq '.ps1'

                    } #end if

                    if ($InstallerIsScript) {

                        $procArgs = @()
                        $procArgs += '-NoProfile'
                        $procArgs += '-ExecutionPolicy Bypass'
                        $procArgs += ('-File "{0}"' -f $InstallerPath)
                        if ($Proxy) {
                            $procArgs += ('-proxy "{0}"' -f $Proxy)
                        }
                        $argLine = ($procArgs -join ' ')

                        $psSplat = @{
                            FilePath     = 'powershell.exe'
                            ArgumentList = $argLine
                            NoNewWindow  = $true
                            Wait         = $true
                            ErrorAction  = 'Stop'
                        }
                        Start-Process @psSplat | Out-Null

                    } else {

                        # MSI install
                        $msiArgs = ('/i "{0}" /qn /norestart' -f $InstallerPath)
                        $psSplat = @{
                            FilePath     = 'msiexec.exe'
                            ArgumentList = $msiArgs
                            NoNewWindow  = $true
                            Wait         = $true
                            ErrorAction  = 'Stop'
                        }
                        Start-Process @psSplat | Out-Null

                    } #end if-else

                    # Verify installation
                    $Installed = Test-Path -Path $AzcmExe
                    if (-not $Installed) {
                        Write-Error -ErrorAction Stop -Message 'Agent installation failed or azcmagent.exe not found.'
                    } #end if

                } #end ShouldProcess
            } #end if-elseif

            # Progress: check connection state
            $SplatProgress = @{
                Activity        = 'Azure Arc Onboarding'
                Status          = 'Checking connection state'
                PercentComplete = 40
            }
            Write-Progress @SplatProgress

            if (Test-Path -Path $AzcmExe -ErrorAction SilentlyContinue) {

                $showOut = Invoke-ProcCaptureOutput -FilePath $AzcmExe -Arguments 'show'
                if ($null -ne $showOut -and $showOut -match 'Connected:\s*(Yes|Y|True)') {

                    $Connected = $true

                } elseif ($null -ne $showOut -and $showOut -match 'Connected:\s*(No|N|False)') {

                    $Connected = $false

                } #end if-elseif

            } #end if

            # Disconnect when already connected and forced
            if ($Connected -and $ForceReconnect) {

                if ($PSCmdlet.ShouldProcess('Azure Arc', 'Disconnect existing connection')) {

                    $Action = 'Disconnect'
                    $discArgs = 'disconnect --force'
                    $psSplat = @{
                        FilePath     = $AzcmExe
                        ArgumentList = $discArgs
                        NoNewWindow  = $true
                        Wait         = $true
                        ErrorAction  = 'Stop'
                    }
                    Start-Process @psSplat | Out-Null
                    $Connected = $false

                } #end ShouldProcess

            } #end if

            # Connect when not connected
            if (-not $Connected) {

                if ($PSCmdlet.ShouldProcess('Azure Arc', 'Connect server')) {

                    $Action = 'Connect'

                    # Build tags string
                    [string]$TagString = $null
                    if ($Tags -and $Tags.Count -gt 0) {
                        $pairs = $Tags.GetEnumerator() | ForEach-Object { '{0}={1}' -f $_.Key, $_.Value }
                        $TagString = ($pairs -join ',')
                    } #end if

                    # Build argument line
                    $connArgs = New-Object System.Collections.Generic.List[string]
                    $connArgs.Add('connect') | Out-Null
                    $connArgs.Add('--service-principal-id') | Out-Null
                    $connArgs.Add(('"{0}"' -f $ServicePrincipalCredential.UserName)) | Out-Null
                    $connArgs.Add('--service-principal-secret') | Out-Null
                    $connArgs.Add(('"{0}"' -f ($ServicePrincipalCredential.GetNetworkCredential().Password))) | Out-Null
                    $connArgs.Add('--resource-group') | Out-Null
                    $connArgs.Add(('"{0}"' -f $ResourceGroup)) | Out-Null
                    $connArgs.Add('--tenant-id') | Out-Null
                    $connArgs.Add(('"{0}"' -f $TenantId)) | Out-Null
                    $connArgs.Add('--location') | Out-Null
                    $connArgs.Add(('"{0}"' -f $Location)) | Out-Null
                    $connArgs.Add('--subscription-id') | Out-Null
                    $connArgs.Add(('"{0}"' -f $SubscriptionId)) | Out-Null
                    $connArgs.Add('--cloud') | Out-Null
                    $connArgs.Add(('"{0}"' -f $Cloud)) | Out-Null
                    $connArgs.Add('--correlation-id') | Out-Null
                    $connArgs.Add(('"{0}"' -f $CorrelationId)) | Out-Null
                    if ($Proxy) {
                        $connArgs.Add('--proxy') | Out-Null
                        $connArgs.Add(('"{0}"' -f $Proxy)) | Out-Null
                    } #end if
                    if ($TagString) {
                        $connArgs.Add('--tags') | Out-Null
                        $connArgs.Add(('"{0}"' -f $TagString)) | Out-Null
                    } #end if

                    $argLine = ($connArgs -join ' ')
                    $psSplat = @{
                        FilePath     = $AzcmExe
                        ArgumentList = $argLine
                        NoNewWindow  = $true
                        Wait         = $true
                        ErrorAction  = 'Stop'
                    }
                    Start-Process @psSplat | Out-Null

                    # Verify connection
                    $showOut = Invoke-ProcCaptureOutput -FilePath $AzcmExe -Arguments 'show'

                    if ($null -ne $showOut -and $showOut -match 'Connected:\s*(Yes|Y|True)') {

                        $Connected = $true

                    } else {

                        Write-Error -ErrorAction Stop -Message 'Connection to Azure Arc appears unsuccessful.'

                    } #end if-else

                } #end ShouldProcess

            } #end if

            # Final progress
            Write-Progress -Activity 'Azure Arc Onboarding' -Completed

            # Return result
            [PSCustomObject]@{
                Installed     = $Installed
                Connected     = $Connected
                Action        = $Action
                CorrelationId = $CorrelationId
            }

        } catch {

            Write-Error -ErrorAction Stop -Message ('Arc onboarding failed: {0}' -f $_.Exception.Message)

        } #end try-catch

    } #end Process

    end {

        # Display function footer if variables exist
        if ($null -ne $Variables -and $null -ne $Variables.FooterHousekeeping) {
            $txt = ($Variables.FooterHousekeeping -f $MyInvocation.InvocationName,
                'onboarding to Azure Arc.'
            )
            Write-Verbose -Message $txt
        } #end If

    } #end End
} #end Function Start-ArcServerOnboarding

