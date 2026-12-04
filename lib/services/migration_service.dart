import 'package:mysql1/mysql1.dart' as mysql;
import 'dart:async';
import '../utils/app_logger.dart';

/// Service de gestion des migrations de schéma BD
/// Permet d'appliquer des changements au schéma de manière versionnée et sûre
class MigrationService {
  final mysql.MySqlConnection _connection;

  MigrationService(this._connection);

  /// Crée la table de suivi des migrations si elle n'existe pas
  Future<void> initializeMigrationTable() async {
    try {
      await _connection.query('''
        CREATE TABLE IF NOT EXISTS migrations (
          id INT AUTO_INCREMENT PRIMARY KEY,
          name VARCHAR(255) NOT NULL UNIQUE,
          applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
          INDEX idx_name (name)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
      ''');
      AppLogger.success('Table migrations initialisée');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de l\'initialisation de la table migrations',
          e, stackTrace);
      rethrow;
    }
  }

  /// Récupère la liste des migrations déjà appliquées
  Future<List<String>> getAppliedMigrations() async {
    try {
      final results = await _connection.query('''
        SELECT name FROM migrations ORDER BY applied_at;
      ''');

      return results.map((row) => row[0].toString()).toList();
    } catch (e, stackTrace) {
      AppLogger.error(
          'Erreur lors de la récupération des migrations', e, stackTrace);
      return [];
    }
  }

  /// Enregistre une migration comme appliquée
  Future<void> recordMigration(String name) async {
    try {
      await _connection.query(
        'INSERT INTO migrations (name) VALUES (?)',
        [name],
      );
      AppLogger.success('Migration enregistrée: $name');
    } catch (e, stackTrace) {
      AppLogger.error(
          'Erreur lors de l\'enregistrement de la migration', e, stackTrace);
      rethrow;
    }
  }

  /// Ajoute une colonne deleted_at pour soft delete
  Future<void> addSoftDeleteToProspects() async {
    const migrationName = 'add_soft_delete_to_prospects';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) {
        AppLogger.info('Migration $migrationName déjà appliquée');
        return;
      }

      await _connection.query('''
        ALTER TABLE Prospect
        ADD COLUMN deleted_at TIMESTAMP NULL DEFAULT NULL,
        ADD INDEX idx_deleted_at (deleted_at);
      ''');

      await recordMigration(migrationName);
      AppLogger.success('Soft delete ajouté à la table Prospect');
    } catch (e, stackTrace) {
      if (e.toString().contains('Duplicate column') ||
          e.toString().contains('1060')) {
        AppLogger.warning('Colonne deleted_at déjà présente dans Prospect');
        await recordMigration(migrationName);
        return;
      }
      AppLogger.error('Erreur lors de l\'ajout du soft delete', e, stackTrace);
      rethrow;
    }
  }

  /// Ajoute une colonne deleted_at pour les interactions
  Future<void> addSoftDeleteToInteractions() async {
    const migrationName = 'add_soft_delete_to_interactions';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) {
        AppLogger.info('Migration $migrationName déjà appliquée');
        return;
      }

      await _connection.query('''
        ALTER TABLE Interaction
        ADD COLUMN deleted_at TIMESTAMP NULL DEFAULT NULL,
        ADD INDEX idx_deleted_at (deleted_at);
      ''');

      await recordMigration(migrationName);
      AppLogger.success('Soft delete ajouté à la table Interaction');
    } catch (e, stackTrace) {
      if (e.toString().contains('Duplicate column') ||
          e.toString().contains('1060')) {
        AppLogger.warning('Colonne deleted_at déjà présente dans Interaction');
        await recordMigration(migrationName);
        return;
      }
      AppLogger.error('Erreur lors de l\'ajout du soft delete aux interactions',
          e, stackTrace);
      rethrow;
    }
  }

  /// Crée la table d'audit logging
  Future<void> createAuditLogsTable() async {
    const migrationName = 'create_audit_logs_table';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) {
        AppLogger.info('Migration $migrationName déjà appliquée');
        return;
      }

      await _connection.query('''
        CREATE TABLE IF NOT EXISTS audit_logs (
          id INT AUTO_INCREMENT PRIMARY KEY,
          table_name VARCHAR(100) NOT NULL,
          record_id INT NOT NULL,
          action VARCHAR(50) NOT NULL,
          user_id INT,
          old_values JSON,
          new_values JSON,
          change_description TEXT,
          ip_address VARCHAR(45),
          user_agent VARCHAR(255),
          created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY (user_id) REFERENCES Account(id_compte) ON DELETE SET NULL,
          INDEX idx_table_record (table_name, record_id),
          INDEX idx_user (user_id),
          INDEX idx_timestamp (created_at)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
      ''');

      await recordMigration(migrationName);
      AppLogger.success('Table audit_logs créée');
    } catch (e, stackTrace) {
      AppLogger.error(
          'Erreur lors de la création de la table audit_logs', e, stackTrace);
      rethrow;
    }
  }

  /// Ajoute les colonnes de tracking (created_by, updated_by, created_at, updated_at)
  Future<void> addTrackingColumnsToProspects() async {
    const migrationName = 'add_tracking_columns_to_prospects';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) {
        AppLogger.info('Migration $migrationName déjà appliquée');
        return;
      }

      await _connection.query('''
        ALTER TABLE Prospect
        ADD COLUMN created_by INT,
        ADD COLUMN updated_by INT,
        ADD COLUMN created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        ADD COLUMN updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        ADD FOREIGN KEY (created_by) REFERENCES Account(id_compte) ON DELETE SET NULL,
        ADD FOREIGN KEY (updated_by) REFERENCES Account(id_compte) ON DELETE SET NULL,
        ADD INDEX idx_created_by (created_by),
        ADD INDEX idx_updated_by (updated_by);
      ''');

      await recordMigration(migrationName);
      AppLogger.success('Tracking columns ajoutées à la table Prospect');
    } catch (e, stackTrace) {
      if (e.toString().contains('Duplicate column') ||
          e.toString().contains('already exists') ||
          e.toString().contains('1060')) {
        AppLogger.warning(
            'Les colonnes de tracking existent déjà ou migration déjà appliquée');
        await recordMigration(migrationName);
      } else {
        AppLogger.error(
            'Erreur lors de l\'ajout des tracking columns', e, stackTrace);
        rethrow;
      }
    }
  }

  /// Ajoute des index de performance alignes sur les requetes frequentes
  Future<void> addPerformanceIndexes() async {
    const migrationName = 'add_performance_indexes';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) {
        AppLogger.info('Migration $migrationName deja appliquee');
        return;
      }

      await _connection.query(
          'CREATE INDEX idx_prospect_assignation_creation ON Prospect(assignation, creation)');
      await _connection.query(
          'CREATE INDEX idx_prospect_assignation_status ON Prospect(assignation, status)');
      await _connection.query(
          'CREATE INDEX idx_interaction_prospect_date ON Interaction(id_prospect, date_interaction)');
      await _connection.query(
          'CREATE INDEX idx_transfer_prospect_date_user ON TransferHistory(id_prospect, transfer_date, to_user_id)');

      await recordMigration(migrationName);
      AppLogger.success('Index de performance ajoutes');
    } catch (e, stackTrace) {
      if (e.toString().contains('Duplicate key name') ||
          e.toString().contains('already exists') ||
          e.toString().contains('1061')) {
        AppLogger.warning('Index deja presents, migration marquee appliquee');
        await recordMigration(migrationName);
      } else {
        AppLogger.error(
            'Erreur lors de l\'ajout des index de performance', e, stackTrace);
        rethrow;
      }
    }
  }

  /// Ajoute les nouveaux champs CRM à la table Prospect
  Future<void> addCRMFieldsToProspects() async {
    const migrationName = 'add_crm_fields_to_prospects';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) {
        return;
      }

      await _connection.query('''
        ALTER TABLE Prospect
        ADD COLUMN priorite ENUM ('basse', 'moyenne', 'haute') DEFAULT 'moyenne',
        ADD COLUMN source VARCHAR(100),
        ADD COLUMN nom_entreprise VARCHAR(100),
        ADD COLUMN poste VARCHAR(100),
        ADD COLUMN linkedin_url VARCHAR(255),
        ADD COLUMN site_web VARCHAR(255),
        ADD COLUMN description TEXT;
      ''');

      await recordMigration(migrationName);
      AppLogger.success('Champs CRM ajoutés à la table Prospect');
    } catch (e, stackTrace) {
      if (e.toString().contains('Duplicate column') ||
          e.toString().contains('1060')) {
        AppLogger.warning('Certains champs CRM existent déjà');
        await recordMigration(migrationName);
        return;
      }
      AppLogger.error('Erreur lors de l\'ajout des champs CRM', e, stackTrace);
      rethrow;
    }
  }

  /// Ajoute les champs de suivi et d'assignation aux interactions
  Future<void> addEnhancedInteractionFields() async {
    const migrationName = 'add_enhanced_interaction_fields';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) return;

      await _connection.query('''
        ALTER TABLE Interaction
        ADD COLUMN id_assigne INT AFTER id_compte,
        ADD COLUMN suivi TEXT AFTER note,
        MODIFY COLUMN date_interaction DATETIME DEFAULT CURRENT_TIMESTAMP,
        ADD FOREIGN KEY (id_assigne) REFERENCES Account(id_compte) ON DELETE SET NULL,
        ADD INDEX idx_assigne (id_assigne);
      ''');

      await recordMigration(migrationName);
      AppLogger.success(
          'Champs de suivi et assignation ajoutés aux interactions');
    } catch (e, stackTrace) {
      if (e.toString().contains('Duplicate column') ||
          e.toString().contains('1060')) {
        await recordMigration(migrationName);
        return;
      }
      AppLogger.error('Erreur migration interactions', e, stackTrace);
    }
  }

  /// Ajoute is_active : un compte est désactivé au lieu d'être supprimé
  Future<void> addAccountIsActive() async {
    const migrationName = 'add_account_is_active';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) return;

      await _connection.query(
        'ALTER TABLE Account '
        'ADD COLUMN is_active TINYINT(1) NOT NULL DEFAULT 1',
      );

      await recordMigration(migrationName);
      AppLogger.success('Colonne is_active ajoutée à la table Account');
    } catch (e, stackTrace) {
      if (e.toString().contains('Duplicate column') ||
          e.toString().contains('1060')) {
        await recordMigration(migrationName);
        return;
      }
      AppLogger.error('Erreur lors de l\'ajout de is_active', e, stackTrace);
      rethrow;
    }
  }

  /// Supprime UNIQUE (nom, prenom) : deux homonymes peuvent avoir un compte
  Future<void> dropAccountNameUnique() async {
    const migrationName = 'drop_account_name_unique';

    try {
      final applied = await getAppliedMigrations();
      if (applied.contains(migrationName)) return;

      // Le nom de l'index dépend de l'installation : on le lit dans le schéma.
      final indexes = await _connection.query(
        'SELECT DISTINCT INDEX_NAME FROM information_schema.STATISTICS '
        'WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? '
        'AND NON_UNIQUE = 0 AND SEQ_IN_INDEX = 1 AND COLUMN_NAME = ?',
        ['Account', 'nom'],
      );
      for (final row in indexes) {
        final name = row[0].toString().replaceAll('`', '``');
        await _connection.query('ALTER TABLE Account DROP INDEX `$name`');
      }

      await recordMigration(migrationName);
      AppLogger.success('Contrainte UNIQUE (nom, prenom) supprimée');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur suppression UNIQUE (nom, prenom)', e, stackTrace);
      rethrow;
    }
  }

  /// Exécute toutes les migrations en attente
  Future<void> runPendingMigrations() async {
    try {
      AppLogger.info('Vérification des migrations en attente...');

      await initializeMigrationTable();
      // En premier : la connexion (is_active) en dépend.
      await addAccountIsActive();
      await dropAccountNameUnique();
      await addSoftDeleteToProspects();
      await addSoftDeleteToInteractions();
      await createAuditLogsTable();
      await addTrackingColumnsToProspects();
      await addCRMFieldsToProspects();
      await addEnhancedInteractionFields();
      await addPerformanceIndexes();

      AppLogger.success('Toutes les migrations ont été exécutées');
    } catch (e) {
      AppLogger.warning(
          'Certaines migrations ont échoué (peut être normal si déjà appliquées): $e');
      // Ne pas rethrow - certaines migrations peuvent avoir déjà été appliquées
    }
  }

  /// Rollback d'une migration spécifique
  Future<void> rollbackMigration(String migrationName) async {
    try {
      await _connection.query(
        'DELETE FROM migrations WHERE name = ?',
        [migrationName],
      );
      AppLogger.success('Migration $migrationName rollback enregistrée');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors du rollback de la migration', e, stackTrace);
      rethrow;
    }
  }
}
