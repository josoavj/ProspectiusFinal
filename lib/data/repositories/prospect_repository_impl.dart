import '../../domain/repositories/i_prospect_repository.dart';
import '../../models/prospect.dart';
import '../../models/interaction.dart';
import '../../models/stats.dart';
import '../../models/status_history.dart';
import '../../services/mysql_service.dart';
import '../../core/constants/sql_queries.dart';
import '../../utils/exception_handler.dart';

class ProspectRepositoryImpl implements IProspectRepository {
  final MySQLService _mysqlService;

  ProspectRepositoryImpl(this._mysqlService);

  @override
  Future<List<Prospect>> getProspects(int userId, String userRole,
      {int limit = 20, int offset = 0}) async {
    final results = await _mysqlService.query(
      SqlQueries.selectProspectsByUserId,
      [userId, userRole, limit, offset],
    );

    return results.map((row) => Prospect.fromJson(row.toColumnMap())).toList();
  }

  @override
  Future<void> createProspect(Map<String, dynamic> data) async {
    final connection = _mysqlService.getConnection();

    await connection.transaction((ctx) async {
      final result = await ctx.query(
        SqlQueries.insertProspect,
        [
          data['nom'],
          data['prenom'],
          data['email'],
          data['telephone'],
          data['adresse'],
          data['type'],
          data['userId'],
          data['priorite'] ?? 'moyenne',
          data['source'],
          data['nomEntreprise'],
          data['poste'],
          data['linkedinUrl'],
          data['siteWeb'],
          data['description'],
          data['consentementDate']?.toUtc(),
          data['consentementSource'],
        ],
      );

      final prospectId = result.insertId;
      if (prospectId != null) {
        // Enregistrer le statut initial
        await ctx.query(
          SqlQueries.insertStatusHistory,
          [prospectId, null, 'interesse', data['userId']],
        );
      }
    });
  }

  @override
  Future<void> updateProspect(int id, Map<String, dynamic> data) async {
    // Liste blanche des colonnes autorisées
    const allowedColumns = {
      'nomp',
      'prenomp',
      'email',
      'telephone',
      'adresse',
      'type',
      'status',
      'assignation',
      'priorite',
      'source',
      'nom_entreprise',
      'poste',
      'linkedin_url',
      'site_web',
      'description',
      'consentement_date',
      'consentement_source'
    };

    final updates = <String>[];
    final values = <dynamic>[];

    data.forEach((key, value) {
      if (allowedColumns.contains(key)) {
        updates.add('$key = ?');
        values.add(value);
      }
    });

    if (updates.isEmpty) return;

    final changedBy = data['userId'] as int?;
    if (changedBy == null) {
      throw ValidationException(
        message: 'Auteur de la modification manquant.',
        code: 'MISSING_AUTHOR',
      );
    }

    final connection = _mysqlService.getConnection();
    await connection.transaction((ctx) async {
      // 1. Vérification de la version pour le verrouillage optimiste
      if (data.containsKey('version')) {
        final checkVersion = await ctx.query(
          'SELECT version FROM Prospect WHERE id_prospect = ?',
          [id],
        );
        if (checkVersion.isNotEmpty) {
          final currentVersion = checkVersion.first['version'] as int;
          if (currentVersion != data['version']) {
            throw DatabaseException(
              message:
                  'Conflit de modification: Les données de ce prospect ont été mises à jour par un autre utilisateur.',
              code: 'OPTIMISTIC_LOCK_ERROR',
            );
          }
        }
      }

      // 2. Gestion de l'historique des statuts
      if (data.containsKey('status')) {
        final current = await ctx
            .query('SELECT status FROM Prospect WHERE id_prospect = ?', [id]);
        if (current.isNotEmpty) {
          final oldStatus = current.first['status'] as String;
          final newStatus = data['status'] as String;
          if (oldStatus != newStatus) {
            await ctx.query(SqlQueries.insertStatusHistory,
                [id, oldStatus, newStatus, changedBy]);
          }
        }
      }

      // 3. Mise à jour avec incrémentation de la version
      values.add(id);
      final updateResult = await ctx.query(
        'UPDATE Prospect SET ${updates.join(", ")}, version = version + 1, date_update = NOW() WHERE id_prospect = ? AND deleted_at IS NULL',
        values,
      );

      if (updateResult.affectedRows == 0) {
        throw DatabaseException(
            message:
                'Impossible de mettre à jour le prospect: il a peut-être été supprimé.');
      }
    });
  }

  @override
  Future<void> purgeDeletedProspects(int daysOld) async {
    await _mysqlService.query(
      'DELETE FROM Prospect WHERE deleted_at < DATE_SUB(NOW(), INTERVAL ? DAY)',
      [daysOld],
    );
  }

  @override
  Future<void> updateStatus(int id, String newStatus, int changedBy) async {
    final connection = _mysqlService.getConnection();
    await connection.transaction((ctx) async {
      // 1. Récupérer l'ancien statut et la version
      final current = await ctx.query(
        'SELECT status, version FROM Prospect WHERE id_prospect = ?',
        [id],
      );

      if (current.isEmpty) return;
      final oldStatus = current.first['status'] as String;

      if (oldStatus == newStatus) return;

      // 2. Mettre à jour le prospect (incrémenter version)
      await ctx.query(
        'UPDATE Prospect SET status = ?, version = version + 1, date_update = NOW() WHERE id_prospect = ?',
        [newStatus, id],
      );

      // 3. Enregistrer l'historique
      await ctx.query(
        SqlQueries.insertStatusHistory,
        [id, oldStatus, newStatus, changedBy],
      );
    });
  }

  @override
  Future<void> deleteProspect(int id) async {
    await _mysqlService.query(SqlQueries.softDeleteProspect, [id]);
  }

  @override
  Future<List<Interaction>> getInteractions(int prospectId) async {
    final results = await _mysqlService.query(
      SqlQueries.selectInteractionsByProspectId,
      [prospectId],
    );

    return results
        .map((row) => Interaction.fromJson(row.toColumnMap()))
        .toList();
  }

  @override
  Future<void> createInteraction(Map<String, dynamic> data) async {
    // Utilisation d'une transaction pour garantir l'atomicité
    // (L'insertion de l'interaction et la mise à jour du statut)
    final connection = _mysqlService.getConnection();

    await connection.transaction((ctx) async {
      // 1. Insérer l'interaction
      await ctx.query(
        SqlQueries.insertInteraction,
        [
          data['prospectId'],
          data['userId'],
          data['idAssigne'],
          data['type'],
          data['note'],
          data['suivi'],
          (data['dateInteraction'] as DateTime).toUtc(),
        ],
      );

      // 2. Mise à jour automatique du statut du prospect si demandé ou nécessaire
      // Si c'est la première interaction ('nouveau'), on passe à 'interesse' par défaut
      // ou on utilise le statut spécifiquement passé dans data['newStatus']
      String? newStatus = data['newStatus'] as String?;

      // On récupère le statut actuel pour savoir s'il faut logger
      final currentRes = await ctx.query(
          'SELECT status FROM Prospect WHERE id_prospect = ?',
          [data['prospectId']]);
      if (currentRes.isNotEmpty) {
        final oldStatus = currentRes.first['status'] as String;
        final targetStatus = newStatus ?? oldStatus;

        if (oldStatus != targetStatus) {
          // Mettre à jour le prospect
          await ctx.query(
            'UPDATE Prospect SET status = ?, date_update = NOW() WHERE id_prospect = ?',
            [targetStatus, data['prospectId']],
          );

          // Logger le changement de statut
          await ctx.query(
            SqlQueries.insertStatusHistory,
            [data['prospectId'], oldStatus, targetStatus, data['userId']],
          );
        }
      }
    });
  }

  @override
  Future<List<StatusHistory>> getStatusHistory(int prospectId) async {
    final results = await _mysqlService.query(
      SqlQueries.selectStatusHistoryByProspectId,
      [prospectId],
    );

    return results
        .map((row) => StatusHistory.fromJson(row.toColumnMap()))
        .toList();
  }

  @override
  Future<List<ProspectStats>> getStats(int userId, String userRole) async {
    final results = await _mysqlService.query(
      SqlQueries.prospectStatsByStatus,
      [userId, userRole],
    );

    return results
        .map((row) => ProspectStats(
              status: row['status'] as String,
              count: (row['count'] as num).toInt(),
            ))
        .toList();
  }

  @override
  Future<ConversionStats> getConversionStats(
      int userId, String userRole) async {
    final results = await _mysqlService.query(
      SqlQueries.conversionStats,
      [userId, userRole],
    );

    final row = results.first;
    final total = (row['total'] as num).toInt();
    final converted = (row['converted'] as num?)?.toInt() ?? 0;
    final rate = total > 0 ? converted / total : 0.0;

    return ConversionStats(
      totalProspects: total,
      convertedClients: converted,
      conversionRate: rate,
    );
  }
}
