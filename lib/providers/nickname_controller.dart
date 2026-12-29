import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/google_auth_service.dart';

/// Persists the user's preferred nickname locally and syncs it online with
/// `hihuu-backend` for Google-signed-in accounts so returning users don't
/// have to re-enter their nickname.
class NicknameController extends ChangeNotifier {
  NicknameController({
    GoogleAuthService? authService,
    Future<({bool fetched, String? nickname})> Function()? fetchRemoteNickname,
    Future<bool> Function(String? nickname)? updateRemoteNickname,
    bool? remoteSyncEnabled,
  })  : _authService = authService,
        _fetchRemoteNicknameOverride = fetchRemoteNickname,
        _updateRemoteNicknameOverride = updateRemoteNickname,
        _remoteSyncEnabledOverride = remoteSyncEnabled;

  static const String _keyNickname = 'user_nickname';
  static const String _keyPromptedUsers = 'nickname_prompted_users';
  static const int maxNicknameLength = 30;

  final GoogleAuthService? _authService;
  final Future<({bool fetched, String? nickname})> Function()?
      _fetchRemoteNicknameOverride;
  final Future<bool> Function(String? nickname)? _updateRemoteNicknameOverride;
  final bool? _remoteSyncEnabledOverride;

  String? _nickname;
  Set<String> _promptedUserIds = <String>{};
  final Set<String> _remoteSyncedUserIds = <String>{};
  bool _remoteSyncInFlight = false;
  bool _loaded = false;

  String? get nickname => _nickname;
  bool get hasNickname => _nickname != null && _nickname!.isNotEmpty;
  bool get isLoaded => _loaded;
  bool get isSyncingRemote => _remoteSyncInFlight;

  bool get _canSyncRemote {
    if (_remoteSyncEnabledOverride != null) return _remoteSyncEnabledOverride;
    if (_fetchRemoteNicknameOverride != null ||
        _updateRemoteNicknameOverride != null) {
      return true;
    }
    return _authService?.isBackendEnabled ?? false;
  }

  /// Safely looks up [NicknameController] from the widget tree, returning
  /// `null` if not provided (e.g. in isolated widget tests).
  static NicknameController? maybeOf(
    BuildContext context, {
    bool listen = true,
  }) {
    try {
      return Provider.of<NicknameController>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Extracts a clean first-name suggestion from a Google display name.
  static String? suggestFromDisplayName(String? displayName) {
    final trimmed = displayName?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.toLowerCase() == 'local mode') return null;
    final firstWord = trimmed.split(RegExp(r'\s+')).first.trim();
    if (firstWord.isEmpty) return null;
    return firstWord.length > maxNicknameLength
        ? firstWord.substring(0, maxNicknameLength)
        : firstWord;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyNickname)?.trim();
    _nickname = (saved != null && saved.isNotEmpty) ? saved : null;
    _promptedUserIds =
        (prefs.getStringList(_keyPromptedUsers) ?? const <String>[]).toSet();
    _loaded = true;
    notifyListeners();
  }

  /// Returns `true` when we should fetch the account's saved online nickname
  /// before deciding whether to show the first-time nickname prompt.
  bool needsRemoteSync(String? userId, {required bool isLocalGuest}) {
    if (!_loaded || isLocalGuest || !_canSyncRemote) return false;
    if (userId == null || userId.isEmpty) return false;
    return !_remoteSyncedUserIds.contains(userId);
  }

  /// Fetches the user's nickname from the online backend (if signed in with
  /// Google) and reconciles it with local state.
  Future<void> syncFromRemote(
    String userId, {
    required bool isLocalGuest,
  }) async {
    if (_remoteSyncInFlight) return;
    if (!needsRemoteSync(userId, isLocalGuest: isLocalGuest)) return;

    _remoteSyncInFlight = true;
    try {
      final result = _fetchRemoteNicknameOverride != null
          ? await _fetchRemoteNicknameOverride()
          : await _authService!.fetchRemoteNickname();
      _remoteSyncedUserIds.add(userId);

      if (result.fetched) {
        final remote = result.nickname?.trim() ?? '';
        if (remote.isNotEmpty) {
          await setNickname(
            remote,
            markPromptedForUserId: userId,
            syncRemote: false,
            isLocalGuest: isLocalGuest,
          );
          return;
        }
        // If user already had a local nickname before online sync, push it up.
        if (hasNickname) {
          unawaited(_pushRemoteNickname(_nickname));
        }
      }
    } finally {
      _remoteSyncInFlight = false;
      notifyListeners();
    }
  }

  /// Returns `true` when the user has signed in (Google or local mode), has
  /// not set a nickname yet, remote sync has finished (for online accounts),
  /// and has not been prompted for [userId].
  bool shouldPromptFor(String? userId, {bool isLocalGuest = false}) {
    if (!_loaded) return false;
    if (userId == null || userId.isEmpty) return false;
    if (needsRemoteSync(userId, isLocalGuest: isLocalGuest)) return false;
    if (hasNickname) return false;
    return !_promptedUserIds.contains(userId);
  }

  Future<void> setNickname(
    String? raw, {
    String? markPromptedForUserId,
    bool syncRemote = true,
    bool isLocalGuest = false,
  }) async {
    var normalized = raw?.trim() ?? '';
    if (normalized.length > maxNicknameLength) {
      normalized = normalized.substring(0, maxNicknameLength).trim();
    }
    _nickname = normalized.isEmpty ? null : normalized;
    if (markPromptedForUserId != null && markPromptedForUserId.isNotEmpty) {
      _promptedUserIds.add(markPromptedForUserId);
    }
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    if (_nickname == null) {
      await prefs.remove(_keyNickname);
    } else {
      await prefs.setString(_keyNickname, _nickname!);
    }
    if (markPromptedForUserId != null && markPromptedForUserId.isNotEmpty) {
      await prefs.setStringList(
        _keyPromptedUsers,
        _promptedUserIds.toList(),
      );
    }

    if (syncRemote && !isLocalGuest && _canSyncRemote) {
      unawaited(_pushRemoteNickname(_nickname));
    }
  }

  Future<void> _pushRemoteNickname(String? value) async {
    if (_updateRemoteNicknameOverride != null) {
      await _updateRemoteNicknameOverride(value);
      return;
    }
    await _authService?.updateRemoteNickname(value);
  }

  Future<void> markPrompted(String userId) async {
    if (userId.isEmpty) return;
    if (!_promptedUserIds.add(userId)) return;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyPromptedUsers, _promptedUserIds.toList());
  }

  /// Resets nickname and prompt state when signing out so a subsequent login
  /// or local session fetches its own online nickname or prompts cleanly.
  Future<void> resetForSignOut() async {
    _nickname = null;
    _promptedUserIds = <String>{};
    _remoteSyncedUserIds.clear();
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyNickname);
    await prefs.remove(_keyPromptedUsers);
  }
}
