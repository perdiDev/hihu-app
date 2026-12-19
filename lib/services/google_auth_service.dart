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

  /// OAuth 2.0 **Web application** Client ID required by `google_sign_in` v7+
  /// on Android (Credential Manager). Pass via:
  /// `--dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_ID.apps.googleusercontent.com`
  /// or `--dart-define-from-file=dart_defines.json`.
  static const String _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '905035486692-6umaapbd0rte76bn29amsd28h4s0649k.apps.googleusercontent.com',
  );

  static Future<void>? _initFuture;
  static GoogleSignInAccount? _cachedUser;
  static final StreamController<GoogleSignInAccount?> _userStreamController =
      StreamController<GoogleSignInAccount?>.broadcast();
  static StreamSubscription<GoogleSignInAuthenticationEvent>? _authEventsSub;

  GoogleSignIn get _googleSignIn => GoogleSignIn.instance;

  /// Ensures [GoogleSignIn.instance.initialize] is called exactly once per
  /// isolate before any other sign-in or authorization calls.
  Future<void> ensureInitialized() {
    return _initFuture ??= _initializeOnce();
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

  Future<GoogleSignInAccount?> signInSilently() async {
    await ensureInitialized();
    try {
      final attempt = _googleSignIn.attemptLightweightAuthentication();
      final account = attempt != null ? await attempt : null;
      _cachedUser = account;
      return account;
    } catch (_) {
      return null;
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
    await _googleSignIn.signOut();
    _cachedUser = null;
  }

  Future<void> disconnect() async {
    await ensureInitialized();
    await _googleSignIn.disconnect();
    _cachedUser = null;
  }

  /// Creates an authenticated HTTP client using the active Google account for
  /// the requested [scopes].
  /// Throws [StateError] if no user is currently signed in or authorized.
  GoogleAuthClient createAuthClient({
    List<String> scopes = const [tasksScope],
    bool promptIfNecessary = false,
  }) {
    final account = _cachedUser;
    if (account == null) {
      throw StateError('User is not signed in to Google.');
    }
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
