# Journal des modifications

Ce projet suit le versionnage sémantique.

## 1.0.0 (2026-11-19)

Version initiale.

### Ajouté

- Fonction Get-AutopilotNamingInventory en lecture seule qui liste les profils de déploiement Windows Autopilot et signale ceux qui définissent un modèle de nom.
- Énumération des affectations de chaque profil sous forme d'identifiants de groupes.
- Décompte des appareils Autopilot enregistrés regroupés par group tag.
- Export CSV horodaté facultatif via -OutputFolder.
- Rapport HTML simple facultatif via -HtmlReportPath.
- Prise en charge de -WhatIf pour les écritures de fichiers locaux.
