$FunctionName = '{{functionName}}'

BeforeAll {
    $ModuleName = 'EguibarIT'
    $PathToManifest = [System.IO.Path]::Combine('..', '..', "$ModuleName.psd1")
    Import-Module -Name $PathToManifest -Force

    $TestDN = 'CN=TestUser,OU=Users,DC=EguibarIT,DC=local'
}

Describe $FunctionName {
    Context 'Parameter validation' {
        It 'Has mandatory Identity parameter' {
            $Command = Get-Command -Name $FunctionName
            $Command | Should -HaveParameter -ParameterName 'Identity' -Mandatory
        }

        It 'Accepts pipeline input when expected' {
            $Command = Get-Command -Name $FunctionName
            $Command.Parameters['Identity'].Attributes.ValueFromPipeline | Should -BeTrue
            $Command.Parameters['Identity'].Attributes.ValueFromPipelineByPropertyName | Should -BeTrue
        }
    } #end Context

    Context 'Function behavior' {
        BeforeEach {
            Mock -CommandName Get-ADObject -MockWith {
                [PSCustomObject]@{
                    DistinguishedName = $TestDN
                    ObjectClass       = 'user'
                    Name              = 'TestUser'
                }
            }
        }

        It 'Returns data for valid identity' {
            $Result = & $FunctionName -Identity $TestDN -PassThru
            $Result | Should -Not -BeNullOrEmpty
        }

        It 'Honors WhatIf for state-changing operations' {
            & $FunctionName -Identity $TestDN -WhatIf
            Should -Invoke -CommandName Get-ADObject -Times 0
        }
    } #end Context

    Context 'Error handling' {
        It 'Handles AD identity not found' {
            Mock -CommandName Get-ADObject -MockWith {
                throw [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException]::new()
            }

            { & $FunctionName -Identity $TestDN -ErrorAction SilentlyContinue } | Should -Not -Throw
        }
    } #end Context

    Context 'Pipeline scenarios' {
        It 'Processes pipeline object input' {
            Mock -CommandName Get-ADObject -MockWith {
                [PSCustomObject]@{
                    DistinguishedName = $TestDN
                    ObjectClass       = 'user'
                }
            }

            $InputObject = [PSCustomObject]@{ Identity = $TestDN }
            { $InputObject | & $FunctionName -PassThru } | Should -Not -Throw
        }
    } #end Context

    Context 'Idempotency for Set/Remove verbs' -Skip:(($FunctionName -notmatch '^(Set|Remove)-')) {
        It 'Can be run twice without unintended side effects' {
            Mock -CommandName Get-ADObject -MockWith {
                [PSCustomObject]@{
                    DistinguishedName = $TestDN
                    ObjectClass       = 'user'
                }
            }

            { & $FunctionName -Identity $TestDN } | Should -Not -Throw
            { & $FunctionName -Identity $TestDN } | Should -Not -Throw
        }
    } #end Context
} #end Describe

AfterAll {
    Remove-Module -Name $ModuleName -Force -ErrorAction SilentlyContinue
}
