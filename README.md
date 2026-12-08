# AutopilotNamingInventory

AutopilotNamingInventory est un module PowerShell en lecture seule pour Microsoft Intune. Il interroge Microsoft Graph afin de lister vos profils de déploiement Windows Autopilot, de signaler ceux qui définissent un modèle de nom puis de compter vos appareils Autopilot enregistrés par group tag. Il ne modifie rien dans le locataire. Les seules écritures possibles sont des fichiers locaux : deux exports CSV horodatés et un rapport HTML. Chacun reste facultatif.

## Pourquoi maintenant

La newsletter Intune du 18 septembre 2026 publiée par Andrew Taylor présente l'absence de modèle de nommage comme un frein fréquent au passage vers Windows Autopilot Device Preparation. Ce constat décrit la situation telle que l'auteur la voyait à la mi-septembre 2026. Il ne s'agit ni d'une annonce de Microsoft ni d'une limite confirmée par la documentation officielle. Avant de bâtir une décision là-dessus, vérifiez l'état actuel de Device Preparation dans la documentation Microsoft. Cet outil se limite à mesurer votre dépendance actuelle aux modèles de nommage Autopilot pour alimenter cette réflexion.

## Prérequis

- PowerShell 7 de préférence. Windows PowerShell 5.1 convient aussi.
- Modules officiels Microsoft.Graph.Authentication et Microsoft.Graph.Beta.DeviceManagement.Enrollment installés depuis la PowerShell Gallery.
- Permission déléguée minimale : DeviceManagementServiceConfig.Read.All.
- Un compte doté d'un rôle Intune qui permet de lire la configuration d'inscription.
- Selon la configuration du locataire, un administrateur devra peut-être consentir à cette permission pour l'application Microsoft Graph Command Line Tools.

## Installation

```powershell
Install-Module Microsoft.Graph.Authentication, Microsoft.Graph.Beta.DeviceManagement.Enrollment -Scope CurrentUser
Import-Module .\AutopilotNamingInventory.psd1
```

## Utilisation

```powershell
# Inventaire complet retourne sous forme d'objets PowerShell
Get-AutopilotNamingInventory

# Premier passage rapide sur un gros parc sans parcourir les appareils
Get-AutopilotNamingInventory -SkipDevices

# Inventaire avec export CSV horodate dans un dossier local
Get-AutopilotNamingInventory -OutputFolder 'C:\Temp\Autopilot'

# Apercu des ecritures locales sans rien creer sur le disque
Get-AutopilotNamingInventory -OutputFolder 'C:\Temp\Autopilot' -WhatIf

# Rapport HTML simple
Get-AutopilotNamingInventory -HtmlReportPath 'C:\Temp\Autopilot\inventaire.html'

# Detail de l'avancement a l'ecran
Get-AutopilotNamingInventory -Verbose
```

## Paramètres

- -OutputFolder : dossier local où écrire deux fichiers CSV horodatés. Le dossier est créé au besoin. Facultatif.
- -SkipDevices : ignore l'inventaire des appareils pour un premier passage rapide sur un gros parc.
- -HtmlReportPath : chemin d'un rapport HTML simple à générer. Facultatif.
- -WhatIf : montre les fichiers qui seraient écrits sans rien créer.

## Exemple de sortie

Les valeurs ci-dessous sont fictives et servent uniquement d'illustration.

```text
ProfilsTotal      : 3
ProfilsAvecModele : 2
AppareilsTotal    : 212

Profil           ModeleNom       UtiliseModeleNom NombreAffectations Cibles
------           ---------       ---------------- ------------------ ------
Portables RH     RH-%SERIAL%                 True                  1 11111111-1111-1111-1111-111111111111 (groupAssignmentTarget)
Postes atelier   ATL-%RAND:4%                True                  1 22222222-2222-2222-2222-222222222222 (groupAssignmentTarget)
Profil generique                            False                  0

GroupTag          Appareils Inscrits ProfilAffecte
--------          --------- -------- -------------
ATELIER                  90       88            90
RH                       72       70            72
(aucun group tag)        50       10             0
```

## Limites connues

- Les cmdlets utilisées passent par le point de terminaison de préversion (beta) de Microsoft Graph dont les ressources peuvent changer. Si DeviceNameTemplate revient vide alors que la console affiche un modèle, vérifiez d'abord la version du module installée.
- L'outil lit les affectations sous forme d'identifiants de groupes. Il ne résout ni le nom des groupes ni leurs règles d'appartenance dynamique. Croiser ces identifiants avec Microsoft Entra ID demanderait une permission supplémentaire de lecture des groupes laissée de côté pour garder les permissions au minimum.
- Le regroupement par group tag sert d'indicateur de volume. Il ne prouve pas qu'un group tag donné mène à un profil précis. Cette correspondance dépend de la façon dont vos groupes ont été construits.
- L'outil ne décrit pas Device Preparation. Il mesure l'existant Autopilot. Ce que Device Preparation peut reprendre doit venir de la documentation Microsoft et du guide de migration cité plus bas.
- Cet outil n'a pas été exécuté dans un locataire. Testez-le d'abord avec un compte en lecture sur un locataire de test ou un périmètre restreint.

## Article et sources

- Article de Cédric Périon : https://trivium365.com/blog/autopilot-device-preparation-inventaire-modeles-nommage/
- Guide de migration Microsoft sur le blogue Intune Customer Success par Maggie Dakeva : https://techcommunity.microsoft.com/blog/IntuneCustomerSuccess/moving-from-windows-autopilot-to-windows-autopilot-device-preparation/4557269
- Newsletter Intune du 18 septembre 2026 par Andrew Taylor : https://andrewstaylor.com/2026/09/18/intune-newsletter-18th-september-2026/

## Licence

Distribué sous licence MIT. Consultez le fichier LICENSE.
