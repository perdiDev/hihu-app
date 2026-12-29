import 'habit_model.dart';

/// Curated one-tap habit template for quick onboarding and creation.
class HabitTemplate {
  const HabitTemplate({
    required this.id,
    required this.titleEn,
    required this.titleId,
    required this.descriptionEn,
    required this.descriptionId,
    required this.iconKey,
    required this.colorHex,
    required this.categoryEn,
    required this.categoryId,
    this.habitType = HabitType.build,
    this.frequency = HabitFrequency.daily,
    this.targetCount = 1,
    this.unit = '',
    this.stepSize = 1,
    this.weeklyTarget = 0,
    this.timeOfDay = HabitTimeOfDay.anytime,
    this.focusDurationMinutes = 0,
    this.reminderTime,
  });

  final String id;
  final String titleEn;
  final String titleId;
  final String descriptionEn;
  final String descriptionId;
  final String iconKey;
  final String colorHex;
  final String categoryEn;
  final String categoryId;
  final HabitType habitType;
  final HabitFrequency frequency;
  final int targetCount;
  final String unit;
  final int stepSize;
  final int weeklyTarget;
  final HabitTimeOfDay timeOfDay;
  final int focusDurationMinutes;
  final String? reminderTime;

  String title(bool isId) => isId ? titleId : titleEn;
  String description(bool isId) => isId ? descriptionId : descriptionEn;
  String category(bool isId) => isId ? categoryId : categoryEn;
}

class HabitTemplates {
  HabitTemplates._();

  static const List<HabitTemplate> all = [
    HabitTemplate(
      id: 'drink_water',
      titleEn: 'Drink Water',
      titleId: 'Minum Air',
      descriptionEn: 'Stay hydrated throughout the day',
      descriptionId: 'Jaga hidrasi sepanjang hari',
      iconKey: 'water',
      colorHex: '#4F7CAC',
      categoryEn: 'Health',
      categoryId: 'Kesehatan',
      targetCount: 2000,
      unit: 'ml',
      stepSize: 250,
      timeOfDay: HabitTimeOfDay.anytime,
    ),
    HabitTemplate(
      id: 'read_book',
      titleEn: 'Read a Book',
      titleId: 'Membaca Buku',
      descriptionEn: 'Read daily to sharpen focus and knowledge',
      descriptionId: 'Baca setiap hari untuk menambah wawasan',
      iconKey: 'book',
      colorHex: '#8B6BB7',
      categoryEn: 'Study',
      categoryId: 'Belajar',
      targetCount: 20,
      unit: 'hal',
      stepSize: 5,
      timeOfDay: HabitTimeOfDay.night,
      focusDurationMinutes: 20,
    ),
    HabitTemplate(
      id: 'morning_walk',
      titleEn: 'Morning Walk',
      titleId: 'Jalan Pagi',
      descriptionEn: 'Light outdoor cardio to start the morning',
      descriptionId: 'Kardio ringan di pagi hari',
      iconKey: 'run',
      colorHex: '#4C956C',
      categoryEn: 'Health',
      categoryId: 'Kesehatan',
      targetCount: 30,
      unit: 'min',
      stepSize: 10,
      timeOfDay: HabitTimeOfDay.morning,
      reminderTime: '07:00',
    ),
    HabitTemplate(
      id: 'deep_work',
      titleEn: 'Deep Work',
      titleId: 'Fokus Mendalam',
      descriptionEn: 'Distraction-free focus session',
      descriptionId: 'Sesi kerja fokus tanpa distraksi',
      iconKey: 'code',
      colorHex: '#5C6BC0',
      categoryEn: 'Work',
      categoryId: 'Kerja',
      targetCount: 2,
      unit: 'sesi',
      stepSize: 1,
      timeOfDay: HabitTimeOfDay.morning,
      focusDurationMinutes: 25,
    ),
    HabitTemplate(
      id: 'meditate',
      titleEn: 'Meditate',
      titleId: 'Meditasi',
      descriptionEn: 'Calm breathing and mindfulness check-in',
      descriptionId: 'Latihan napas tenang dan mindfulness',
      iconKey: 'meditate',
      colorHex: '#2A9D8F',
      categoryEn: 'Mindfulness',
      categoryId: 'Mindfulness',
      targetCount: 10,
      unit: 'min',
      stepSize: 5,
      timeOfDay: HabitTimeOfDay.morning,
      focusDurationMinutes: 10,
    ),
    HabitTemplate(
      id: 'workout',
      titleEn: 'Workout',
      titleId: 'Olahraga',
      descriptionEn: 'Strength or cardio session 4x a week',
      descriptionId: 'Latihan kekuatan atau kardio 4x seminggu',
      iconKey: 'fitness',
      colorHex: '#D97757',
      categoryEn: 'Health',
      categoryId: 'Kesehatan',
      frequency: HabitFrequency.weeklyTarget,
      weeklyTarget: 4,
      targetCount: 1,
      timeOfDay: HabitTimeOfDay.evening,
    ),
    HabitTemplate(
      id: 'no_social_media',
      titleEn: 'No Doomscrolling',
      titleId: 'Tanpa Scroll Medsos',
      descriptionEn: 'Avoid mindless scrolling today',
      descriptionId: 'Hindari scrolling media sosial berlebihan',
      iconKey: 'sun',
      colorHex: '#D4A33A',
      categoryEn: 'Mindfulness',
      categoryId: 'Mindfulness',
      habitType: HabitType.quit,
      timeOfDay: HabitTimeOfDay.anytime,
    ),
    HabitTemplate(
      id: 'no_sugar',
      titleEn: 'No Added Sugar',
      titleId: 'Tanpa Gula Berlebih',
      descriptionEn: 'Skip sugary drinks and snacks',
      descriptionId: 'Hindari minuman dan camilan manis',
      iconKey: 'leaf',
      colorHex: '#C95D78',
      categoryEn: 'Health',
      categoryId: 'Kesehatan',
      habitType: HabitType.quit,
      timeOfDay: HabitTimeOfDay.anytime,
    ),
  ];

  static const List<String> suggestedCategoriesEn = [
    'Health',
    'Study',
    'Work',
    'Mindfulness',
    'Finance',
  ];

  static const List<String> suggestedCategoriesId = [
    'Kesehatan',
    'Belajar',
    'Kerja',
    'Mindfulness',
    'Keuangan',
  ];
}
