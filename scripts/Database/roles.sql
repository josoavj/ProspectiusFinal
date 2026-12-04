/*
    Prospectius - Utilisateurs MySQL par rôle

    À exécuter une fois, avec un compte MySQL root, APRÈS Prospectius.sql :
        mysql -u root -p < roles.sql

    - Poste administrateur : se connecter avec prospectius_admin
      (migrations, sauvegardes, purge, gestion des comptes).
    - Autres postes : se connecter avec prospectius_commercial.
    Le poste administrateur doit être mis à jour en premier : lui seul
    applique les migrations du schéma.

    Remplacez les deux CHANGE_ME par des mots de passe forts, et '%' par
    le réseau de vos postes (par exemple '192.168.1.%').

    shortcut: les droits sont par table, pas par ligne. Un commercial peut
    encore lire tous les prospects et les hachages de mots de passe, et
    changer le mot de passe de n'importe quel compte (UPDATE(password)).
    Passer par une API serveur quand ces données doivent être cloisonnées.
*/

USE Prospectius;

-- Les comptes anonymes d'une installation par défaut ont priorité sur '%'
-- et bloquent les comptes ci-dessous (comme mysql_secure_installation).
DROP USER IF EXISTS ''@'localhost';

CREATE USER IF NOT EXISTS 'prospectius_admin'@'%' IDENTIFIED BY 'CHANGE_ME';
GRANT ALL PRIVILEGES ON Prospectius.* TO 'prospectius_admin'@'%';

CREATE USER IF NOT EXISTS 'prospectius_commercial'@'%' IDENTIFIED BY 'CHANGE_ME';
-- Connexion (vérification bcrypt côté application), inscription, mot de passe.
GRANT SELECT, INSERT ON Prospectius.Account TO 'prospectius_commercial'@'%';
GRANT UPDATE (password) ON Prospectius.Account TO 'prospectius_commercial'@'%';
-- Travail commercial : pas de suppression définitive de prospect.
GRANT SELECT, INSERT, UPDATE ON Prospectius.Prospect TO 'prospectius_commercial'@'%';
GRANT SELECT, INSERT, UPDATE ON Prospectius.Interaction TO 'prospectius_commercial'@'%';
GRANT SELECT, INSERT, UPDATE ON Prospectius.StatusHistory TO 'prospectius_commercial'@'%';
GRANT SELECT, INSERT, UPDATE ON Prospectius.valeurs_champs_personnalises TO 'prospectius_commercial'@'%';
GRANT SELECT, INSERT, UPDATE, DELETE ON Prospectius.taches TO 'prospectius_commercial'@'%';
GRANT SELECT, INSERT, UPDATE, DELETE ON Prospectius.documents TO 'prospectius_commercial'@'%';
GRANT SELECT, INSERT ON Prospectius.champs_personnalises TO 'prospectius_commercial'@'%';
GRANT SELECT ON Prospectius.migrations TO 'prospectius_commercial'@'%';

FLUSH PRIVILEGES;
