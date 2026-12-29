/// Generates a fresh, deterministic daily greeting that changes every calendar
/// day.
///
/// Provides 50 templates with a `{name}` placeholder (used when the user has
/// set a nickname) and 20 templates without a name (used when no nickname is
/// set), for both Indonesian (`id`) and English (`en`).
class DailyGreeting {
  DailyGreeting._();

  static final DateTime _epoch = DateTime.utc(2025, 1, 1);

  /// 50 unique Indonesian greeting templates containing `{name}`.
  static const List<String> namedTemplatesId = [
    'Halo {name}, siap mulai?',
    'Semangat hari ini, {name}!',
    'Hai {name}, pelan tapi pasti.',
    'Energi baru hari ini, {name}.',
    'Fokus satu langkah, {name}.',
    'Apa kabar, {name}?',
    'Semoga lancar hari ini, {name}.',
    'Satu dulu, {name}, lalu lanjut.',
    'Kamu pasti bisa, {name}!',
    'Ayo eksekusi rencana, {name}.',
    'Jangan lupa rehat, {name}.',
    'Hari ini milikmu, {name}!',
    'Tetap tenang dan fokus, {name}.',
    'Progres kecil dulu, {name}.',
    'Senang bertemu lagi, {name}!',
    'Utamakan yang penting, {name}.',
    'Semoga harimu seru, {name}.',
    'Mulai dari yang kecil, {name}.',
    'Siap produktif, {name}?',
    'Tarik napas, mulai, {name}.',
    'Teruskan langkahmu, {name}!',
    'Apa prioritasmu, {name}?',
    'Semoga harimu ringan, {name}.',
    'Selesaikan satu per satu, {name}.',
    'Waktunya beres-beres tugas, {name}.',
    'Tetap konsisten, {name}.',
    'Nikmati prosesnya, {name}.',
    'Mulai hal penting, {name}.',
    'Sedikit demi sedikit, {name}!',
    'Percaya prosesmu, {name}.',
    'Rapikan harimu, {name}.',
    'Semoga penuh ide, {name}.',
    'Kamu hebat, {name}!',
    'Tenang dan terarah, {name}.',
    'Satu selesai, satu menang, {name}.',
    'Siap cetak progres, {name}?',
    'Jaga energimu, {name}.',
    'Hari baru, peluang baru, {name}.',
    'Pelan saja, terus maju, {name}.',
    'Buat hari bermakna, {name}.',
    'Lanjutkan ritmemu, {name}!',
    'Siap tuntas hari ini, {name}?',
    'Bersinar hari ini, {name}.',
    'Fokus tanpa buru-buru, {name}.',
    'Dimudahkan ya, {name}.',
    'Ubah rencana jadi aksi, {name}!',
    'Jaga mood baikmu, {name}.',
    'Mulai yang ringan dulu, {name}.',
    'Lembaran baru, {name}.',
    'Tutup hari dengan bangga, {name}!',
  ];

  /// 20 unique Indonesian greeting templates without a name.
  static const List<String> unnamedTemplatesId = [
    'Halo, siap mulai?',
    'Semangat hari ini!',
    'Hari baru, energi baru.',
    'Satu langkah kecil dulu.',
    'Semoga harimu lancar.',
    'Satu tugas, awal hebat.',
    'Saatnya eksekusi rencana.',
    'Tenang dan nikmati prosesnya.',
    'Buat progres kecil hari ini.',
    'Fokus yang penting dulu.',
    'Langkah kecil, hasil besar.',
    'Tarik napas, lalu mulai.',
    'Apa prioritas hari ini?',
    'Selesaikan satu per satu.',
    'Konsisten selalu membuahkan hasil.',
    'Waktu tepat untuk mulai.',
    'Pelan tapi pasti beres.',
    'Semoga banyak hal baik.',
    'Jaga ritme dan istirahat.',
    'Setiap hari lembaran baru.',
  ];

  /// 50 unique English greeting templates containing `{name}`.
  static const List<String> namedTemplatesEn = [
    'Hey {name}, ready to start?',
    'You got this, {name}!',
    'Start small today, {name}.',
    'Fresh energy today, {name}.',
    'One step at a time, {name}.',
    'How is today, {name}?',
    'Have a smooth day, {name}.',
    'One task first, {name}.',
    'You are ready, {name}!',
    'Turn plans into action, {name}.',
    'Remember to rest, {name}.',
    'Today is yours, {name}!',
    'Stay calm and steady, {name}.',
    'Small wins today, {name}.',
    'Good to see you, {name}!',
    'Focus on what matters, {name}.',
    'Hope today shines, {name}.',
    'Small steps, big wins, {name}.',
    'Ready to focus, {name}?',
    'Breathe, then begin, {name}.',
    'Keep it going, {name}!',
    'What is top priority, {name}?',
    'Keep today light, {name}.',
    'One by one, {name}.',
    'Clear that list, {name}.',
    'Stay consistent, {name}.',
    'Enjoy the process, {name}.',
    'Start something great, {name}.',
    'Bit by bit, {name}!',
    'Trust your pace, {name}.',
    'Plan it cleanly, {name}.',
    'Sharp focus today, {name}.',
    'You are doing great, {name}!',
    'Calm and focused, {name}.',
    'One done is a win, {name}.',
    'Log a new win, {name}?',
    'Protect your energy, {name}.',
    'Fresh start today, {name}.',
    'No rush, keep moving, {name}.',
    'Make today count, {name}.',
    'Keep the momentum, {name}!',
    'Ready to wrap up, {name}?',
    'Shine your way, {name}.',
    'Calm beats rushing, {name}.',
    'Smooth day ahead, {name}.',
    'Ideas into action, {name}!',
    'Keep good energy, {name}.',
    'Easy win first, {name}.',
    'Clean slate today, {name}.',
    'End today proud, {name}!',
  ];

  /// 20 unique English greeting templates without a name.
  static const List<String> unnamedTemplatesEn = [
    'Hey, ready to start?',
    'Have a productive day!',
    'New day, fresh energy.',
    'One small step first.',
    'Smooth day ahead.',
    'One task is a win.',
    'Plans into action.',
    'Stay calm and steady.',
    'Make progress today.',
    'Focus on what matters.',
    'Small steps, big wins.',
    'Breathe, then begin.',
    'What is priority one?',
    'Check them off steadily.',
    'Consistency wins.',
    'Great day to start.',
    'Bit by bit, done.',
    'Good things ahead.',
    'Keep pace, rest well.',
    'Every day is fresh.',
  ];

  /// Returns the deterministic daily greeting for [date] (defaults to
  /// `DateTime.now()`), using [nickname] when non-empty.
  static String forDate({
    required String localeCode,
    String? nickname,
    DateTime? date,
  }) {
    final now = date ?? DateTime.now();
    final dayNumber =
        DateTime.utc(now.year, now.month, now.day).difference(_epoch).inDays;
    final trimmedName = nickname?.trim() ?? '';
    final isIndonesian = localeCode.toLowerCase().startsWith('id');

    if (trimmedName.isNotEmpty) {
      final templates = isIndonesian ? namedTemplatesId : namedTemplatesEn;
      final index =
          ((dayNumber % templates.length) + templates.length) % templates.length;
      return templates[index].replaceAll('{name}', trimmedName);
    }

    final templates = isIndonesian ? unnamedTemplatesId : unnamedTemplatesEn;
    final index =
        ((dayNumber % templates.length) + templates.length) % templates.length;
    return templates[index];
  }

  /// Varied, short time-of-day greetings (Indonesian).
  static const Map<String, List<String>> _timeGreetingsId = {
    'morning': [
      'Selamat pagi',
      'Pagi yang cerah',
      'Halo pagi',
      'Pagi, semangat',
      'Hai, pagi',
      'Bangun bersinar',
      'Pagi baru',
      'Selamat berpagi',
      'Pagi ceria',
      'Mulai pagimu',
      'Pagi produktif',
      'Pagi tenang',
    ],
    'afternoon': [
      'Selamat siang',
      'Siang produktif',
      'Halo siang',
      'Semangat siang',
      'Hai, siang',
      'Tetap fokus',
      'Siang ceria',
      'Lanjut ritmemu',
      'Siang tenang',
      'Jaga energimu',
      'Siang mantap',
      'Rehat sejenak',
    ],
    'evening': [
      'Selamat sore',
      'Sore tenang',
      'Halo sore',
      'Hai, sore',
      'Sore santai',
      'Semangat sore',
      'Sore hangat',
      'Sore nyaman',
      'Pelankan ritme',
      'Sore damai',
      'Sore cerah',
      'Menjelang malam',
    ],
    'night': [
      'Selamat malam',
      'Malam tenang',
      'Halo malam',
      'Hai, malam',
      'Waktunya rehat',
      'Malam damai',
      'Malam santai',
      'Istirahat cukup',
      'Malam hangat',
      'Tutup hari',
      'Malam nyaman',
      'Tidur nyenyak',
    ],
  };

  /// Varied, short time-of-day greetings (English).
  static const Map<String, List<String>> _timeGreetingsEn = {
    'morning': [
      'Good morning',
      'Rise and shine',
      'Fresh morning',
      'Bright morning',
      'Hello morning',
      'Hey morning',
      'Calm morning',
      'New morning',
      'Sunny morning',
      'Happy morning',
      'Start fresh',
      'Morning vibes',
    ],
    'afternoon': [
      'Good afternoon',
      'Steady noon',
      'Hello afternoon',
      'Hey afternoon',
      'Stay focused',
      'Bright noon',
      'Keep going',
      'Calm afternoon',
      'Productive noon',
      'Smooth noon',
      'Midday check',
      'Take a breath',
    ],
    'evening': [
      'Good evening',
      'Calm evening',
      'Hello evening',
      'Hey evening',
      'Easy evening',
      'Warm evening',
      'Soft evening',
      'Wind down',
      'Evening peace',
      'Nice evening',
      'Chill evening',
      'Cozy evening',
    ],
    'night': [
      'Good night',
      'Quiet night',
      'Slow down',
      'Restful night',
      'Hello night',
      'Hey night',
      'Calm night',
      'Cozy night',
      'Warm night',
      'Wrap up well',
      'Sleep well',
      'Peaceful night',
    ],
  };

  /// Returns a varied time-based greeting for [date] (defaults to
  /// `DateTime.now()`), appending [nickname] when non-empty.
  static String forTimeOfDay({
    required String localeCode,
    String? nickname,
    DateTime? date,
  }) {
    final now = date ?? DateTime.now();
    final hour = now.hour;
    final bucket = hour >= 5 && hour < 11
        ? 'morning'
        : hour >= 11 && hour < 15
            ? 'afternoon'
            : hour >= 15 && hour < 18
                ? 'evening'
                : 'night';

    final isIndonesian = localeCode.toLowerCase().startsWith('id');
    final bank = isIndonesian ? _timeGreetingsId : _timeGreetingsEn;
    final options = bank[bucket]!;
    final dayNumber =
        DateTime.utc(now.year, now.month, now.day).difference(_epoch).inDays;
    final index =
        ((dayNumber % options.length) + options.length) % options.length;
    final base = options[index];

    final trimmedName = nickname?.trim() ?? '';
    if (trimmedName.isNotEmpty) {
      return '$base, $trimmedName';
    }
    return base;
  }
}
