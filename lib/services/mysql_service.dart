import 'package:mysql1/mysql1.dart' as mysql;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';
import '../utils/exception_handler.dart';
import '../utils/app_logger.dart';
import 'connection_pool_service.dart';
import 'migration_service.dart';
import 'schema_initialization_service.dart';
import 'secure_storage_service.dart';
import 'logging_service.dart'; // Ajout

class MySQLConfig {
  final String host;
  final int port;
  final String user;
  final String password;
  final String database;

  MySQLConfig({
    required this.host,
    required this.port,
    required this.user,
    required this.password,
    required this.database,
  });

  factory MySQLConfig.fromDefaults() {
    return MySQLConfig(
      host: 'localhost',
      port: 3306,
      user: '',
      password: '',
      database: 'Prospectius',
    );
  }

  factory MySQLConfig.fromJson(Map<String, dynamic> json) {
    return MySQLConfig(
      host: json['host'] ?? 'localhost',
      port: json['port'] ?? 3306,
      user: json['user'] ?? '',
      password: json['password'] ?? '',
      database: json['database'] ?? 'Prospectius',
    );
  }

  Map<String, dynamic> toJson({bool includePassword = false}) => {
        'host': host,
        'port': port,
        'user': user,
        if (includePassword) 'password': password,
        'database': database,
      };

  mysql.ConnectionSettings toConnectionSettings() {
    return mysql.ConnectionSettings(
      host: host,
      port: port,
      user: user,
      password: password,
      db: database,
      timeout: const Duration(seconds: 30),
    );
  }
}

class MySQLService {
  static final MySQLService _instance = MySQLService._internal();

  mysql.MySqlConnection? _connection;
  MySQLConfig _config = MySQLConfig.fromDefaults();
  bool _isConnected = false;
  MigrationService? _migrationService;
  final ConnectionPoolService _pool = ConnectionPoolService();
  bool _usePool = false;
  Future<void>? _connectOperation;
  final SecureStorageService _secureStorage = SecureStorageService();

  factory MySQLService() {
    return _instance;
  }

  MySQLService._internal();

  bool get isConnected => _isConnected;
  MySQLConfig get config => _config;
  MigrationService? get migrationService => _migrationService;

  /// Obtient la connexion MySQL (usage interne pour transactions)
  mysql.MySqlConnection getConnection() {
    if (_connection == null || !_isConnected) {
      throw ConnectionException(
        message: 'MySQL non connecté',
        code: 'NOT_CONNECTED',
      );
    }
    return _connection!;
  }

  /// Exécute [block] dans une transaction (commit, ou rollback en cas
  /// d'erreur), sur une connexion du pool quand il est disponible.
  Future<T?> transaction<T>(
    Future<T> Function(mysql.TransactionContext) block,
  ) async {
    try {
      if (_usePool && _pool.isInitialized) {
        return await _pool
            .execute((connection) => connection.transaction(block));
      }
      return await getConnection().transaction(block);
    } on mysql.MySqlException catch (e, stackTrace) {
      if (!_isPrivilegeError(e)) rethrow;
      throw _permissionDenied(e, stackTrace);
    }
  }

  Future<void> _connectInternal(
    MySQLConfig config, {
    bool runMigrations = true,
    bool initPool = true,
    bool persistConfig = true,
  }) async {
    AppLogger.info('Connexion à MySQL: ${config.host}:${config.port}');
    if (_pool.isInitialized) {
      await _pool.closeAll();
    }
    _usePool = false;
    final previousConnection = _connection;
    _connection = null;
    _isConnected = false;
    if (previousConnection != null) {
      try {
        await previousConnection.close();
      } catch (e) {
        AppLogger.warning(
            'Erreur lors de la fermeture de l’ancienne connexion: $e');
      }
    }
    _config = config;
    _connection = await mysql.MySqlConnection.connect(
      config.toConnectionSettings(),
    );
    _isConnected = true;

    if (runMigrations) {
      _migrationService = MigrationService(_connection!);
      try {
        await SchemaInitializationService(_connection!).initializeSchema();
        await _migrationService!.runPendingMigrations();
      } catch (e) {
        if (e is! mysql.MySqlException || !_isPrivilegeError(e)) {
          AppLogger.error('Erreur lors de l\'initialisation du schéma', e);
          await disconnect();
          rethrow;
        }
        // Poste commercial : le schéma est maintenu par le compte MySQL admin.
        AppLogger.warning(
            'Compte MySQL sans droits de schéma, migrations ignorées');
      }

      if (persistConfig) {
        await saveConfig(config);
      }
    }

    if (initPool) {
      try {
        await _pool.initialize(config);
        _usePool = _pool.isInitialized;
      } catch (e) {
        _usePool = false;
        AppLogger.warning('Pool de connexions non initialisé: $e');
      }
    }
  }

  Future<void> _reconnect() async {
    final ongoing = _connectOperation;
    if (ongoing != null) {
      await ongoing;
      return;
    }
    final hadPool = _pool.isInitialized;
    final operation = _connectInternal(
      _config,
      runMigrations: false,
      initPool: false,
      persistConfig: false,
    );
    _connectOperation = operation;
    try {
      await operation;
    } finally {
      if (identical(_connectOperation, operation)) {
        _connectOperation = null;
      }
    }

    if (hadPool) {
      try {
        await _pool.initialize(_config);
        _usePool = _pool.isInitialized;
      } catch (e) {
        _usePool = false;
        AppLogger.warning('Pool non reinitialise: $e');
      }
    }
  }

  Future<void> loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final configJson = prefs.getString('mysql_config');
      if (configJson != null) {
        try {
          final configMap = jsonDecode(configJson) as Map<String, dynamic>;
          final securePassword = await _secureStorage.getDbPassword();
          _config = MySQLConfig.fromJson(configMap);
          if (securePassword != null) {
            _config = MySQLConfig(
              host: _config.host,
              port: _config.port,
              user: _config.user,
              password: securePassword,
              database: _config.database,
            );
          }
          AppLogger.info('Configuration MySQL chargée');
        } catch (e) {
          AppLogger.warning(
              'Erreur lors du parsing de la config: $e, utilisation des paramètres par défaut');
          _config = MySQLConfig.fromDefaults();
        }
      } else {
        _config = MySQLConfig.fromDefaults();
      }
    } catch (e) {
      AppLogger.error('Erreur lors du chargement de la config', e);
      _config = MySQLConfig.fromDefaults();
    }
  }

  Future<void> saveConfig(MySQLConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final configJson = jsonEncode(config.toJson());
      await prefs.setString('mysql_config', configJson);
      if (config.password.isNotEmpty) {
        await _secureStorage.saveDbPassword(config.password);
      }
      _config = config;
      AppLogger.success('Configuration MySQL sauvegardée');
    } catch (e) {
      AppLogger.error('Erreur lors de la sauvegarde de la config', e);
      rethrow;
    }
  }

  Future<bool> connect(MySQLConfig config) async {
    final ongoing = _connectOperation;
    if (ongoing != null) {
      await ongoing;
      return _isConnected;
    }
    final operation = _connectInternal(config);
    _connectOperation = operation;
    try {
      await operation;
      AppLogger.success('Connexion MySQL établie');
      return true;
    } on ConnectionException {
      _isConnected = false;
      AppLogger.error('Erreur de connexion à MySQL');
      rethrow;
    } catch (e, stackTrace) {
      _isConnected = false;
      AppLogger.error('Erreur lors de la connexion MySQL', e, stackTrace);
      throw ConnectionException(
        message: 'Impossible de se connecter à la base de données: $e',
        originalException: e is Exception ? e : null,
        stackTrace: stackTrace,
      );
    } finally {
      if (identical(_connectOperation, operation)) {
        _connectOperation = null;
      }
    }
  }

  Future<void> disconnect() async {
    try {
      if (_pool.isInitialized) {
        await _pool.closeAll();
      }
      if (_connection != null) {
        await _connection!.close();
        _connection = null;
        _isConnected = false;
        _usePool = false;
        AppLogger.info('Déconnecté de MySQL');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de la déconnexion', e, stackTrace);
      rethrow;
    }
  }

  Future<mysql.Result> query(String sql,
      [List<dynamic> values = const []]) async {
    int retryCount = 0;
    const maxRetries = 3;

    while (true) {
      try {
        if (_connection == null || !_isConnected) {
          AppLogger.warning('Tentative de reconnexion automatique...');
          await _reconnect();
        }

        if (_usePool && _pool.isInitialized) {
          return await _pool.execute((connection) async {
            final results = await connection.query(sql, values);
            AppLogger.debug('SQL Execute: $sql | Rows: ${results.length}');
            return results;
          });
        }

        final results = await _connection!.query(sql, values);
        AppLogger.debug('SQL Execute: $sql | Rows: ${results.length}');
        return results;
      } catch (e, stackTrace) {
        retryCount++;
        AppLogger.warning(
            'Échec de la requête (tentative $retryCount/$maxRetries): $e');
        LoggingService()
            .logError('Erreur SQL (tentative $retryCount): $e', stackTrace);
        if (e is mysql.MySqlException && _isPrivilegeError(e)) {
          throw _permissionDenied(e, stackTrace);
        }
        final canRetry = _isReadOnly(sql) && _isConnectionFailure(e);
        if (!canRetry) {
          throw DatabaseException(
            message: 'Erreur SQL: $e',
            originalException: e is Exception ? e : null,
            stackTrace: stackTrace,
          );
        }
        _isConnected = false;

        if (retryCount >= maxRetries) {
          throw DatabaseException(
            message:
                'Erreur réseau persistante avec la base de données. Vérifiez votre connexion.',
            originalException: e is Exception ? e : null,
          );
        }

        // Attendre un peu avant de réessayer
        await Future.delayed(Duration(milliseconds: 500 * retryCount));
      }
    }
  }

  /// 1044 : base refusée, 1142 : table refusée, 1143 : colonne refusée.
  bool _isPrivilegeError(mysql.MySqlException e) =>
      const {1044, 1142, 1143}.contains(e.errorNumber);

  DatabaseException _permissionDenied(
    mysql.MySqlException e,
    StackTrace stackTrace,
  ) =>
      DatabaseException(
        message: 'Votre compte MySQL n\'a pas les droits pour cette action.',
        code: 'DB_PERMISSION_DENIED',
        originalException: e,
        stackTrace: stackTrace,
      );

  bool _isReadOnly(String sql) {
    final normalized = sql.trimLeft().toLowerCase();
    return normalized.startsWith('select ') ||
        normalized.startsWith('show ') ||
        normalized.startsWith('describe ') ||
        normalized.startsWith('explain ');
  }

  bool _isConnectionFailure(Object error) {
    if (error is mysql.MySqlException) {
      return const {
        1040,
        1042,
        1047,
        1080,
        1129,
        1158,
        1159,
        1160,
        1161,
        1205,
        1213,
        2002,
        2003,
        2006,
        2013,
      }.contains(error.errorNumber);
    }
    return error is ConnectionException || error is TimeoutException;
  }

  Future<void> close() async {
    await disconnect();
  }

  /// Récupère la version du serveur de base de données
  Future<String> getDatabaseVersion() async {
    try {
      final results = await query('SELECT VERSION() as version');
      return results.first['version'] as String;
    } catch (_) {
      return 'Inconnue';
    }
  }

  /// Retourne le mode de connexion actuel
  String getConnectionMode() {
    return _usePool ? 'Pool de connexions (Optimisé)' : 'Connexion unique';
  }
}
