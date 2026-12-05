<p align="center">
  <img src="https://github.com/josoavj/ProspectiusFinal/blob/master/assets/images/logo-mark.svg" alt="Prospectius Logo" width="150"/>
</p>

<h1 align="center">Prospectius</h1>

<p align="center">
  <strong>CRM de bureau pour Windows et Linux, avec vos données sur votre propre base MySQL</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/version-1.3.0-blue" alt="Version">
  <img src="https://img.shields.io/badge/flutter-%3E%3D3.47-blue" alt="Flutter">
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20Linux-blue" alt="Platform">
  <img src="https://img.shields.io/badge/RGPD-consentement-green" alt="RGPD : suivi du consentement">
  <img src="https://img.shields.io/badge/licence-propri%C3%A9taire-red" alt="Licence propriétaire">
</p>

## Présentation

Prospectius est un CRM de bureau : pipeline Kanban, historique partagé entre les postes, rôles et sauvegardes. Les données restent sur votre propre base MariaDB ou MySQL.

## Fonctions

### Sécurité et confidentialité
*   **Données chez vous** : vos informations restent sur votre base MySQL. Aucun stockage cloud tiers.
*   **Protection des accès** : mots de passe hachés avec BCrypt ; le mot de passe de la base est rangé dans le coffre sécurisé du système.
*   **Récupération du compte admin** : un code à usage unique, à enregistrer dans un fichier à la création du compte.
*   **Sauvegardes SQL** : exportez toute votre base (structure et données) en un clic.
*   **Outils RGPD** : date et source du consentement sur chaque fiche, et purge par l’administrateur des prospects supprimés depuis plus de 30 jours.

### Pilotage visuel
*   **Pipeline Kanban** : glissez-déposez vos prospects entre les statuts (Intéressé, Négociation, Converti, Perdu).
*   **Assistant de création** : la saisie d’un prospect en 5 étapes.
*   **Multi-téléphonie** : jusqu’à 3 numéros par prospect, avec formatage automatique malgache (+261).
*   **Statistiques et export** : taux de conversion, et export des prospects vers Excel.

### Travail en équipe
*   **Parcours du prospect** : l’historique complet des changements de statut, avec leur auteur.
*   **Suivi des échanges** : chaque appel, e-mail ou réunion.
*   **Tâches et documents** : chaque fiche regroupe ses tâches et ses documents joints.
*   **Accès par rôle (RBAC)** : rôles Administrateur, Commercial et Utilisateur dans l’application, et un compte MySQL par rôle qui limite les droits sur la base.

### Fiabilité
*   **Diagnostic système** : version du serveur, mode de connexion et état de la base, dans les paramètres.
*   **Connexion résiliente** : reconnexion automatique à la base après une coupure réseau.
*   **Raccourcis clavier** : `Ctrl+F` (recherche), `Ctrl+N` (nouveau prospect), `F5` (actualiser), `Échap` (fermer).

---

## Installation

### Utilisateurs

1. **Serveur** : installez MariaDB ou MySQL, importez `Database/Prospectius.sql`, puis créez les comptes par rôle avec `Database/roles.sql` (voir le [guide d’installation](./docs/INSTALLATION.md)).
2. **Logiciel** : sous Windows, lancez `Prospectius_Setup_v1.3.0.exe` ou décompressez `prospectius-windows-x64.zip` ; sous Linux, installez le `.deb` ou décompressez `prospectius-linux-x64.tar.gz`.
3. **Connexion** : le poste administrateur se connecte avec `prospectius_admin`, les autres avec `prospectius_commercial`. Sur le poste administrateur, créez le premier administrateur et enregistrez le fichier du code de récupération.

### Développeurs

Le code est consultable, mais sa modification et sa redistribution demandent une autorisation écrite (voir [Licence](#licence)). Les développeurs autorisés trouveront dans le [Guide de Démarrage Rapide](./docs/QUICKSTART.md) la configuration de leur environnement Flutter.

---

## Ressources
- [Démarrage Rapide](./docs/QUICKSTART.md)
- [Architecture Technique](./docs/ARCHITECTURE.md)
- [Guide d'Installation détaillé](./docs/INSTALLATION.md)
- [Journal des Modifications (Changelog)](./CHANGELOG.md)

## Licence

Prospectius est un logiciel propriétaire : © 2025-2026 Josoa Vonjiniaina (APEXNova Labs), tous droits réservés.
Vous pouvez consulter le code et utiliser gratuitement les versions officielles pour vos besoins internes. La modification, la redistribution et toute exploitation commerciale sont interdites sans autorisation écrite. Voir le fichier [LICENSE](./LICENSE).

## Équipe & Support

- **Développement & Architecture** : [josoavj](https://github.com/josoavj) (FullStack Developer)

---
*Réalisé avec passion par APEXNova Labs · © 2025-2026 Josoa Vonjiniaina*
