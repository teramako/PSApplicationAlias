<#
.SYNOPSIS
    Defining an alias for an external command with options

.NOTES
    Aliases configured in this way disable the external command's native binary input and output.

#>

<#
.SYNOPSIS
    Entity function for defining aliases for external commands

.DESCRIPTION
    External commands with aliases are executed via this function.

    **DON'T CALL THIS FUNCTION DIRECTLY**
#>
function Invoke-AliasApplication {
    begin {
        $aliasName = $MyInvocation.InvocationName
        if ($aliasName -eq $MyInvocation.MyCommand.Name) {
            throw "Don't call this function directly."
        }

        $alias = Get-Alias $aliasName
        $info = $alias.Description | ConvertFrom-Json
        $cmdName = $info.Command
        $cmdArgs = $info.Args

        if (-not $cmdName) {
            throw ("Description of '{0}' may be incorrect: {1}" -f $aliasName, $alias.Description);
        }
    }
    end {
        $input | & $cmdName @cmdArgs @args
    }
}

<#
.SYNOPSIS
    Set an alias for an application (external command)

.DESCRIPTION
    Set an aliase specifically for an external command.

    Unlike `Set-Alias`, can configure command options.
    Metadata for the command path and it's arguments are set into the alias's Description as JSON.

    ```
    { "Command": "<Command Path>", "Args": ["<arguments>"] }
    ```

.PARAMETER Name
    The alias name.

.PARAMETER Definition
    The definition of the alias.

    It will work correctly, even if it's only the command name (not full path).
    However, please note that it will be replaced with the full path.
    This means that nested aliases are not allowed.

.PARAMETER Force
    Overwrite even if already exists. (No confirmation)

.NOTES
    Please note that aliases configured in this way disable the external command's native binary input and output.

.EXAMPLE
    PS1> Set-ApplicationAlias ls 'ls --color -F'

.EXAMPLE
    PS1> Set-ApplicationAlias ls '& "C:\Program Files\coreutils\bin\ls.exe" --color -F'

    If the command is a path that contains spaces, set it in the format `& "Command Name" ...`.

#>
function Set-ApplicationAlias {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,
        [Parameter(Mandatory, Position = 1)]
        [string]$Definition,
        [Parameter()]
        [switch] $Force
    )

    $ErrorActionPreference = 'Stop'

    $ast = [System.Management.Automation.Language.Parser]::ParseInput($Definition, [ref]$null, [ref]$null)
    $cmdAst = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true)
    $cmdName = $cmdAst.CommandElements[0].Value
    $cmdArgs = ($cmdAst.CommandElements | Select-Object -Skip 1) | ForEach-Object { $_.ToString() }

    $cmd = (Get-Command -Name $cmdName -CommandType 'Application' | Select-Object -First 1).Definition
    $json = [ordered]@{ Command = $cmd; Args = $cmdArgs -as [string[]] } | ConvertTo-Json -Compress

    $alreadyExistsAlias = Get-Alias $Name -ErrorAction SilentlyContinue
    if ($alreadyExistsAlias) {
        if ($Force -or $PSCmdlet.ShouldContinue(($alreadyExistsAlias | Format-Table DisplayName,Description -HideTableHeaders | Out-String), "Overwrite")) {
            Remove-Item -Force "Alias:${Name}" -Verbose
        } else {
            return
        }
    }

    Write-Verbose ("Set {0} -> {1}" -f $Name, $json)

    Set-Alias -Name $Name -Value Invoke-AliasApplication -Description $json -Scope Global
}

<#
.SYNOPSIS
    Get only application aliases
.PARAMETER Name
    Alias names. (Supports wildcards)
#>
function Get-ApplicationAlias {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.AliasInfo])]
    param(
        [Parameter(Position = 0)]
        [string[]] $Name
    )
    $aliases = if ($Name.Count -gt 0) {
        Get-Alias -Definition Invoke-AliasApplication |
            Where-Object {
                foreach ($n in $Name) {
                    if ($_.Name -like $n) { return $true }
                }
            }
    } else {
        Get-Alias -Definition Invoke-AliasApplication
    }
    $aliases | Select-Object CommandType,DisplayName,Description
}
