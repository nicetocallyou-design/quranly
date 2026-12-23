/// Supplications taken verbatim from the Quran: text, translations and audio come from the verified dataset.
const quranDuas = <({String id, String en, int surah, int from, int to})>[
  (id: 'Kebaikan dunia dan akhirat', en: 'Good in this world and the next', surah: 2, from: 201, to: 201),
  (id: 'Ampunan dan pertolongan', en: 'Forgiveness and help', surah: 2, from: 286, to: 286),
  (id: 'Keteguhan hati', en: 'A steadfast heart', surah: 3, from: 8, to: 8),
  (id: 'Kelapangan dada dan kemudahan', en: 'Ease and clear speech', surah: 20, from: 25, to: 28),
  (id: 'Tambahan ilmu', en: 'Increase in knowledge', surah: 20, from: 114, to: 114),
  (id: 'Untuk kedua orang tua', en: 'For parents', surah: 17, from: 24, to: 24),
  (id: 'Keluarga yang menyejukkan hati', en: 'A family that brings joy', surah: 25, from: 74, to: 74),
  (id: 'Menegakkan shalat', en: 'Establishing prayer', surah: 14, from: 40, to: 41),
  (id: 'Saat kesulitan', en: 'In distress', surah: 21, from: 87, to: 87),
  (id: 'Memohon rahmat', en: 'Asking for mercy', surah: 23, from: 118, to: 118),
];

/// Recited morning and evening: Ayat al-Kursi, then Al-Ikhlas, Al-Falaq and An-Nas three times each.
const dhikrPassages = <({int surah, int from, int to, int times})>[
  (surah: 2, from: 255, to: 255, times: 1),
  (surah: 112, from: 1, to: 4, times: 3),
  (surah: 113, from: 1, to: 5, times: 3),
  (surah: 114, from: 1, to: 6, times: 3),
];

const tasbihPhrases = <({String arabic, String latin})>[
  (arabic: 'سُبْحَانَ اللهِ', latin: 'Subhanallah'),
  (arabic: 'الْحَمْدُ لِلَّهِ', latin: 'Alhamdulillah'),
  (arabic: 'اللهُ أَكْبَرُ', latin: 'Allahu Akbar'),
  (arabic: 'لَا إِلَٰهَ إِلَّا اللهُ', latin: 'La ilaha illallah'),
  (arabic: 'أَسْتَغْفِرُ اللهَ', latin: 'Astaghfirullah'),
];
