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

  GoogleAuthService()
      : _googleSignIn = GoogleSignIn(
          scopes: const [
            'email',
            tasksScope,
            calendarScope,
          ],
        );

  final GoogleSignIn _googleSignIn;

  GoogleSignInAccount? get currentUser => _googleSignIn.currentUser;

  bool get isSignedIn => _googleSignIn.currentUser != null;

  Stream<GoogleSignInAccount?> get onCurrentUserChanged =>
      _googleSignIn.onCurrentUserChanged;

  Future<bool> requestCalendarScope() async {
    try {
      return await _googleSignIn.requestScopes(const [calendarScope]);
    } catch (_) {
      return false;
    }
  }

  Future<GoogleSignInAccount?> signInSilently() async {
    try {
      return await _googleSignIn.signInSilently();
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    return _googleSignIn.signIn();
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }

  Future<void> disconnect() async {
    await _googleSignIn.disconnect();
  }

  /// Creates an authenticated HTTP client using the active Google account.
  /// Throws [StateError] if no user is currently signed in.
  GoogleAuthClient createAuthClient() {
    final account = _googleSignIn.currentUser;
    if (account == null) {
      throw StateError('User is not signed in to Google.');
    }
    return GoogleAuthClient(() async {
      final active = _googleSignIn.currentUser ?? await signInSilently();
      if (active == null) {
        throw StateError('Google session expired. Please sign in again.');
      }
      return active.authHeaders;
    });
  }
}
