function Test-DocsCoverage {
    <#
    .SYNOPSIS
        Validates function help coverage in Docs against Public and Private functions.

    .DESCRIPTION
        Compares function file names in Public and Private folders with markdown help files in Docs.
        Returns missing docs and orphan docs to support documentation cleanup.

    .PARAMETER ModulePath
        Root path of the module.

    .EXAMPLE
        Test-DocsCoverage -ModulePath .

    .OUTPUTS
        [PSCustomObject]
    #>

    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $false,
            ValueFromPipelineByPropertyName = $false,
            Position = 0,
            HelpMessage = 'Root path of the module'
        )]
        [String]
        $ModulePath = '.'
    )

    begin {
        Set-StrictMode -Version Latest

        [String]$PublicPath = Join-Path -Path $ModulePath -ChildPath 'Public'
        [String]$PrivatePath = Join-Path -Path $ModulePath -ChildPath 'Private'
        [String]$DocsPath = Join-Path -Path $ModulePath -ChildPath 'Docs'
    } #end Begin

    process {
        [System.Collections.Generic.HashSet[string]]$FunctionNames = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        [System.Collections.Generic.HashSet[string]]$DocNames = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

        if (Test-Path -Path $PublicPath) {
            Get-ChildItem -Path $PublicPath -Recurse -File -Filter '*.ps1' | ForEach-Object {
                [void]$FunctionNames.Add($_.BaseName)
            }
        } #end If

        if (Test-Path -Path $PrivatePath) {
            Get-ChildItem -Path $PrivatePath -Recurse -File -Filter '*.ps1' | ForEach-Object {
                [void]$FunctionNames.Add($_.BaseName)
            }
        } #end If

        if (Test-Path -Path $DocsPath) {
            Get-ChildItem -Path $DocsPath -File -Filter '*.md' | ForEach-Object {
                if ($_.BaseName -ne 'about_EguibarIT') {
                    [void]$DocNames.Add($_.BaseName)
                }
            }
        } #end If

        [System.Collections.Generic.List[string]]$MissingDocs = [System.Collections.Generic.List[string]]::new()
        foreach ($Name in $FunctionNames) {
            if (-not $DocNames.Contains($Name)) {
                $MissingDocs.Add($Name)
            } #end If
        } #end ForEach

        [System.Collections.Generic.List[string]]$OrphanDocs = [System.Collections.Generic.List[string]]::new()
        foreach ($Name in $DocNames) {
            if (-not $FunctionNames.Contains($Name)) {
                $OrphanDocs.Add($Name)
            } #end If
        } #end ForEach

        $Result = [PSCustomObject]@{
            ModulePath        = (Resolve-Path -Path $ModulePath).Path
            FunctionCount     = $FunctionNames.Count
            DocumentationCount = $DocNames.Count
            MissingDocCount   = $MissingDocs.Count
            OrphanDocCount    = $OrphanDocs.Count
            MissingDocs       = ($MissingDocs | Sort-Object)
            OrphanDocs        = ($OrphanDocs | Sort-Object)
        }

        return $Result
    } #end Process
} #end Function Test-DocsCoverage
