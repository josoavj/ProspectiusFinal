import 'package:material_ui/material_ui.dart';
import '../models/stats.dart';
import '../core/di/service_locator.dart';
import '../domain/repositories/i_prospect_repository.dart';
import '../services/error_handling_service.dart';
import '../utils/app_logger.dart';

class StatsProvider extends ChangeNotifier {
  List<ProspectStats> _prospectStats = [];
  ConversionStats? _conversionStats;
  bool _isLoading = false;
  String? _error;
  int _loadingCount = 0;

  List<ProspectStats> get prospectStats => _prospectStats;
  ConversionStats? get conversionStats => _conversionStats;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final IProspectRepository _repository;

  StatsProvider({IProspectRepository? repository})
      : _repository = repository ?? sl.prospectRepository;

  void _setLoading(bool loading) {
    if (loading) {
      _loadingCount++;
    } else {
      _loadingCount--;
    }
    _isLoading = _loadingCount > 0;
    notifyListeners();
  }

  Future<void> loadAllStats(int userId, String userRole) async {
    _error = null;
    _setLoading(true);

    try {
      AppLogger.info(
          'Démarrage du chargement des stats pour user: $userId (Role: $userRole)');
      final results = await Future.wait([
        ErrorHandlingService.executeWithTimeout(
          () => _repository.getStats(userId, userRole),
          operationName: 'Chargement des statistiques',
          timeout: const Duration(seconds: 30),
        ),
        ErrorHandlingService.executeWithTimeout(
          () => _repository.getConversionStats(userId, userRole),
          operationName: 'Chargement des statistiques de conversion',
          timeout: const Duration(seconds: 30),
        ),
      ]);

      _prospectStats = results[0] as List<ProspectStats>;
      _conversionStats = results[1] as ConversionStats;
      AppLogger.success(
          'Stats chargées avec succès: ${_prospectStats.length} statuts, taux: ${_conversionStats?.conversionRate}');
    } on TimeoutException catch (e) {
      _error = 'Timeout: ${e.message}';
      AppLogger.error(
          'Timeout lors du chargement des stats: ${e.message}', null);
      notifyListeners(); // S'assurer que les listeners sont notifiés même en cas d'erreur
    } catch (e, stackTrace) {
      _error = 'Erreur: $e';
      AppLogger.error('Erreur lors du chargement des stats', e, stackTrace);
      notifyListeners(); // S'assurer que les listeners sont notifiés même en cas d'erreur
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadProspectStats(int userId, String userRole) async {
    _error = null;
    _setLoading(true);

    try {
      _prospectStats = await ErrorHandlingService.executeWithTimeout(
        () => _repository.getStats(userId, userRole),
        operationName: 'Chargement des statistiques',
        timeout: const Duration(seconds: 30),
      );
      AppLogger.success('Stats prospects chargées: ${_prospectStats.length}');
    } on TimeoutException catch (e) {
      _error = 'Timeout: ${e.message}';
      AppLogger.error('Timeout lors du chargement des stats', null);
      notifyListeners();
    } catch (e, stackTrace) {
      _error = 'Erreur: $e';
      AppLogger.error('Erreur lors du chargement des stats', e, stackTrace);
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadConversionStats(int userId, String userRole) async {
    _error = null;
    _setLoading(true);

    try {
      _conversionStats = await ErrorHandlingService.executeWithTimeout(
        () => _repository.getConversionStats(userId, userRole),
        operationName: 'Chargement des statistiques de conversion',
        timeout: const Duration(seconds: 30),
      );
      AppLogger.success(
          'Stats conversion chargées: ${_conversionStats?.conversionRate}');
    } on TimeoutException catch (e) {
      _error = 'Timeout: ${e.message}';
      AppLogger.error(
          'Timeout lors du chargement des stats de conversion', null);
      notifyListeners();
    } catch (e, stackTrace) {
      _error = 'Erreur: $e';
      AppLogger.error(
          'Erreur lors du chargement des stats de conversion', e, stackTrace);
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
