# Dans les coulisses de Prospectius : Notre Architecture

Ce document explique comment Prospectius est construit. Pour garantir que l'application reste rapide, fiable et facile à faire évoluer, nous avons choisi une organisation structurée combinant **Clean Architecture** et une approche **Feature-first** pour la couche de présentation.

---

## L'organisation en couches

### La Salle (Présentation) - `lib/screens` & `lib/widgets`

C'est l'interface utilisateur. Pour maximiser la scalabilité, nous utilisons une structure **organisée par fonctionnalités (Features)** :

- **`lib/screens/auth/`** : Gestion de l'accès (Connexion, Inscription).
- **`lib/screens/prospects/`** : Cycle de vie complet des prospects.
- **`lib/screens/dashboard/`** : Outils d'analyse (Kanban, Stats, Exploration).
- **`lib/screens/settings/`** : Configuration technique et profil.

#### Modularisation des Composants

Chaque dossier de fonctionnalité contient un sous-dossier `widgets/` pour extraire la logique UI complexe (ex: `StatusChip`, `ConversionCard`). Cela permet de garder les fichiers d'écrans (`_screen.dart`) légers et focalisés sur la structure de la page.

#### Gestion d'État (Provider)

Utilisation de `provider` pour une réactivité fluide. Chaque domaine possède son propre fournisseur (ex: `ProspectProvider`, `AuthProvider`), assurant une séparation claire des responsabilités.

### Les Recettes (Domaine) - `lib/domain`

Définit les entités métier (Prospect, Interaction) et les contrats de services (Interfaces des Repositories). C'est le code le plus stable, indépendant des technologies externes.

### La Cuisine (Données) - `lib/data`

Implémente l'accès aux données. Elle communique avec le serveur MySQL via des requêtes paramétrées, sans cache local : chaque poste voit immédiatement les changements des autres.

---

## Services Techniques Majeurs

1. **MySQL Engine** (`mysql_service.dart`, `connection_pool_service.dart`) : connexions, pool rétabli après chaque reconnexion, transactions sur une connexion du pool (`MySQLService.transaction`), messages clairs quand le compte MySQL manque de droits.
2. **Backup Service** (`backup_service.dart`) : export SQL complet (structure et données), avec échappement compatible MySQL (`toSqlLiteral`).
3. **Migration Service** (`migration_service.dart`) : met à jour le schéma. Ignoré sur les postes dont le compte MySQL n'a pas les droits de schéma.
4. **Auth Repository** (`auth_repository_impl.dart`) : BCrypt, création atomique du premier administrateur, désactivation des comptes au lieu de leur suppression.
5. **Rôles MySQL** (`scripts/Database/roles.sql`) : comptes `prospectius_admin` et `prospectius_commercial` qui font appliquer les rôles par la base elle-même.

---

## Innovations et Robustesse

- **Structure Modulaire** : Facilite le travail en équipe en limitant les conflits sur les fichiers monolithiques.
- **Assistant Wizard** : Navigation par étapes avec validation granulaire.
- **Moteur Multi-phone** : Gestion native de la complexité des numéros multiples.
- **Verrouillage Optimiste** : Protection contre les modifications concurrentes via un système de versioning.

---

## Recent structural changes

- 2026-12-04 · added MySQLService.transaction · repositories run transactions on a pooled connection instead of the shared one
- 2026-12-04 · added LICENSE · proprietary license (Josoa Vonjiniaina)
- 2026-12-04 · added scripts/Database/roles.sql · per-role MySQL users (admin, commercial)
- 2026-12-04 · added Account.is_active (migration add_account_is_active) · accounts are deactivated, not deleted
- 2026-12-04 · removed lib/services/cache_service.dart · per-process cache served stale data across workstations
- 2026-12-04 · removed lib/services/database_service.dart · duplicate of ProspectRepositoryImpl; StatsProvider uses the repository
- 2026-12-04 · removed transaction_service, transactional_prospect_service, rate_limit_service, storage_service, audit_service, transfer_service, audit_provider, audit_transfer_screen, transfer_stats_widget · unreachable code
- 2026-12-04 · removed Releases/ and macos/Flutter/ephemeral/ from the repository · binaries ship through GitHub Releases

---

Prospectius : Une base solide pour une croissance sereine. APEXNova Labs · © 2025-2026 Josoa Vonjiniaina
