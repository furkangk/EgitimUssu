/// Genel deneme için sabit sınav kataloğu (spec §4). Saf Dart.
class ExamSection {
  const ExamSection(this.name, this.questions);
  final String name;
  final int questions;
}

class ExamDef {
  const ExamDef({
    required this.code,
    required this.group,
    required this.label,
    required this.short,
    required this.keywords,
    required this.divisor,
    required this.sections,
  });

  final String code, group, label, short, keywords;

  /// null = yanlış neti düşürmez.
  final int? divisor;
  final List<ExamSection> sections;

  int get totalQuestions => sections.fold(0, (s, e) => s + e.questions);
}

class ExamGroup {
  const ExamGroup(this.name, this.exams);
  final String name;
  final List<ExamDef> exams;
}

const String kOtherExamCode = 'OTHER';

const _gOrta = 'Ortaokul';
const _gUni = 'Üniversiteye giriş';
const _gLisansustu = 'Lisansüstü ve geçiş';
const _gDil = 'Yabancı dil';
const _gKpss = 'Kamu personeli (KPSS)';
const _gTus = 'Tıpta uzmanlık';

const List<ExamSection> _tytSections = [
  ExamSection('Türkçe', 40),
  ExamSection('Sosyal Bilimler', 20),
  ExamSection('Temel Matematik', 40),
  ExamSection('Fen Bilimleri', 20),
];

const List<ExamSection> _kpssSections = [
  ExamSection('Türkçe', 30),
  ExamSection('Matematik', 30),
  ExamSection('Tarih', 27),
  ExamSection('Coğrafya', 18),
  ExamSection('Vatandaşlık', 9),
  ExamSection('Güncel Bilgiler', 6),
];

const List<ExamSection> _ydSections = [ExamSection('Yabancı Dil', 80)];

const List<ExamSection> _sayisalSozel = [
  ExamSection('Sayısal', 50),
  ExamSection('Sözel', 50),
];

const List<ExamDef> kExamCatalog = [
  ExamDef(
    code: 'LGS', group: _gOrta, label: 'LGS', short: 'LGS',
    keywords: 'liseye gecis', divisor: 3,
    sections: [
      ExamSection('Türkçe', 20),
      ExamSection('Matematik', 20),
      ExamSection('Fen Bilimleri', 20),
      ExamSection('İnkılap Tarihi', 10),
      ExamSection('Din Kültürü', 10),
      ExamSection('Yabancı Dil', 10),
    ],
  ),
  ExamDef(
    code: 'IOKBS', group: _gOrta, label: 'Bursluluk (İOKBS)', short: 'Bursluluk',
    keywords: 'iokbs burs', divisor: 3,
    sections: [
      ExamSection('Türkçe', 20),
      ExamSection('Matematik', 20),
      ExamSection('Fen Bilimleri', 20),
      ExamSection('Sosyal Bilgiler', 20),
    ],
  ),
  ExamDef(
    code: 'TYT', group: _gUni, label: 'TYT', short: 'TYT',
    keywords: 'yks', divisor: 4, sections: _tytSections,
  ),
  ExamDef(
    code: 'AYT-SAY', group: _gUni, label: 'AYT · Sayısal', short: 'AYT',
    keywords: 'yks', divisor: 4,
    sections: [
      ExamSection('Matematik', 40),
      ExamSection('Fizik', 14),
      ExamSection('Kimya', 13),
      ExamSection('Biyoloji', 13),
    ],
  ),
  ExamDef(
    code: 'AYT-EA', group: _gUni, label: 'AYT · Eşit ağırlık', short: 'AYT',
    keywords: 'yks ea', divisor: 4,
    sections: [
      ExamSection('Matematik', 40),
      ExamSection('Edebiyat', 24),
      ExamSection('Tarih-1', 10),
      ExamSection('Coğrafya-1', 6),
    ],
  ),
  ExamDef(
    code: 'AYT-SOZ', group: _gUni, label: 'AYT · Sözel', short: 'AYT',
    keywords: 'yks', divisor: 4,
    sections: [
      ExamSection('Edebiyat', 24),
      ExamSection('Tarih-1', 10),
      ExamSection('Coğrafya-1', 6),
      ExamSection('Tarih-2', 11),
      ExamSection('Coğrafya-2', 11),
      ExamSection('Felsefe grubu', 12),
      ExamSection('Din Kültürü', 6),
    ],
  ),
  ExamDef(
    code: 'YDT', group: _gUni, label: 'YDT · Yabancı dil', short: 'YDT',
    keywords: 'yks ayt dil', divisor: 4, sections: _ydSections,
  ),
  ExamDef(
    code: 'MSU', group: _gUni, label: 'MSÜ', short: 'MSÜ',
    keywords: 'askeri harp', divisor: 4, sections: _tytSections,
  ),
  ExamDef(
    code: 'ALES', group: _gLisansustu, label: 'ALES', short: 'ALES',
    keywords: 'yuksek lisans', divisor: 4, sections: _sayisalSozel,
  ),
  ExamDef(
    code: 'DGS', group: _gLisansustu, label: 'DGS', short: 'DGS',
    keywords: 'dikey gecis', divisor: 4, sections: _sayisalSozel,
  ),
  ExamDef(
    code: 'YDS', group: _gDil, label: 'YDS', short: 'YDS',
    keywords: 'yabanci dil ingilizce', divisor: null, sections: _ydSections,
  ),
  ExamDef(
    code: 'EYDS', group: _gDil, label: 'e-YDS', short: 'e-YDS',
    keywords: 'eyds yabanci dil ingilizce', divisor: null, sections: _ydSections,
  ),
  ExamDef(
    code: 'YOKDIL', group: _gDil, label: 'YÖKDİL', short: 'YÖKDİL',
    keywords: 'yabanci dil ingilizce', divisor: null, sections: _ydSections,
  ),
  ExamDef(
    code: 'KPSS-L', group: _gKpss, label: 'KPSS Lisans · GY-GK', short: 'KPSS',
    keywords: 'genel yetenek genel kultur', divisor: 4, sections: _kpssSections,
  ),
  ExamDef(
    code: 'KPSS-O', group: _gKpss, label: 'KPSS Önlisans', short: 'KPSS',
    keywords: 'on lisans', divisor: 4, sections: _kpssSections,
  ),
  ExamDef(
    code: 'KPSS-M', group: _gKpss, label: 'KPSS Ortaöğretim', short: 'KPSS',
    keywords: 'lise', divisor: 4, sections: _kpssSections,
  ),
  ExamDef(
    code: 'TUS', group: _gTus, label: 'TUS', short: 'TUS',
    keywords: 'tip', divisor: 4,
    sections: [
      ExamSection('Temel Tıp Bilimleri', 100),
      ExamSection('Klinik Tıp Bilimleri', 100),
    ],
  ),
];

ExamDef? examByCode(String code) {
  for (final e in kExamCatalog) {
    if (e.code == code) return e;
  }
  return null;
}

/// Küçük harf + Türkçe harfleri ASCII'ye katlar.
String foldTr(String text) {
  const map = {
    'ı': 'i', 'İ': 'i', 'ş': 's', 'Ş': 's', 'ğ': 'g', 'Ğ': 'g',
    'ü': 'u', 'Ü': 'u', 'ö': 'o', 'Ö': 'o', 'ç': 'c', 'Ç': 'c',
    'â': 'a', 'Â': 'a', 'î': 'i', 'Î': 'i',
  };
  final b = StringBuffer();
  for (final r in text.runes) {
    final ch = String.fromCharCode(r);
    b.write(map[ch] ?? ch.toLowerCase());
  }
  return b.toString();
}

/// Katalog sırasında gruplar; eşleşmeyen sınavlar ve boş gruplar düşer.
List<ExamGroup> searchExamGroups(String query) {
  final q = foldTr(query.trim());
  final groups = <String, List<ExamDef>>{};
  for (final e in kExamCatalog) {
    final hay = foldTr('${e.label} ${e.short} ${e.keywords} ${e.group}');
    if (q.isEmpty || hay.contains(q)) {
      groups.putIfAbsent(e.group, () => []).add(e);
    }
  }
  return [for (final g in groups.entries) ExamGroup(g.key, g.value)];
}
