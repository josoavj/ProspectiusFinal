# Votre sécurité est notre priorité

Ce document vous explique comment Prospectius protège vos informations les plus précieuses. Dans un monde de plus en plus connecté, nous avons fait le choix de la protection maximale par la simplicité et la souveraineté.

---

## 🛡️ Les piliers de votre protection (Version 1.3.0)

### 1. Souveraineté Totale des Données
Contrairement aux outils CRM classiques dans le "Cloud", Prospectius stocke vos informations **localement** ou sur votre propre serveur MySQL. Vos contacts, vos contrats et vos stratégies ne transitent jamais par nos serveurs. Vous possédez vos données, physiquement.

### 2. Un coffre-fort pour vos accès
Nous utilisons des technologies de pointe pour protéger vos informations sensibles :
- **Chiffrement BCrypt** : Votre mot de passe n'est jamais enregistré en clair. Il est haché avec un sel unique, rendant toute lecture impossible, même en cas d'accès direct à la base.
- **Enclave sécurisée** : Les accès à votre base de données sont stockés dans le coffre-fort numérique de votre système d'exploitation (Windows Keystore ou Linux Secret Service).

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
- **Droit à l'oubli** : Un système de purge automatique supprime réellement les données après 30 jours dans la corbeille.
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
