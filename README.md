# PSApplicationAlias
Defining aliases for external commands with options for PowerShell

PSApplicationAlias is a lightweight PowerShell utility that enables defining aliases
for external commands with additional options, overcoming the limitations of Set-Alias.

## Usage

### 1. dot-source the [AppAlias.ps1](AppAlias.ps1) in `$PROFILE`

```powershell
. .\path\to\AppAlias.ps1
```

### 2. Set aliases using `Set-ApplicationAlias`

Some built-in aliases (such as `ls`, `dir`, `cd`) are defined with the **AllScope** option.
These aliases cannot be overwritten directly in an interactive session.
Please remove them first in your `$PROFILE` before defining your own alias.

```powershell
# Remove built-in alias (AllScope) before redefining
Remove-Item Alias:ls

Set-ApplicationAlias ls '& "C:\Program Files\coreutils\bin\ls.exe" --color -F'
```
