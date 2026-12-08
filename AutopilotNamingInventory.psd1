@{
    RootModule = 'AutopilotNamingInventory.psm1'
    ModuleVersion = '1.0.0'
    GUID = 'b3f2c9a4-7d61-4e28-9f0a-2c5d8e1b6a74'
    Author = 'Cedric Perion'
    Copyright = '(c) 2026 Cedric Perion'
    Description = 'Inventaire en lecture seule des profils de deploiement Windows Autopilot et de la dependance aux modeles de nommage.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @('Get-AutopilotNamingInventory')
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    PrivateData = @{
        PSData = @{
            Tags = @('Intune', 'Autopilot', 'Graph', 'Inventory')
            ProjectUri = 'https://trivium365.com/blog/autopilot-device-preparation-inventaire-modeles-nommage/'
        }
    }
}
