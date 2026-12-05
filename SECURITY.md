# Votre sécurité est notre priorité

Ce document explique comment Prospectius protège vos données et comment signaler une faille.

---

## Les protections de Prospectius (version 1.3.0)

### 1. Des données chez vous
Contrairement aux outils CRM classiques dans le "Cloud", Prospectius stocke vos informations **localement** ou sur votre propre serveur MySQL. Vos contacts, vos contrats et vos stratégies ne transitent jamais par nos serveurs. Vous possédez vos données, physiquement.

### 2. Un coffre-fort pour vos accès
Les secrets ne sont jamais enregistrés en clair :
- **Hachage BCrypt** : votre mot de passe et les codes de récupération sont hachés avec un sel unique. On ne peut pas les relire depuis la base ; un mot de passe faible reste toutefois devinable, d'où la règle des 8 caractères.
- **Stockage sécurisé** : le mot de passe de la base de données est rangé dans le coffre du système (DPAPI sous Windows, Secret Service sous Linux).

### 3. Droits par rôle dans la base
Chaque poste se connecte à MySQL avec un compte limité à son rôle (script `scripts/Database/roles.sql`) :
- **`prospectius_admin`** (poste administrateur) : tous les droits, migrations, sauvegardes, purge et gestion des comptes.
- **`prospectius_commercial`** (autres postes) : lecture et saisie des prospects, interactions, tâches et documents. Pas de suppression définitive, pas de gestion des rôles, pas d'accès aux codes de récupération.

Ainsi, même avec l'identifiant MySQL de son poste, un commercial ne peut pas se donner les droits d'administrateur.

**Limite connue :** les droits sont attribués par table, pas par ligne. Un compte commercial peut lire tous les prospects et les hachages de mots de passe, et changer le mot de passe d'un compte. Ne confiez ces postes qu'à des personnes de confiance.

Un compte qui quitte l'équipe est **désactivé** et non supprimé : il ne peut plus se connecter, et l'historique garde le nom de l'auteur de chaque action.

### 4. Stratégie de Sauvegarde Intégrée
Nous avons ajouté un module de **Sauvegarde SQL complète** (Structure + Données). Vous pouvez générer un instantané de votre base à tout moment et le stocker sur un support externe (Clé USB, Disque dur) pour prévenir toute panne matérielle.

### 5. Conformité RGPD & Confidentialité
- **Consentement Traceable** : L'application vous permet d'enregistrer la date et la source de l'accord du prospect.
- **Droit à l'oubli** : l'administrateur peut purger définitivement les prospects supprimés depuis plus de 30 jours (Paramètres).
- **Verrouillage Optimiste** : Empêche l'écrasement accidentel de données lors d'un travail d'équipe.

---

## Conseils pour un usage serein

Pour garantir une sécurité optimale, nous vous recommandons :
1. **Un mot de passe solide** : Utilisez au moins 8 caractères mélangeant lettres, chiffres et symboles.
2. **Usage en réseau privé** : N'ouvrez pas votre port MySQL sur l'Internet public. Utilisez un VPN si vous travaillez à distance.
3. **Mises à jour** : Gardez votre système d'exploitation et votre moteur MySQL (ou MariaDB) à jour pour bénéficier des derniers correctifs de sécurité.

---

##  Signaler un problème

Si vous pensez avoir découvert une faille de sécurité, nous vous remercions de ne pas la rendre publique. Contactez-nous directement à l'adresse suivante :  
**josoavonjiniaina13@gmail.com**

Nous analysons chaque signalement avec le plus grand sérieux et vous répondrons sous 48 heures.

---
Prospectius : Gérez vos ventes, nous gérons la sécurité. APEXNova Labs · © 2025-2026 Josoa Vonjiniaina
