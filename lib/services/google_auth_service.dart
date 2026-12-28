import 'dart:async';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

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
  static const String tasksScope = 'https://www.googleapis.com/auth/tasks';
  static const String calendarScope =
      'https://www.googleapis.com/auth/calendar';
  static const String driveFileScope =
      'https://www.googleapis.com/auth/drive.file';

  /// OAuth 2.0 **Web application** Client ID required by `google_sign_in` v7+
  /// on Android (Credential Manager). Pass via:
  /// `--dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_ID.apps.googleusercontent.com`
  /// or `--dart-define-from-file=dart_defines.json`.
  static const String _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '1024974905280-6bhk9b91v1k16kbn3u7kai84nv3mhk46.apps.googleusercontent.com',
  );

  static Future<void>? _initFuture;
  static Future<GoogleSignInAccount?>? _silentSignInFuture;
  static GoogleSignInAccount? _cachedUser;
  static final StreamController<GoogleSignInAccount?> _userStreamController =
      StreamController<GoogleSignInAccount?>.broadcast();
  static StreamSubscription<GoogleSignInAuthenticationEvent>? _authEventsSub;

  GoogleSignIn get _googleSignIn => GoogleSignIn.instance;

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
    await _googleSignIn.initialize(
      serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
    );
    _authEventsSub ??= _googleSignIn.authenticationEvents.listen(
      (event) {
        switch (event) {
          case GoogleSignInAuthenticationEventSignIn(:final user):
            _cachedUser = user;
            _userStreamController.add(user);
          case GoogleSignInAuthenticationEventSignOut():
            _cachedUser = null;
            _userStreamController.add(null);
        }
      },
      onError: (_) {
        // Handled per-call by signIn / signInSilently.
      },
    );
  }

  GoogleSignInAccount? get currentUser => _cachedUser;

  bool get isSignedIn => _cachedUser != null;

  Stream<GoogleSignInAccount?> get onCurrentUserChanged =>
      _userStreamController.stream;

  Future<bool> requestCalendarScope() async {
    await ensureInitialized();
    final account = _cachedUser;
    if (account == null) return false;
    try {
      await account.authorizationClient.authorizeScopes(const [calendarScope]);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestDriveFileScope() async {
    await ensureInitialized();
    final account = _cachedUser ?? await signInSilently();
    if (account == null) return false;
    try {
      await account.authorizationClient.authorizeScopes(const [driveFileScope]);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Attempts to restore the active Google account without prompting the user
  /// unnecessarily.
  ///
  /// Uses single-flight deduplication so concurrent callers on cold start (e.g.
  /// Tasks + Calendar + widget deep-link) share a single Credential Manager
  /// request instead of firing overlapping sign-in prompts.
  Future<GoogleSignInAccount?> signInSilently() {
    if (_cachedUser != null) {
      return Future.value(_cachedUser);
    }
    final inFlight = _silentSignInFuture;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _performSilentSignIn();
    _silentSignInFuture = future;
    return future;
  }

  Future<GoogleSignInAccount?> _performSilentSignIn() async {
    try {
      await ensureInitialized();
      if (_cachedUser != null) return _cachedUser;
      final attempt = _googleSignIn.attemptLightweightAuthentication();
      final account = attempt != null ? await attempt : null;
      if (account != null) {
        _cachedUser = account;
      }
      return _cachedUser ?? account;
    } catch (_) {
      return _cachedUser;
    } finally {
      _silentSignInFuture = null;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    await ensureInitialized();
    try {
      final account = await _googleSignIn.authenticate(
        scopeHint: const [tasksScope, calendarScope],
      );
      _cachedUser = account;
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
      return account;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    await ensureInitialized();
    _silentSignInFuture = null;
    await _googleSignIn.signOut();
    _cachedUser = null;
  }

  Future<void> disconnect() async {
    await ensureInitialized();
    _silentSignInFuture = null;
    await _googleSignIn.disconnect();
    _cachedUser = null;
  }

  /// Creates an authenticated HTTP client using the active Google account for
  /// the requested [scopes].
  ///
  /// If [_cachedUser] is not yet hydrated in memory (e.g. immediately after a
  /// fast local-first launch), it attempts a silent sign-in on first request.
  GoogleAuthClient createAuthClient({
    List<String> scopes = const [tasksScope],
    bool promptIfNecessary = false,
  }) {
    return GoogleAuthClient(() async {
      final active = _cachedUser ?? await signInSilently();
      if (active == null) {
        throw StateError('Google session expired. Please sign in again.');
      }
      final headers = await active.authorizationClient.authorizationHeaders(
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
