# Prospectius - Guide de Bienvenue

Bienvenue dans **Prospectius** ! Nous sommes ravis de vous aider à simplifier votre gestion commerciale. Ce guide vous accompagne pas à pas pour que vous soyez opérationnel avec la version 1.3.0.

## Quel est votre profil ?

### Je suis un Utilisateur

Vous voulez utiliser l'application pour gérer vos prospects sans toucher au code.

### Je suis un Développeur

Vous voulez explorer le code. Le modifier ou compiler votre propre version demande une autorisation écrite (voir [LICENSE](../LICENSE)).

---

## Guide pour les Utilisateurs (Installation Express)

### Étape 1 : Téléchargement

Récupérez l'installeur correspondant à votre système :
- **Windows :** `Prospectius_Setup_v1.3.0.exe`
- **Linux :** le paquet `.deb` (Debian, Ubuntu) ou l'archive `prospectius-linux-x64.tar.gz`, à décompresser avant de lancer `bundle/prospectius`.

### Étape 2 : Stockage (MySQL)

Prospectius a besoin de MySQL ou MariaDB.

1. Installez MariaDB sur votre PC ou serveur.
2. Importez `Prospectius.sql`, puis créez les comptes par rôle avec `roles.sql` (voir le [Guide d'installation](./INSTALLATION.md)).
3. Notez l'hôte et les accès : `prospectius_admin` pour le poste administrateur, `prospectius_commercial` pour les autres.

### Étape 3 : Connexion

Lancez l'application. Sur le poste administrateur, elle met à jour la structure de la base lors de la première connexion. Installez donc chaque nouvelle version sur ce poste en premier.

Sur ce même poste, créez le premier administrateur et enregistrez le fichier du code de récupération qui vous est proposé. Il sert à retrouver l'accès si le mot de passe est perdu.

---

## Les Nouveautés de la v1.3.0 à tester

1. **Les comptes MySQL par rôle** : connectez un poste avec `prospectius_commercial` et constatez que les actions d'administration y sont refusées.
2. **La désactivation des comptes** : dans la gestion des utilisateurs, « Désactiver le compte » coupe l'accès tout en gardant l'historique.
3. **Une liste toujours à jour** : un prospect attribué depuis un autre poste apparaît dès l'actualisation (`F5`).
4. **Une sauvegarde restaurable** : générez un backup SQL dans Paramètres > Sécurité, il se réimporte tel quel dans MySQL.
5. **La licence** : Prospectius passe sous licence propriétaire (voir [LICENSE](../LICENSE)).

---

## Guide pour les Développeurs autorisés

Cette partie s'adresse aux développeurs ayant reçu l'autorisation écrite du titulaire des droits (voir [LICENSE](../LICENSE)).

### 1. Environnement

- Flutter 3.47+
- MariaDB 10.1+ ou MySQL 5.7+ (testé avec MariaDB 11.8)

### 2. Installation

```bash
git clone https://github.com/josoavj/ProspectiusFinal.git
cd ProspectiusFinal
flutter pub get
```

### 3. Architecture pour les nouveaux écrans

Lors de l'ajout d'une fonctionnalité, placez vos fichiers dans le dossier correspondant sous `lib/screens/` (ex: `lib/screens/billing/`). Extrayez vos widgets complexes dans un sous-dossier `widgets/` local à la fonctionnalité.

### 4. Lancement

```bash
flutter run -d windows # ou linux
```

---

## Un souci ? 

### "Je ne vois pas mes données"
Vérifiez que le service MariaDB est bien lancé dans les paramètres de votre PC.

### Besoin d'aide visuelle ?
Consultez le **Guide de démarrage rapide** directement dans l'application via l'onglet **Paramètres**.

---

**Réalisé avec passion par APEXNova Labs · © 2025-2026 Josoa Vonjiniaina**  
*Version 1.3.0 - Propulsez votre croissance.*
