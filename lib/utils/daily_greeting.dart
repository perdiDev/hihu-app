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
    'Halo {name}, siap taklukkan hari ini?',
    'Semangat hari ini, {name}!',
    'Hai {name}, mulai pelan-pelan tapi pasti ya.',
    'Hari baru, energi baru buat kamu, {name}.',
    'Yuk fokus satu langkah dulu, {name}.',
    'Apa kabar hari ini, {name}?',
    'Semoga harimu berjalan lancar, {name}.',
    'Satu tugas kecil dulu, {name}, sisanya mengalir.',
    'Halo {name}, kamu pasti bisa lewati hari ini!',
    'Waktunya wujudkan rencana hari ini, {name}.',
    'Hai {name}, jangan lupa istirahat di sela fokus ya.',
    'Hari ini milikmu, {name}. Ayo mulai!',
    'Tetap tenang dan teratur hari ini, {name}.',
    'Halo {name}, mari buat progres kecil yang berarti.',
    'Senang melihatmu kembali, {name}!',
    'Fokus pada yang paling penting dulu, {name}.',
    'Hai {name}, semoga banyak hal baik datang hari ini.',
    'Langkah kecil hari ini, hasil besar nanti, {name}.',
    'Siap bikin hari ini produktif, {name}?',
    'Halo {name}, tarik napas dan mulai dengan tenang.',
    'Kamu sudah sejauh ini, lanjutkan terus, {name}!',
    'Hai {name}, apa prioritas utamamu hari ini?',
    'Semoga harimu ringan dan menyenangkan, {name}.',
    'Ayo selesaikan satu per satu, {name}.',
    'Halo {name}, waktunya bikin daftar tugas makin pendek.',
    'Tetap konsisten, {name}, hasil baik sedang menunggu.',
    'Hai {name}, jaga ritme dan nikmati prosesnya ya.',
    'Hari yang tepat untuk mulai hal penting, {name}.',
    'Halo {name}, sedikit demi sedikit pasti beres!',
    'Percaya pada prosesmu hari ini, {name}.',
    'Hai {name}, mari rapikan rencana hari ini.',
    'Semoga ide-ide brilian mengalir hari ini, {name}.',
    'Kamu hebat, {name}. Jangan ragu melangkah!',
    'Halo {name}, yuk buat hari ini lebih tenang dan fokus.',
    'Satu hal selesai sudah termasuk kemenangan, {name}.',
    'Hai {name}, siap catat pencapaian baru hari ini?',
    'Jaga energi dan fokusmu hari ini, {name}.',
    'Halo {name}, hari ini kesempatan baru untuk berkembang.',
    'Pelan-pelan saja, {name}, yang penting terus maju.',
    'Hai {name}, mari buat hari ini terasa bermakna.',
    'Tetap semangat menuntaskan targetmu, {name}!',
    'Halo {name}, apa hal seru yang ingin kamu capai hari ini?',
    'Waktunya bersinar dengan caramu sendiri, {name}.',
    'Hai {name}, satu fokus penuh lebih baik dari terburu-buru.',
    'Semoga segala urusanmu dimudahkan hari ini, {name}.',
    'Halo {name}, yuk ubah rencana jadi aksi nyata!',
    'Tetap jaga mood baikmu hari ini, {name}.',
    'Hai {name}, mari mulai dengan tugas yang paling ringan dulu.',
    'Setiap hari adalah lembaran baru, {name}.',
    'Halo {name}, siap menutup hari ini dengan rasa bangga?',
  ];

  /// 20 unique Indonesian greeting templates without a name.
  static const List<String> unnamedTemplatesId = [
    'Halo, siap taklukkan hari ini?',
    'Semangat menjalani hari ini!',
    'Hari baru, energi baru untuk mulai melangkah.',
    'Yuk fokus satu langkah kecil dulu.',
    'Semoga harimu berjalan lancar dan tenang.',
    'Satu tugas selesai sudah jadi awal yang hebat.',
    'Waktunya wujudkan rencana hari ini.',
    'Tetap tenang, teratur, dan nikmati prosesnya.',
    'Mari buat progres kecil yang berarti hari ini.',
    'Fokus pada hal yang paling penting dulu ya.',
    'Langkah kecil hari ini membawa hasil besar nanti.',
    'Tarik napas sejenak, lalu mulai dengan santai.',
    'Apa prioritas utamamu hari ini?',
    'Ayo selesaikan tugas satu per satu.',
    'Tetap konsisten, hasil baik selalu mengikuti.',
    'Hari yang tepat untuk mulai hal yang sempat tertunda.',
    'Sedikit demi sedikit, semua pasti beres.',
    'Semoga banyak hal baik menghampirimu hari ini.',
    'Jaga ritme, tetap fokus, dan jangan lupa istirahat.',
    'Setiap hari adalah lembaran baru untuk berkembang.',
  ];

  /// 50 unique English greeting templates containing `{name}`.
  static const List<String> namedTemplatesEn = [
    'Hey {name}, ready to take on today?',
    'You have got this today, {name}!',
    'Hi {name}, start small and build momentum.',
    'New day, fresh energy for you, {name}.',
    'Let us focus on one step at a time, {name}.',
    'How is your day shaping up, {name}?',
    'Wishing you a smooth, calm day, {name}.',
    'One small task first, {name} — the rest will flow.',
    'Hello {name}, you are ready for whatever today brings!',
    'Time to turn today’s plans into action, {name}.',
    'Hi {name}, remember to breathe between deep focus blocks.',
    'Today is yours, {name}. Let us begin!',
    'Stay calm, clear, and steady today, {name}.',
    'Hello {name}, let us make meaningful progress today.',
    'Great to see you back, {name}!',
    'Focus on what matters most first, {name}.',
    'Hi {name}, hoping good things find you today.',
    'Small steps today lead to big wins, {name}.',
    'Ready to make today count, {name}?',
    'Hello {name}, take a breath and ease into your day.',
    'Look how far you have come — keep going, {name}!',
    'Hi {name}, what is your top priority today?',
    'May your day feel light and productive, {name}.',
    'Let us check things off one by one, {name}.',
    'Hello {name}, time to shrink that task list.',
    'Stay consistent, {name} — great results follow.',
    'Hi {name}, keep your pace and enjoy the process.',
    'A great day to start something important, {name}.',
    'Hello {name}, bit by bit everything gets done!',
    'Trust your pace and process today, {name}.',
    'Hi {name}, let us organize today’s plan cleanly.',
    'Wishing you sharp ideas and clear focus, {name}.',
    'You are doing great, {name}. Keep moving forward!',
    'Hello {name}, let us make today calm and focused.',
    'Finishing even one thing is a real win, {name}.',
    'Hi {name}, ready to log a new win today?',
    'Protect your energy and focus today, {name}.',
    'Hello {name}, today is a fresh chance to grow.',
    'No rush, {name} — steady progress wins.',
    'Hi {name}, let us make today feel meaningful.',
    'Keep up the great momentum, {name}!',
    'Hello {name}, what are you excited to finish today?',
    'Time to shine in your own way, {name}.',
    'Hi {name}, calm focus beats rushing every time.',
    'Hoping everything flows smoothly for you, {name}.',
    'Hello {name}, let us turn ideas into done tasks!',
    'Keep your good energy going today, {name}.',
    'Hi {name}, start with the easiest win to warm up.',
    'Every day is a clean slate, {name}.',
    'Hello {name}, ready to end today feeling proud?',
  ];

  /// 20 unique English greeting templates without a name.
  static const List<String> unnamedTemplatesEn = [
    'Hello, ready to take on today?',
    'Wishing you a calm, productive day!',
    'New day, fresh energy to get started.',
    'Let us focus on one small step first.',
    'May your day run smoothly from start to finish.',
    'Finishing one task is already a great start.',
    'Time to turn today’s plans into action.',
    'Stay calm, organized, and enjoy the process.',
    'Let us make meaningful progress today.',
    'Focus on what matters most first.',
    'Small steps today lead to big wins tomorrow.',
    'Take a breath and ease into your tasks.',
    'What is your top priority today?',
    'Let us check things off one by one.',
    'Stay consistent — steady progress always adds up.',
    'A great day to tackle something meaningful.',
    'Bit by bit, everything gets done.',
    'Hoping good things come your way today.',
    'Keep a steady pace and remember to rest.',
    'Every day is a fresh page to grow.',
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
}
