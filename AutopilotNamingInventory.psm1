function Get-AutopilotNamingInventory {
    <#
    .SYNOPSIS
        Inventaire en lecture seule des profils de deploiement Windows Autopilot et de la dependance aux modeles de nommage.
    .DESCRIPTION
        Get-AutopilotNamingInventory interroge Microsoft Graph en lecture seule. La fonction liste les profils de
        deploiement Windows Autopilot, signale ceux qui definissent un modele de nom, enumere leurs affectations sous
        forme d'identifiants de groupes puis compte les appareils Autopilot enregistres regroupes par group tag.
        Elle retourne un objet PowerShell. Aucune modification n'est faite dans le locataire. Les seules ecritures
        sont des fichiers locaux declenches par -OutputFolder ou -HtmlReportPath et couverts par -WhatIf.
    .PARAMETER OutputFolder
        Dossier local ou ecrire deux fichiers CSV horodates : un pour les profils et un pour le resume par group tag.
        Le dossier est cree au besoin. Facultatif.
    .PARAMETER SkipDevices
        Ignore l'inventaire des appareils Autopilot. Utile pour un premier passage rapide sur un gros parc.
    .PARAMETER HtmlReportPath
        Chemin d'un rapport HTML simple a generer a partir des memes donnees. Facultatif.
    .EXAMPLE
        Get-AutopilotNamingInventory

        Retourne l'inventaire complet sous forme d'objet PowerShell sans rien ecrire sur le disque.
    .EXAMPLE
        Get-AutopilotNamingInventory -OutputFolder 'C:\Temp\Autopilot' -WhatIf

        Montre les fichiers CSV qui seraient ecrits sans rien creer sur le disque.
    .OUTPUTS
        pscustomobject
    .NOTES
        Modules requis : Microsoft.Graph.Authentication, Microsoft.Graph.Beta.DeviceManagement.Enrollment
        Permission deleguee minimale : DeviceManagementServiceConfig.Read.All
        Les cmdlets utilisees passent par le point de terminaison de preversion (beta) de Microsoft Graph.
        Cet outil est en lecture seule cote locataire. Les seules ecritures sont des fichiers locaux.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [string]$OutputFolder,

        [Parameter()]
        [switch]$SkipDevices,

        [Parameter()]
        [string]$HtmlReportPath
    )

    Import-Module -Name Microsoft.Graph.Authentication -ErrorAction Stop
    Import-Module -Name Microsoft.Graph.Beta.DeviceManagement.Enrollment -ErrorAction Stop

    $null = Connect-MgGraph -Scopes 'DeviceManagementServiceConfig.Read.All' -NoWelcome -ErrorAction Stop

    try {
        $deploymentProfiles = Get-MgBetaDeviceManagementWindowsAutopilotDeploymentProfile -All -ErrorAction Stop

        $profileReport = foreach ($deploymentProfile in $deploymentProfiles) {
            $assignments = @(Get-MgBetaDeviceManagementWindowsAutopilotDeploymentProfileAssignment -WindowsAutopilotDeploymentProfileId $deploymentProfile.Id -All -ErrorAction Stop)

            $targets = foreach ($assignment in $assignments) {
                $targetType = $assignment.Target.AdditionalProperties['@odata.type'] -replace '#microsoft.graph.', ''
                $groupId = $assignment.Target.AdditionalProperties['groupId']
                if ($groupId) {
                    '{0} ({1})' -f $groupId, $targetType
                }
                else {
                    $targetType
                }
            }

            [pscustomobject]@{
                Profil = $deploymentProfile.DisplayName
                ProfilId = $deploymentProfile.Id
                ModeleNom = $deploymentProfile.DeviceNameTemplate
                UtiliseModeleNom = -not [string]::IsNullOrWhiteSpace($deploymentProfile.DeviceNameTemplate)
                NombreAffectations = $assignments.Count
                Cibles = ($targets -join '; ')
                DerniereModification = $deploymentProfile.LastModifiedDateTime
            }
        }

        $deviceSummary = @()
        $deviceCount = 0
        if (-not $SkipDevices) {
            $devices = Get-MgBetaDeviceManagementWindowsAutopilotDeviceIdentity -All -ErrorAction Stop
            $deviceCount = @($devices).Count

            $deviceSummary = $devices |
                Group-Object -Property { if ($_.GroupTag) { $_.GroupTag } else { '(aucun group tag)' } } |
                ForEach-Object {
                    [pscustomobject]@{
                        GroupTag = $_.Name
                        Appareils = $_.Count
                        Inscrits = @($_.Group | Where-Object { "$($_.EnrollmentState)" -eq 'enrolled' }).Count
                        ProfilAffecte = @($_.Group | Where-Object { "$($_.DeploymentProfileAssignmentStatus)" -like 'assigned*' }).Count
                    }
                } |
                Sort-Object -Property Appareils -Descending
        }

        $withTemplate = @($profileReport | Where-Object { $_.UtiliseModeleNom })

        Write-Verbose -Message ('Profils Autopilot detectes : {0}' -f @($profileReport).Count)
        Write-Verbose -Message ('Profils avec modele de nom : {0}' -f $withTemplate.Count)
        if (-not $SkipDevices) {
            Write-Verbose -Message ('Appareils Autopilot enregistres : {0}' -f $deviceCount)
        }

        if ($OutputFolder) {
            if (-not (Test-Path -LiteralPath $OutputFolder)) {
                if ($PSCmdlet.ShouldProcess($OutputFolder, 'Creer le dossier de sortie')) {
                    $null = New-Item -Path $OutputFolder -ItemType Directory -Force
                }
            }
            $stamp = Get-Date -Format 'yyyyMMdd-HHmm'
            $profilePath = Join-Path -Path $OutputFolder -ChildPath ('autopilot-profils-{0}.csv' -f $stamp)
            if ($PSCmdlet.ShouldProcess($profilePath, 'Exporter le rapport des profils')) {
                $profileReport | Export-Csv -LiteralPath $profilePath -NoTypeInformation -Encoding UTF8
            }
            if (-not $SkipDevices) {
                $groupPath = Join-Path -Path $OutputFolder -ChildPath ('autopilot-grouptags-{0}.csv' -f $stamp)
                if ($PSCmdlet.ShouldProcess($groupPath, 'Exporter le resume par group tag')) {
                    $deviceSummary | Export-Csv -LiteralPath $groupPath -NoTypeInformation -Encoding UTF8
                }
            }
        }

        if ($HtmlReportPath) {
            if ($PSCmdlet.ShouldProcess($HtmlReportPath, 'Ecrire le rapport HTML')) {
                $style = '<title>Inventaire Autopilot</title><style>body{font-family:Segoe UI,Arial,sans-serif}table{border-collapse:collapse;margin-bottom:1em}td,th{border:1px solid #cccccc;padding:4px 8px;text-align:left}</style>'
                $profilesFragment = $profileReport |
                    ConvertTo-Html -Property Profil, ModeleNom, UtiliseModeleNom, NombreAffectations, Cibles -PreContent '<h2>Profils de deploiement Autopilot</h2>' -Fragment
                $groupsFragment = $deviceSummary |
                    ConvertTo-Html -PreContent '<h2>Appareils Autopilot par group tag</h2>' -Fragment
                $document = ConvertTo-Html -Head $style -Body ($profilesFragment + $groupsFragment)
                $document | Out-File -LiteralPath $HtmlReportPath -Encoding utf8
            }
        }

        [pscustomobject]@{
            ProfilsTotal = @($profileReport).Count
            ProfilsAvecModele = $withTemplate.Count
            AppareilsTotal = $deviceCount
            Profils = $profileReport
            GroupTags = $deviceSummary
        }
    }
    finally {
        $null = Disconnect-MgGraph -ErrorAction SilentlyContinue
    }
}

Export-ModuleMember -Function 'Get-AutopilotNamingInventory'
