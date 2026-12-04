# Préparer votre environnement Prospectius

Ce guide vous explique comment installer Prospectius sur votre ordinateur. Nous avons conçu ce processus pour qu'il soit le plus simple possible, que vous soyez un professionnel ou un passionné d'informatique.

---

## Étape 1 : Choisir votre moteur de stockage

Prospectius a besoin d'un espace sécurisé pour conserver vos données commerciales sur votre propre machine. Nous utilisons pour cela **MariaDB**, un moteur de base de données reconnu pour sa fiabilité.

### Pour Windows 

1. Téléchargez l'installateur sur [mariadb.org](https://mariadb.org/download/).
2. Lancez l'installation et suivez les étapes par défaut.
3. Notez bien le mot de passe "root" que vous allez définir.

### Pour Linux 

Ouvrez votre terminal et installez le moteur avec ces commandes :

```bash
sudo apt update
sudo apt install mariadb-server
sudo systemctl start mariadb
```

---

## Étape 2 : Préparer vos données

Une fois le moteur installé, il faut lui donner la structure nécessaire pour accueillir Prospectius.

1. Téléchargez le fichier `Prospectius.sql` fourni avec l'application.
2. Dans votre terminal ou invite de commande, lancez l'importation :
   ```bash
   mysql -u root -p < Prospectius.sql
   ```
   *(On vous demandera le mot de passe que vous avez choisi à l'étape 1)*.
3. Créez les comptes MySQL par rôle. Ouvrez `roles.sql`, remplacez les deux `CHANGE_ME` par des mots de passe forts (et `'%'` par le réseau de vos postes, par exemple `'192.168.1.%'`), puis lancez :
   ```bash
   mysql -u root -p < roles.sql
   ```
   - Le **poste administrateur** se connecte avec `prospectius_admin`.
   - Les **autres postes** se connectent avec `prospectius_commercial`.

   La création du premier administrateur, la récupération par code et la régénération du code se font depuis un poste connecté avec `prospectius_admin`. Sur un poste commercial, l'application affiche un message de droits insuffisants.

   Lors d'une mise à jour, installez d'abord la nouvelle version sur le poste administrateur : c'est lui qui met à jour la structure de la base.

   `roles.sql` supprime le compte anonyme `''@'localhost'`, qui bloquerait ces comptes. Si la connexion reste refusée (« Access denied »), lancez `mysql_secure_installation` pour supprimer les autres comptes anonymes.

---

## Étape 3 : Lancer Prospectius

### Installation
Téléchargez et lancez le fichier `Prospectius_Setup.exe`. Suivez les instructions pour installer l'application sur votre ordinateur. Un raccourci sera automatiquement créé sur votre bureau.

### Première utilisation
Lors du tout premier lancement, Prospectius vous demandera de "brancher" votre base de données. 

- **Hôte** : Saisissez `localhost` (votre ordinateur).
- **Port** : Laissez `3306` (le port standard).
- **Utilisateur** : `prospectius_admin` sur le poste administrateur, `prospectius_commercial` sur les autres postes.
- **Mot de passe** : Celui que vous avez choisi pour ce compte à l'étape 2.

**Note :** Prospectius préparera automatiquement votre espace de travail lors de la première connexion. Aucune importation manuelle de base de données n'est nécessaire.

---

## Pour les Développeurs (Installation avancée)

Si vous souhaitez modifier Prospectius, voici la marche à suivre :

1. **Préparez vos outils** : Installez le kit de développement **Flutter (3.47+)**.

2. **Récupérez le code** :

   ```bash
   git clone https://github.com/josoavj/ProspectiusFinal.git
   cd ProspectiusFinal
   flutter pub get
   ```
3. **Lancez la compilation** :

   ```bash
   # Pour Windows
   flutter run -d windows
   # Pour Linux
   flutter run -d linux
   ```

---

## Un problème d'installation ?

### "Le moteur de données ne répond pas"

Vérifiez que MariaDB est bien actif. Sur Windows, tapez "Services" dans le menu démarrer et vérifiez que MariaDB est sur "Démarré".

### "Erreur d'identifiants"

Assurez-vous que l'utilisateur est bien `prospectius_admin` ou `prospectius_commercial` et que le mot de passe correspond à celui saisi dans `roles.sql`.

### "Votre compte MySQL n'a pas les droits pour cette action"

Ce poste utilise le compte `prospectius_commercial`. Les actions d'administration (rôles, désactivation de comptes, sauvegarde, purge) se font depuis le poste administrateur.

---

*Besoin d'aide supplémentaire ? Consultez notre [Foire Aux Questions](./README.md#troubleshooting).*
