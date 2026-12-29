import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'app_database.dart';
import 'backend_auth_client.dart';
import 'secure_token_store.dart';

/// Authenticated HTTP client that injects fresh Google OAuth2 bearer headers
/// on every request.
class GoogleAuthClient extends http.BaseClient {
  GoogleAuthClient(this._headersProvider, [http.Client? inner])
      : _inner = inner ?? http.Client();

  final Future<Map<String, String>> Function() _headersProvider;
  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final headers = await _headersProvider();
    request.headers.addAll(headers);
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}

class GoogleAuthService {
  GoogleAuthService({
    AppDatabase? database,
    BackendAuthClient? backendClient,
    SecureTokenStore? tokenStore,
    DateTime Function()? nowFn,
  })  : _database = database,
        _backendClient = backendClient ?? _defaultBackendClient(),
        _tokenStore = tokenStore ?? FlutterSecureTokenStore(),
        _nowFn = nowFn ?? DateTime.now;

  static const String tasksScope = 'https://www.googleapis.com/auth/tasks';
  static const String calendarScope =
      'https://www.googleapis.com/auth/calendar';
  static const String driveFileScope =
      'https://www.googleapis.com/auth/drive.file';
  static const List<String> openIdScopes = ['openid', 'email', 'profile'];

  /// Base URL for `hihuu-backend` (Cloudflare Worker + D1 Token Broker).
  /// Pass via: `--dart-define=API_BASE_URL=https://hihuu-backend.<subdom>.workers.dev`
  /// When empty, falls back to the client-only silent authorization flow.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// OAuth 2.0 **Web application** Client ID required by `google_sign_in` v7+
  /// on Android (Credential Manager). Pass via:
  /// `--dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_ID.apps.googleusercontent.com`
  /// or `--dart-define-from-file=dart_defines.json`.
  static const String _configuredServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );
  static const String _defaultDevServerClientId =
      '1024974905280-6bhk9b91v1k16kbn3u7kai84nv3mhk46.apps.googleusercontent.com';
  static const String _serverClientId = _configuredServerClientId != ''
      ? _configuredServerClientId
      : _defaultDevServerClientId;

  static const Duration _tokenRefreshBuffer = Duration(seconds: 90);

  static BackendAuthClient? _defaultBackendClient() {
    final trimmed = apiBaseUrl.trim();
    if (trimmed.isEmpty) return null;
    return BackendAuthClient(baseUrl: trimmed);
  }

  final AppDatabase? _database;
  final BackendAuthClient? _backendClient;
  final SecureTokenStore _tokenStore;
  final DateTime Function() _nowFn;

  static Future<void>? _initFuture;
  static GoogleSignInAccount? _cachedUser;
  static String? _sessionUserId;
  static String? _sessionEmail;
  static String? _cachedSessionToken;
  static String? _cachedBackendAccessToken;
  static DateTime? _cachedBackendTokenExpiresAt;
  static Set<String> _cachedGrantedScopes = <String>{};
  static final Map<String, Future<BackendGoogleTokenResult>>
      _inFlightBackendTokens = <String, Future<BackendGoogleTokenResult>>{};
  static bool _needsReauth = false;

  static final StreamController<GoogleSignInAccount?> _userStreamController =
      StreamController<GoogleSignInAccount?>.broadcast();
  static final StreamController<bool> _reauthStreamController =
      StreamController<bool>.broadcast();
  static StreamSubscription<GoogleSignInAuthenticationEvent>? _authEventsSub;

  GoogleSignIn get _googleSignIn => GoogleSignIn.instance;

  bool get isBackendEnabled => _backendClient != null;

  bool get needsReauth => _needsReauth;

  Stream<bool> get onReauthRequiredChanged => _reauthStreamController.stream;

  Set<String> get grantedScopes => Set.unmodifiable(_cachedGrantedScopes);

  /// Seeds the persisted session identity so cold-start and background calls
  /// can request OAuth2 access tokens silently without invoking Credential
  /// Manager's account-picker sheet.
  void setSessionHint({String? userId, String? email}) {
    _sessionUserId = userId;
    _sessionEmail = email;
  }

  static void _setNeedsReauth(bool value) {
    if (_needsReauth == value) return;
    _needsReauth = value;
    _reauthStreamController.add(value);
  }

  static void _clearBackendTokenCache() {
    _cachedBackendAccessToken = null;
    _cachedBackendTokenExpiresAt = null;
    _cachedGrantedScopes = <String>{};
    _inFlightBackendTokens.clear();
  }

  Future<String?> _readSessionToken() async {
    final cached = _cachedSessionToken;
    if (cached != null && cached.isNotEmpty) return cached;
    final stored = await _tokenStore.readSessionToken();
    if (stored != null && stored.isNotEmpty) {
      _cachedSessionToken = stored;
      return stored;
    }
    return null;
  }

  Future<void> _writeSessionToken(String token) async {
    final trimmed = token.trim();
    _cachedSessionToken = trimmed.isNotEmpty ? trimmed : null;
    await _tokenStore.writeSessionToken(trimmed);
  }

  Future<void> _deleteSessionToken() async {
    _cachedSessionToken = null;
    await _tokenStore.deleteSessionToken();
  }

  @visibleForTesting
  static void resetStaticStateForTesting() {
    _initFuture = null;
    _cachedUser = null;
    _sessionUserId = null;
    _sessionEmail = null;
    _cachedSessionToken = null;
    _clearBackendTokenCache();
    _needsReauth = false;
    _authEventsSub?.cancel();
    _authEventsSub = null;
  }

  /// Ensures [GoogleSignIn.instance.initialize] is called exactly once per
  /// isolate before any other sign-in or authorization calls.
  Future<void> ensureInitialized() {
    final existing = _initFuture;
    if (existing != null) return existing;
    final future = _initializeOnce().catchError((Object error, StackTrace st) {
      // Allow future callers to retry if initialization failed transiently.
      _initFuture = null;
      Error.throwWithStackTrace(error, st);
    });
    _initFuture = future;
    return future;
  }

  Future<void> _initializeOnce() async {
    if (_configuredServerClientId.isEmpty) {
      debugPrint(
        'WARNING: GOOGLE_SERVER_CLIENT_ID is not set via --dart-define; '
        'falling back to the default development client ID.',
      );
    }
    await _googleSignIn.initialize(
      serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
    );
    _authEventsSub ??= _googleSignIn.authenticationEvents.listen(
      (event) {
        switch (event) {
          case GoogleSignInAuthenticationEventSignIn(:final user):
            _cachedUser = user;
            _sessionUserId = user.id;
            _sessionEmail = user.email;
            _userStreamController.add(user);
          case GoogleSignInAuthenticationEventSignOut():
            _cachedUser = null;
            _sessionUserId = null;
            _sessionEmail = null;
            _userStreamController.add(null);
        }
      },
      onError: (_) {
        // Handled per-call by signIn / getAuthorizationHeaders.
      },
    );
  }

  GoogleSignInAccount? get currentUser => _cachedUser;

  bool get isSignedIn => _cachedUser != null;

  Stream<GoogleSignInAccount?> get onCurrentUserChanged =>
      _userStreamController.stream;

  Future<({String? userId, String? email})> _resolveSessionIdentity() async {
    if (_cachedUser != null) {
      return (userId: _cachedUser!.id, email: _cachedUser!.email);
    }
    if (_sessionEmail != null && _sessionEmail!.isNotEmpty) {
      return (userId: _sessionUserId, email: _sessionEmail);
    }
    try {
      final session =
          await (_database ?? AppDatabase.instance).getActiveSession();
      _sessionUserId = session?.userId;
      _sessionEmail = session?.email;
      return (userId: _sessionUserId, email: _sessionEmail);
    } catch (_) {
      return (userId: null, email: null);
    }
  }

  String _detectClientType() {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => 'web',
    };
  }

  String _detectDeviceName() {
    if (kIsWeb) return 'Web Browser';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android Device',
      TargetPlatform.iOS => 'iOS Device',
      _ => 'Flutter Device',
    };
  }

  String _scopeCacheKey(List<String> scopes) {
    final sorted = List<String>.of(scopes)..sort();
    return sorted.join(' ');
  }

  bool _isCachedBackendTokenValid(List<String> scopes) {
    final token = _cachedBackendAccessToken;
    final expiresAt = _cachedBackendTokenExpiresAt;
    if (token == null || token.isEmpty || expiresAt == null) return false;
    final nowUtc = _nowFn().toUtc();
    if (!expiresAt.toUtc().isAfter(nowUtc.add(_tokenRefreshBuffer))) {
      return false;
    }
    return _cachedGrantedScopes.containsAll(scopes);
  }

  void _updateBackendTokenCache({
    required String accessToken,
    required DateTime expiresAt,
    required List<String> grantedScopes,
  }) {
    _cachedBackendAccessToken = accessToken;
    _cachedBackendTokenExpiresAt = expiresAt;
    _cachedGrantedScopes = grantedScopes.toSet();
  }

  Future<BackendGoogleTokenResult> _fetchBackendTokenDeduplicated(
    BackendAuthClient backend,
    String sessionToken,
    List<String> scopes,
  ) {
    final key = _scopeCacheKey(scopes);
    final existing = _inFlightBackendTokens[key];
    if (existing != null) return existing;

    final future = backend
        .fetchGoogleAccessToken(
          sessionToken: sessionToken,
          scopes: scopes,
        )
        .whenComplete(() {
      _inFlightBackendTokens.remove(key);
    });

    _inFlightBackendTokens[key] = future;
    return future;
  }

  Future<Map<String, String>?> _upgradeBackendScopes(
    BackendAuthClient backend,
    String sessionToken,
    List<String> scopes,
  ) async {
    await ensureInitialized();
    String? serverAuthCode;

    final cached = _cachedUser;
    if (cached != null) {
      try {
        final serverAuth = await cached.authorizationClient.authorizeServer(
          scopes,
        );
        serverAuthCode = serverAuth?.serverAuthCode;
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) return null;
        rethrow;
      }
    } else {
      final identity = await _resolveSessionIdentity();
      final email = identity.email;
      if (email == null || email.isEmpty) return null;
      try {
        final serverData = await GoogleSignInPlatform.instance
            .serverAuthorizationTokensForScopes(
          ServerAuthorizationTokensForScopesParameters(
            request: AuthorizationRequestDetails(
              scopes: scopes,
              userId: identity.userId,
              email: email,
              promptIfUnauthorized: true,
            ),
          ),
        );
        serverAuthCode = serverData?.serverAuthCode;
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) return null;
        rethrow;
      }
    }

    if (serverAuthCode == null || serverAuthCode.isEmpty) {
      return null;
    }

    final upgraded = await backend.upgradeScopes(
      sessionToken: sessionToken,
      serverAuthCode: serverAuthCode,
    );
    _updateBackendTokenCache(
      accessToken: upgraded.googleAccessToken,
      expiresAt: upgraded.googleAccessTokenExpiresAt,
      grantedScopes: upgraded.grantedScopes,
    );
    _setNeedsReauth(false);
    return <String, String>{
      'Authorization': 'Bearer ${upgraded.googleAccessToken}',
    };
  }

  /// Fetches OAuth2 bearer headers for [scopes] without ever invoking
  /// `attemptLightweightAuthentication()` (which can show Android Credential
  /// Manager's account-picker bottom sheet on cold start).
  ///
  /// When `hihuu-backend` is enabled and a stored `hhu_` session token exists,
  /// short-lived Google access tokens are retrieved and cached via the backend
  /// Token Broker. Otherwise falls back to client-only silent lookup.
  Future<Map<String, String>?> getAuthorizationHeaders(
    List<String> scopes, {
    bool promptIfNecessary = false,
  }) async {
    final backend = _backendClient;
    if (backend != null) {
      if (_isCachedBackendTokenValid(scopes)) {
        return <String, String>{
          'Authorization': 'Bearer $_cachedBackendAccessToken',
        };
      }

      final sessionToken = await _readSessionToken();
      if (sessionToken != null && sessionToken.isNotEmpty) {
        try {
          final result = await _fetchBackendTokenDeduplicated(
            backend,
            sessionToken,
            scopes,
          );
          _updateBackendTokenCache(
            accessToken: result.accessToken,
            expiresAt: result.expiresAt,
            grantedScopes: result.grantedScopes,
          );
          _setNeedsReauth(false);
          return <String, String>{
            'Authorization': 'Bearer ${result.accessToken}',
          };
        } on BackendAuthException catch (e) {
          if (e.isInsufficientScope) {
            if (promptIfNecessary) {
              return _upgradeBackendScopes(backend, sessionToken, scopes);
            }
            return null;
          }
          if (e.isReauthRequired) {
            await _deleteSessionToken();
            _clearBackendTokenCache();
            _setNeedsReauth(true);
            return null;
          }
          rethrow;
        }
      }
    }

    return _getClientOnlyAuthorizationHeaders(
      scopes,
      promptIfNecessary: promptIfNecessary,
    );
  }

  Future<Map<String, String>?> _getClientOnlyAuthorizationHeaders(
    List<String> scopes, {
    required bool promptIfNecessary,
  }) async {
    await ensureInitialized();
    final cached = _cachedUser;
    if (cached != null) {
      return cached.authorizationClient.authorizationHeaders(
        scopes,
        promptIfNecessary: promptIfNecessary,
      );
    }

    final identity = await _resolveSessionIdentity();
    final email = identity.email;
    if (email == null || email.isEmpty) {
      return null;
    }

    ClientAuthorizationTokenData? tokens;
    try {
      tokens = await GoogleSignInPlatform.instance
          .clientAuthorizationTokensForScopes(
        ClientAuthorizationTokensForScopesParameters(
          request: AuthorizationRequestDetails(
            scopes: scopes,
            userId: identity.userId,
            email: email,
            promptIfUnauthorized: false,
          ),
        ),
      );
    } on GoogleSignInException {
      tokens = null;
    }

    if ((tokens == null || tokens.accessToken.isEmpty) && promptIfNecessary) {
      tokens = await GoogleSignInPlatform.instance
          .clientAuthorizationTokensForScopes(
        ClientAuthorizationTokensForScopesParameters(
          request: AuthorizationRequestDetails(
            scopes: scopes,
            userId: identity.userId,
            email: email,
            promptIfUnauthorized: true,
          ),
        ),
      );
    }

    if (tokens == null || tokens.accessToken.isEmpty) {
      return null;
    }
    return <String, String>{
      'Authorization': 'Bearer ${tokens.accessToken}',
      'X-Goog-AuthUser': '0',
    };
  }

  /// Returns `true` when valid authorization for [scopes] can be obtained
  /// silently without prompting the user.
  Future<bool> hasSilentAuthorization(List<String> scopes) async {
    try {
      final headers = await getAuthorizationHeaders(
        scopes,
        promptIfNecessary: false,
      );
      return headers != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestCalendarScope() async {
    try {
      final headers = await getAuthorizationHeaders(
        const [calendarScope],
        promptIfNecessary: true,
      );
      return headers != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestDriveFileScope() async {
    try {
      final headers = await getAuthorizationHeaders(
        const [driveFileScope],
        promptIfNecessary: true,
      );
      return headers != null;
    } catch (_) {
      return false;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    await ensureInitialized();
    try {
      final account = await _googleSignIn.authenticate(
        scopeHint: const [tasksScope, calendarScope],
      );
      final backend = _backendClient;

      if (backend != null) {
        GoogleSignInServerAuthorization? serverAuth;
        try {
          serverAuth = await account.authorizationClient.authorizeServer(
            const [...openIdScopes, tasksScope, calendarScope],
          );
        } on GoogleSignInException {
          serverAuth = await account.authorizationClient.authorizeServer(
            const [...openIdScopes, tasksScope],
          );
        }

        final serverAuthCode = serverAuth?.serverAuthCode;
        if (serverAuthCode == null || serverAuthCode.isEmpty) {
          throw StateError(
            'Google did not return a server authorization code. Check GOOGLE_SERVER_CLIENT_ID.',
          );
        }

        final authResult = await backend.authenticateWithGoogle(
          serverAuthCode: serverAuthCode,
          idToken: account.authentication.idToken,
          clientType: _detectClientType(),
          deviceName: _detectDeviceName(),
        );

        await _writeSessionToken(authResult.sessionToken);
        _updateBackendTokenCache(
          accessToken: authResult.googleAccessToken,
          expiresAt: authResult.googleAccessTokenExpiresAt,
          grantedScopes: authResult.grantedScopes,
        );
        _setNeedsReauth(false);
        _cachedUser = account;
        _sessionUserId = account.id;
        _sessionEmail = account.email;
        return account;
      }

      _cachedUser = account;
      _sessionUserId = account.id;
      _sessionEmail = account.email;
      // Ensure required Tasks access (and request Calendar if convenient)
      // right after authentication so API calls work immediately.
      try {
        await account.authorizationClient.authorizeScopes(
          const [tasksScope, calendarScope],
        );
      } on GoogleSignInException {
        // Fall back to Tasks-only scope if combined consent was declined.
        await account.authorizationClient.authorizeScopes(const [tasksScope]);
      }
      _setNeedsReauth(false);
      return account;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  Future<List<BackendSessionInfo>> listSessions() async {
    final backend = _backendClient;
    if (backend == null) {
      throw const BackendAuthException(
        code: 'BACKEND_DISABLED',
        message: 'Backend session management is not configured.',
      );
    }
    final sessionToken = await _readSessionToken();
    if (sessionToken == null || sessionToken.isEmpty) {
      throw const BackendAuthException(
        code: 'UNAUTHORIZED',
        message: 'No active backend session token.',
      );
    }
    return backend.listSessions(sessionToken: sessionToken);
  }

  Future<void> revokeSession(String sessionId) async {
    final backend = _backendClient;
    if (backend == null) {
      throw const BackendAuthException(
        code: 'BACKEND_DISABLED',
        message: 'Backend session management is not configured.',
      );
    }
    final sessionToken = await _readSessionToken();
    if (sessionToken == null || sessionToken.isEmpty) {
      throw const BackendAuthException(
        code: 'UNAUTHORIZED',
        message: 'No active backend session token.',
      );
    }
    await backend.revokeSession(
      sessionToken: sessionToken,
      sessionId: sessionId,
    );
  }

  Future<({BackendAuthClient backend, String token})> _requireBackendAuth() async {
    final backend = _backendClient;
    if (backend == null) {
      throw const BackendAuthException(
        code: 'BACKEND_DISABLED',
        message: 'Backend cloud belum dikonfigurasi.',
      );
    }
    final sessionToken = await _readSessionToken();
    if (sessionToken == null || sessionToken.isEmpty) {
      throw const BackendAuthException(
        code: 'UNAUTHORIZED',
        message: 'Sesi backend tidak aktif. Silakan login ulang.',
      );
    }
    return (backend: backend, token: sessionToken);
  }

  Future<({bool fetched, String? nickname})> fetchRemoteNickname() async {
    final backend = _backendClient;
    if (backend == null) return (fetched: false, nickname: null);
    final sessionToken = await _readSessionToken();
    if (sessionToken == null || sessionToken.isEmpty) {
      return (fetched: false, nickname: null);
    }
    try {
      final me = await backend.getMe(sessionToken: sessionToken);
      return (fetched: true, nickname: me.user.nickname);
    } catch (_) {
      return (fetched: false, nickname: null);
    }
  }

  Future<bool> updateRemoteNickname(String? nickname) async {
    final backend = _backendClient;
    if (backend == null) return false;
    final sessionToken = await _readSessionToken();
    if (sessionToken == null || sessionToken.isEmpty) return false;
    try {
      await backend.updateNickname(
        sessionToken: sessionToken,
        nickname: nickname,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<CloudBackupMetadata?> getCloudBackupMetadata() async {
    final auth = await _requireBackendAuth();
    return auth.backend.getBackupMetadata(sessionToken: auth.token);
  }

  Future<CloudBackupMetadata> uploadCloudBackup({
    required String payloadJson,
    int version = 1,
    int? notesCount,
    int? focusSessionsCount,
    int? habitsCount,
    int? journalsCount,
  }) async {
    final auth = await _requireBackendAuth();
    return auth.backend.uploadBackup(
      sessionToken: auth.token,
      payloadJson: payloadJson,
      version: version,
      notesCount: notesCount,
      focusSessionsCount: focusSessionsCount,
      habitsCount: habitsCount,
      journalsCount: journalsCount,
    );
  }

  Future<List<CloudBackupSnapshot>> listCloudBackupHistory() async {
    final auth = await _requireBackendAuth();
    return auth.backend.listBackupHistory(sessionToken: auth.token);
  }

  Future<CloudBackupData> downloadCloudBackupSnapshot(String snapshotId) async {
    final auth = await _requireBackendAuth();
    return auth.backend.downloadBackupSnapshot(
      sessionToken: auth.token,
      snapshotId: snapshotId,
    );
  }

  Future<CloudBackupData> downloadCloudBackup() async {
    final auth = await _requireBackendAuth();
    return auth.backend.downloadBackup(sessionToken: auth.token);
  }

  Future<bool> deleteCloudBackup() async {
    final auth = await _requireBackendAuth();
    return auth.backend.deleteBackup(sessionToken: auth.token);
  }

  Future<void> _signOutBackend({
    required bool revokeGoogle,
    bool allDevices = false,
  }) async {
    final backend = _backendClient;
    final sessionToken = await _readSessionToken();
    if (backend != null && sessionToken != null && sessionToken.isNotEmpty) {
      try {
        await backend.logout(
          sessionToken: sessionToken,
          allDevices: allDevices,
          revokeGoogle: revokeGoogle,
        );
      } catch (_) {
        // Best-effort backend revocation so offline sign-out always succeeds.
      }
    }
    await _deleteSessionToken();
    _clearBackendTokenCache();
    _setNeedsReauth(false);
  }

  Future<void> signOut({bool allDevices = false}) async {
    await ensureInitialized();
    await _signOutBackend(revokeGoogle: false, allDevices: allDevices);
    await _googleSignIn.signOut();
    _cachedUser = null;
    _sessionUserId = null;
    _sessionEmail = null;
  }

  Future<void> disconnect() async {
    await ensureInitialized();
    await _signOutBackend(revokeGoogle: true);
    await _googleSignIn.disconnect();
    _cachedUser = null;
    _sessionUserId = null;
    _sessionEmail = null;
  }

  /// Creates an authenticated HTTP client using the active Google account,
  /// backend Token Broker session, or persisted session identity for [scopes].
  GoogleAuthClient createAuthClient({
    List<String> scopes = const [tasksScope],
    bool promptIfNecessary = false,
  }) {
    return GoogleAuthClient(() async {
      final headers = await getAuthorizationHeaders(
        scopes,
        promptIfNecessary: promptIfNecessary,
      );
      if (headers == null) {
        throw StateError(
          'Missing Google authorization for requested scopes. Please sign in again.',
        );
      }
      return headers;
    });
  }
}
