import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import '../env/app_env.dart';

/// Central holder for Appwrite clients. Constructed once in `main()` and
/// registered with GetIt; features access via injector.
class AppwriteService {
  AppwriteService()
      : _client = Client()
          .setEndpoint(AppEnv.appwriteEndpoint)
          .setProject(AppEnv.appwriteProjectId),
        _account = null,
        _databases = null,
        _storage = null,
        _functions = null,
        _realtime = null,
        _teams = null;

  late final Client _client;
  Account? _account;
  Databases? _databases;
  Storage? _storage;
  Functions? _functions;
  Realtime? _realtime;
  Teams? _teams;

  Client get client => _client;
  Account get account => _account ??= Account(_client);
  Databases get databases => _databases ??= Databases(_client);
  Storage get storage => _storage ??= Storage(_client);
  Functions get functions => _functions ??= Functions(_client);
  Realtime get realtime => _realtime ??= Realtime(_client);
  Teams get teams => _teams ??= Teams(_client);

  /// Attach a session secret when Appwrite returns one.
  ///
  /// On Flutter IO the SDK also persists cookies; Cloud often returns an empty
  /// `session.secret` and auth relies on that cookie jar instead.
  void applySession(models.Session session) {
    final secret = session.secret;
    if (secret.isNotEmpty) {
      _client.setSession(secret);
    }
  }

  /// Drop any explicit session header. Prefer cookies after logout/login —
  /// `setSession('')` can leave an empty `X-Appwrite-Session` that overrides
  /// a valid cookie and forces guest requests.
  void clearSession() {
    _client.config.remove('session');
    // Best-effort: overwrite with a sentinel only if a secret was previously set.
    // Empty string is intentionally avoided.
  }

  String fileView(String bucketId, String? fileId) {
    if (fileId == null || fileId.isEmpty) return '';
    return '${AppEnv.appwriteEndpoint}/storage/buckets/$bucketId/files/$fileId/view'
        '?project=${AppEnv.appwriteProjectId}';
  }

  /// Resized preview for feed grids — much faster than full `/view`.
  String filePreview(
    String bucketId,
    String? fileId, {
    int width = 720,
    int quality = 70,
  }) {
    if (fileId == null || fileId.isEmpty) return '';
    return '${AppEnv.appwriteEndpoint}/storage/buckets/$bucketId/files/$fileId/preview'
        '?width=$width&quality=$quality&project=${AppEnv.appwriteProjectId}';
  }
}
