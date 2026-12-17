BeforeAll {
    # Module import and setup
    $ModuleName = 'EguibarIT.HousekeepingPS'
    $FunctionName = 'Get-RemoteDnsServerAddress'
    $PathToManifest = [System.IO.Path]::Combine('..', '..', $ModuleName, "$ModuleName.psd1")

    Import-Module -Name $PathToManifest -Force

    # Define test variables
    $TestComputer = 'TestServer01'
    $TestComputers = @('TestServer01', 'TestServer02', 'TestServer03')

    # Mock Test-Connection
    Mock -CommandName Test-Connection -MockWith {
        param($ComputerName)
        # Return true for TestServer01 and TestServer02, false for TestServer03
        return $ComputerName -in @('TestServer01', 'TestServer02')
    }

    # Mock Invoke-Command
    Mock -CommandName Invoke-Command -MockWith {
        param($ComputerName)

        if ($ComputerName -eq 'TestServer01') {
            return @(
                [PSCustomObject]@{
                    InterfaceAlias  = 'Ethernet'
                    InterfaceIndex  = 12
                    AddressFamily   = 'IPv4'
                    ServerAddresses = '8.8.8.8, 8.8.4.4'
                }
            )
        } elseif ($ComputerName -eq 'TestServer02') {
            return @(
                [PSCustomObject]@{
                    InterfaceAlias  = 'Ethernet 2'
                    InterfaceIndex  = 15
                    AddressFamily   = 'IPv4'
                    ServerAddresses = '1.1.1.1, 1.0.0.1'
                },
                [PSCustomObject]@{
                    InterfaceAlias  = 'Ethernet 2'
                    InterfaceIndex  = 15
                    AddressFamily   = 'IPv6'
                    ServerAddresses = '2001:4860:4860::8888'
                }
            )
        } else {
            return $null
        }
    }
}

Describe 'Get-RemoteDnsServerAddress' {

    Context 'Parameter Validation' {
        BeforeAll {
            $Command = Get-Command -Name $FunctionName
        }

        It 'Should have the correct parameter attributes' {
            $Command | Should -HaveParameter -ParameterName 'ComputerName' -Mandatory
            $Command.Parameters['ComputerName'].Attributes.ValueFromPipeline | Should -BeTrue
            $Command.Parameters['ComputerName'].Attributes.ValueFromPipelineByPropertyName | Should -BeTrue
        }

        It 'Should have Credential parameter' {
            $Command | Should -HaveParameter -ParameterName 'Credential' -Type ([System.Management.Automation.PSCredential])
        }

        It 'Should have TimeoutSeconds parameter with default value' {
            $Command | Should -HaveParameter -ParameterName 'TimeoutSeconds' -Type ([Int])
            $Command.Parameters['TimeoutSeconds'].Attributes.Where({ $_ -is [System.Management.Automation.PSDefaultValueAttribute] }) | Should -Not -BeNullOrEmpty
        }

        It 'Should have IncludeIPv6 switch parameter' {
            $Command | Should -HaveParameter -ParameterName 'IncludeIPv6' -Type ([Switch])
        }

        It 'Should validate input parameters' {
            { & $FunctionName -ComputerName '' } | Should -Throw
            { & $FunctionName -ComputerName $null } | Should -Throw
        }

        It 'Should accept pipeline input by property name' {
            $testInput = [PSCustomObject]@{ DNSHostName = $TestComputer }
            { $testInput | & $FunctionName } | Should -Not -Throw
        }

        It 'Should accept pipeline input by value' {
            { $TestComputer | & $FunctionName } | Should -Not -Throw
        }

        It 'Should accept array of computer names' {
            { & $FunctionName -ComputerName $TestComputers } | Should -Not -Throw
        }
    }

    Context 'Function Documentation' {
        BeforeAll {
            $Help = Get-Help -Name $FunctionName -Full
        }

        It 'Should have proper help documentation' {
            $Help.Synopsis | Should -Not -BeNullOrEmpty
            $Help.Description | Should -Not -BeNullOrEmpty
            $Help.Examples.Count | Should -BeGreaterThan 0
        }

        It 'Should have parameter descriptions' {
            $Help.Parameters.Parameter.Count | Should -BeGreaterThan 0
            ($Help.Parameters.Parameter | Where-Object { $_.Name -eq 'ComputerName' }).Description.Text | Should -Not -BeNullOrEmpty
        }

        It 'Should have input and output type documentation' {
            $Help.inputTypes | Should -Not -BeNullOrEmpty
            $Help.returnValues | Should -Not -BeNullOrEmpty
        }

        It 'Should have at least 3 examples' {
            $Help.Examples.Example.Count | Should -BeGreaterOrEqual 3
        }

        It 'Should have notes section with version information' {
            $Help.AlertSet.Alert.Text | Should -Match 'Version:'
            $Help.AlertSet.Alert.Text | Should -Match 'DateModified:'
        }
    }

    Context 'Functionality - Single Computer' {

        It 'Should return result object for a single computer' {
            $Result = & $FunctionName -ComputerName $TestComputer
            $Result | Should -Not -BeNullOrEmpty
            $Result.Count | Should -Be 1
        }

        It 'Should return correct properties' {
            $Result = & $FunctionName -ComputerName $TestComputer
            $Result[0].PSObject.Properties.Name | Should -Contain 'ComputerName'
            $Result[0].PSObject.Properties.Name | Should -Contain 'IsReachable'
            $Result[0].PSObject.Properties.Name | Should -Contain 'Interfaces'
            $Result[0].PSObject.Properties.Name | Should -Contain 'Error'
            $Result[0].PSObject.Properties.Name | Should -Contain 'Timestamp'
        }

        It 'Should mark reachable computer as reachable' {
            $Result = & $FunctionName -ComputerName $TestComputer
            $Result[0].IsReachable | Should -Be $true
        }

        It 'Should retrieve DNS addresses for reachable computer' {
            $Result = & $FunctionName -ComputerName $TestComputer
            $Result[0].Interfaces | Should -Not -BeNullOrEmpty
            $Result[0].Interfaces[0].ServerAddresses | Should -Not -BeNullOrEmpty
        }

        It 'Should call Test-Connection with correct parameters' {
            & $FunctionName -ComputerName $TestComputer
            Should -Invoke -CommandName Test-Connection -Times 1 -Exactly -ParameterFilter {
                $ComputerName -eq $TestComputer -and $Count -eq 1
            }
        }

        It 'Should call Invoke-Command for reachable computer' {
            & $FunctionName -ComputerName $TestComputer
            Should -Invoke -CommandName Invoke-Command -Times 1 -Exactly -ParameterFilter {
                $ComputerName -eq $TestComputer
            }
        }
    }

    Context 'Functionality - Multiple Computers' {

        It 'Should process multiple computers' {
            $Result = & $FunctionName -ComputerName $TestComputers
            $Result.Count | Should -Be 3
        }

        It 'Should handle mix of reachable and unreachable computers' {
            $Result = & $FunctionName -ComputerName $TestComputers
            ($Result | Where-Object { $_.IsReachable }).Count | Should -Be 2
            ($Result | Where-Object { -not $_.IsReachable }).Count | Should -Be 1
        }

        It 'Should populate error message for unreachable computers' {
            $Result = & $FunctionName -ComputerName $TestComputers
            $UnreachableResult = $Result | Where-Object { -not $_.IsReachable }
            $UnreachableResult.Error | Should -Not -BeNullOrEmpty
        }

        It 'Should retrieve DNS for all reachable computers' {
            $Result = & $FunctionName -ComputerName $TestComputers
            $ReachableResults = $Result | Where-Object { $_.IsReachable }
            foreach ($ReachableResult in $ReachableResults) {
                $ReachableResult.Interfaces | Should -Not -BeNullOrEmpty
            }
        }
    }

    Context 'Pipeline Support' {

        It 'Should accept pipeline input from array' {
            $Result = $TestComputers | & $FunctionName
            $Result.Count | Should -Be 3
        }

        It 'Should accept pipeline input from objects with Name property' {
            $Objects = $TestComputers | ForEach-Object {
                [PSCustomObject]@{ Name = $_ }
            }
            $Result = $Objects | & $FunctionName
            $Result.Count | Should -Be 3
        }

        It 'Should accept pipeline input from objects with DNSHostName property' {
            $Objects = $TestComputers | ForEach-Object {
                [PSCustomObject]@{ DNSHostName = $_ }
            }
            $Result = $Objects | & $FunctionName
            $Result.Count | Should -Be 3
        }

        It 'Should accept pipeline input from objects with CN property' {
            $Objects = $TestComputers | ForEach-Object {
                [PSCustomObject]@{ CN = $_ }
            }
            $Result = $Objects | & $FunctionName
            $Result.Count | Should -Be 3
        }
    }

    Context 'Error Handling' {

        It 'Should handle unreachable computers gracefully' {
            $Result = & $FunctionName -ComputerName 'TestServer03' -ErrorAction SilentlyContinue
            $Result | Should -Not -BeNullOrEmpty
            $Result.IsReachable | Should -Be $false
            $Result.Error | Should -Not -BeNullOrEmpty
        }

        It 'Should not call Invoke-Command for unreachable computers' {
            Mock -CommandName Invoke-Command -MockWith { throw 'Should not be called' }
            { & $FunctionName -ComputerName 'TestServer03' -ErrorAction SilentlyContinue } | Should -Not -Throw
        }

        It 'Should handle remoting errors' {
            Mock -CommandName Invoke-Command -MockWith {
                throw [System.Management.Automation.Remoting.PSRemotingTransportException]::new('Remoting failed')
            }

            $Result = & $FunctionName -ComputerName $TestComputer -ErrorAction SilentlyContinue
            $Result.Error | Should -Match 'remoting'
        }

        It 'Should handle access denied errors' {
            Mock -CommandName Invoke-Command -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }

            $Result = & $FunctionName -ComputerName $TestComputer -ErrorAction SilentlyContinue
            $Result.Error | Should -Match 'Access denied'
        }

        It 'Should handle general errors appropriately' {
            Mock -CommandName Invoke-Command -MockWith {
                throw 'General error'
            }

            { & $FunctionName -ComputerName $TestComputer } | Should -Throw
        }
    }

    Context 'IncludeIPv6 Parameter' {

        It 'Should accept IncludeIPv6 switch' {
            { & $FunctionName -ComputerName $TestComputer -IncludeIPv6 } | Should -Not -Throw
        }

        It 'Should pass IncludeIPv6 flag to remote scriptblock' {
            & $FunctionName -ComputerName $TestComputer -IncludeIPv6
            Should -Invoke -CommandName Invoke-Command -Times 1 -Exactly -ParameterFilter {
                $ArgumentList[0] -eq $true
            }
        }
    }

    Context 'ShouldProcess Support' {

        It 'Should support WhatIf' {
            { & $FunctionName -ComputerName $TestComputer -WhatIf } | Should -Not -Throw
        }

        It 'Should not execute Invoke-Command with WhatIf' {
            Mock -CommandName Invoke-Command -MockWith { throw 'Should not be called with WhatIf' }
            { & $FunctionName -ComputerName $TestComputer -WhatIf } | Should -Not -Throw
        }
    }

    Context 'Credential Support' {

        It 'Should accept credential parameter' {
            $SecurePassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force
            $TestCredential = [System.Management.Automation.PSCredential]::new('TestUser', $SecurePassword)

            { & $FunctionName -ComputerName $TestComputer -Credential $TestCredential } | Should -Not -Throw
        }

        It 'Should pass credentials to Invoke-Command' {
            $SecurePassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force
            $TestCredential = [System.Management.Automation.PSCredential]::new('TestUser', $SecurePassword)

            & $FunctionName -ComputerName $TestComputer -Credential $TestCredential
            Should -Invoke -CommandName Invoke-Command -Times 1 -Exactly -ParameterFilter {
                $null -ne $Credential
            }
        }
    }

    Context 'Computer Name Handling' {

        It 'Should strip domain suffix from computer name' {
            $Result = & $FunctionName -ComputerName 'TestServer01.domain.com'
            $Result.ComputerName | Should -Be 'TestServer01'
        }

        It 'Should trim whitespace from computer names' {
            $Result = & $FunctionName -ComputerName '  TestServer01  '
            $Result.ComputerName | Should -Be 'TestServer01'
        }
    }

    Context 'Performance' {

        It 'Should complete within acceptable time for single computer' {
            $Threshold = 5
            $Measure = Measure-Command {
                & $FunctionName -ComputerName $TestComputer
            }

            $Measure.TotalSeconds | Should -BeLessThan $Threshold
        }

        It 'Should complete within acceptable time for multiple computers' {
            $Threshold = 10
            $Measure = Measure-Command {
                & $FunctionName -ComputerName $TestComputers
            }

            $Measure.TotalSeconds | Should -BeLessThan $Threshold
        }
    }

    Context 'Output Format' {

        It 'Should return PSCustomObject' {
            $Result = & $FunctionName -ComputerName $TestComputer
            $Result[0] | Should -BeOfType [PSCustomObject]
        }

        It 'Should include timestamp in results' {
            $Result = & $FunctionName -ComputerName $TestComputer
            $Result[0].Timestamp | Should -BeOfType [DateTime]
            $Result[0].Timestamp | Should -BeGreaterThan (Get-Date).AddMinutes(-1)
        }

        It 'Should format DNS addresses correctly' {
            $Result = & $FunctionName -ComputerName $TestComputer
            $Result[0].Interfaces[0].ServerAddresses | Should -Match '\d+\.\d+\.\d+\.\d+'
        }
    }

    Context 'Edge Cases' {

        It 'Should handle single element array' {
            $Result = & $FunctionName -ComputerName @($TestComputer)
            $Result.Count | Should -Be 1
        }

        It 'Should handle empty DNS results' {
            Mock -CommandName Invoke-Command -MockWith { return $null }
            $Result = & $FunctionName -ComputerName $TestComputer -ErrorAction SilentlyContinue
            $Result.Interfaces | Should -BeNullOrEmpty
            $Result.Error | Should -Not -BeNullOrEmpty
        }
    }
}

AfterAll {
    Remove-Module -Name $ModuleName -Force -ErrorAction SilentlyContinue
}
