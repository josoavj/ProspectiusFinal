import 'package:material_ui/material_ui.dart';
import '../utils/app_logger.dart';

/// Service pour gérer les erreurs et timeouts de manière robuste
/// Prévient les écrans bloqués sur le loading
class ErrorHandlingService {
  static const Duration defaultTimeout = Duration(seconds: 30);
  static const Duration shortTimeout = Duration(seconds: 5);

  /// Exécute une fonction asynchrone avec timeout et gestion d'erreur
  /// Si le timeout est dépassé, on retourne une erreur au lieu de bloquer
  static Future<T> executeWithTimeout<T>(
    Future<T> Function() operation, {
    Duration timeout = defaultTimeout,
    String operationName = 'Opération',
    T? defaultValue,
  }) async {
    try {
      AppLogger.debug(
          'Démarrage: $operationName (timeout: ${timeout.inSeconds}s)');

      final result = await operation().timeout(
        timeout,
        onTimeout: () {
          final message =
              '$operationName a dépassé le timeout (${timeout.inSeconds}s)';
          AppLogger.error(message);
          throw TimeoutException(
            message: message,
            operationName: operationName,
            timeout: timeout,
          );
        },
      );

      AppLogger.success('$operationName terminée avec succès');
      return result;
    } on TimeoutException {
      rethrow;
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de $operationName', e, stackTrace);
      rethrow;
    }
  }

  /// Enveloppe une opération pour ajouter des logs détaillés
  static Future<T> executeWithLogging<T>(
    Future<T> Function() operation, {
    String operationName = 'Opération',
  }) async {
    try {
      AppLogger.debug('Démarrage: $operationName');
      final result = await operation();
      AppLogger.success('$operationName: SUCCÈS');
      return result;
    } catch (e, stackTrace) {
      AppLogger.error('$operationName: ERREUR - $e', null, stackTrace);
      rethrow;
    }
  }

  /// Reconstruit l'écran avec un message d'erreur au lieu de rester sur le loading
  static Future<void> handleProviderError(
    BuildContext context,
    String error, {
    String title = 'Erreur',
    VoidCallback? onRetry,
  }) async {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: Text(title),
          content: Text(error),
          actions: [
            if (onRetry != null)
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  onRetry();
                },
                child: const Text('Réessayer'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}

/// Exception levée quand une opération dépasse le timeout
class TimeoutException implements Exception {
  final String message;
  final String operationName;
  final Duration timeout;

  TimeoutException({
    required this.message,
    required this.operationName,
    required this.timeout,
  });

  @override
  String toString() => message;
}
