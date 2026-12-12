/// A Quran reciter available for verse-by-verse audio playback.
///
/// Audio files are served from the public EveryAyah CDN using the
/// `{folder}/{surah:3}{ayah:3}.mp3` convention, which allows per-verse
/// playback (and therefore verse highlighting) without any server logic.
class Reciter {
  const Reciter({
    required this.id,
    required this.arabicName,
    required this.englishName,
    this.style,
  });

  /// EveryAyah folder name, e.g. `Alafasy_128kbps`.
  final String id;

  /// Display name in Arabic.
  final String arabicName;

  /// Display name in Latin script.
  final String englishName;

  /// Optional style label (مرتل / مجود).
  final String? style;

  String get displayName =>
      style == null ? arabicName : '$arabicName (${style!})';

  /// The full list of curated reciters known to exist on the CDN.
  static const List<Reciter> all = [
    Reciter(
      id: 'Abdul_Basit_Murattal_192kbps',
      arabicName: 'عبد الباسط عبد الصمد',
      englishName: 'Abdul Basit',
      style: 'مرتل',
    ),
    Reciter(
      id: 'Abdul_Basit_Mujawwad_128kbps',
      arabicName: 'عبد الباسط عبد الصمد',
      englishName: 'Abdul Basit',
      style: 'مجود',
    ),
    Reciter(
      id: 'Abdurrahmaan_As-Sudais_192kbps',
      arabicName: 'عبد الرحمن السديس',
      englishName: 'Abdurrahman As-Sudais',
    ),
    Reciter(
      id: 'Alafasy_128kbps',
      arabicName: 'مشاري العفاسي',
      englishName: 'Mishary Alafasy',
    ),
    Reciter(
      id: 'Husary_128kbps',
      arabicName: 'محمود خليل الحصري',
      englishName: 'Mahmoud Al-Husary',
      style: 'مرتل',
    ),
    Reciter(
      id: 'Husary_Mujawwad_64kbps',
      arabicName: 'محمود خليل الحصري',
      englishName: 'Mahmoud Al-Husary',
      style: 'مجود',
    ),
    Reciter(
      id: 'Minshawy_Murattal_128kbps',
      arabicName: 'محمد صديق المنشاوي',
      englishName: 'Mohamed Al-Minshawy',
      style: 'مرتل',
    ),
    Reciter(
      id: 'Minshawy_Teacher_128kbps',
      arabicName: 'محمد صديق المنشاوي',
      englishName: 'Mohamed Al-Minshawy',
      style: 'تعليمي',
    ),
    Reciter(
      id: 'Ghamadi_40kbps',
      arabicName: 'سعد الغامدي',
      englishName: 'Saad Al-Ghamadi',
    ),
    Reciter(
      id: 'Maher_AlMuaiqly_64kbps',
      arabicName: 'ماهر المعيقلي',
      englishName: 'Maher Al-Muaiqly',
    ),
    Reciter(
      id: 'Yasser_Ad-Dussary_128kbps',
      arabicName: 'ياسر الدوسري',
      englishName: 'Yasser Ad-Dussary',
    ),
    Reciter(
      id: 'Muhammad_Ayyoub_128kbps',
      arabicName: 'محمد أيوب',
      englishName: 'Muhammad Ayyoub',
    ),
    Reciter(
      id: 'Ayman_Sowaid_64kbps',
      arabicName: 'أيمن سويد',
      englishName: 'Ayman Sowaid',
    ),
    Reciter(
      id: 'Nasser_Alqatami_128kbps',
      arabicName: 'ناصر القطامي',
      englishName: 'Nasser Alqatami',
    ),
    Reciter(
      id: 'Mohammad_al_Tablaway_128kbps',
      arabicName: 'محمد الطبلاوي',
      englishName: 'Mohammad Al-Tablaway',
    ),
    Reciter(
      id: 'Muhammad_AbdulKareem_128kbps',
      arabicName: 'محمد عبد الكريم',
      englishName: 'Muhammad AbdulKareem',
    ),
    Reciter(
      id: 'ahmed_ibn_ali_al_ajamy_128kbps',
      arabicName: 'أحمد بن علي العجمي',
      englishName: 'Ahmed ibn Ali Al-Ajamy',
    ),
    Reciter(
      id: 'Salaah_AbdulRahman_Bukhatir_128kbps',
      arabicName: 'صلاح بو خاطر',
      englishName: 'Salaah Bukhatir',
    ),
    Reciter(
      id: 'Ali_Hajjaj_AlSuesy_128kbps',
      arabicName: 'علي حجاج السويسي',
      englishName: 'Ali Hajjaj Al-Suesy',
    ),
    Reciter(
      id: 'Ibrahim_Akhdar_32kbps',
      arabicName: 'إبراهيم الأخضر',
      englishName: 'Ibrahim Akhdar',
    ),
    Reciter(
      id: 'Karim_Mansoori_40kbps',
      arabicName: 'كريم منصوري',
      englishName: 'Karim Mansoori',
    ),
    Reciter(
      id: 'khalefa_al_tunaiji_64kbps',
      arabicName: 'خليفة الطنيجي',
      englishName: 'Khalefa Al-Tunaiji',
    ),
    Reciter(
      id: 'Mustafa_Ismail_48kbps',
      arabicName: 'مصطفى إسماعيل',
      englishName: 'Mustafa Ismail',
    ),
    Reciter(
      id: 'Ahmed_Neana_128kbps',
      arabicName: 'أحمد نعينع',
      englishName: 'Ahmed Neana',
    ),
    Reciter(
      id: 'Muhammad_Jibreel_128kbps',
      arabicName: 'محمد جبريل',
      englishName: 'Muhammad Jibreel',
    ),
    Reciter(
      id: 'Abdul_Basit_Murattal_64kbps',
      arabicName: 'عبد الباسط عبد الصمد',
      englishName: 'Abdul Basit',
      style: 'مرتل',
    ),
    Reciter(
      id: 'Abdullaah_3awwaad_Al-Juhaynee_128kbps',
      arabicName: 'عبد الله عواد الجهني',
      englishName: 'Abdullah Al-Juhany',
    ),
    Reciter(
      id: 'Abdullah_Basfar_192kbps',
      arabicName: 'عبد الله بصفر',
      englishName: 'Abdullah Basfar',
    ),
    Reciter(
      id: 'Abdullah_Matroud_128kbps',
      arabicName: 'عبد الله مطرود',
      englishName: 'Abdullah Matroud',
    ),
    Reciter(
      id: 'Abu_Bakr_Ash-Shaatree_128kbps',
      arabicName: 'أبو بكر الشاطري',
      englishName: 'Abu Bakr Ash-Shaatree',
    ),
    Reciter(
      id: 'Akram_AlAlaqimy_128kbps',
      arabicName: 'أكرم العلاقمي',
      englishName: 'Akram Al-Alaqimy',
    ),
    Reciter(
      id: 'Ali_Jaber_64kbps',
      arabicName: 'علي جابر',
      englishName: 'Ali Jaber',
    ),
    Reciter(
      id: 'Fares_Abbad_64kbps',
      arabicName: 'فارس عباد',
      englishName: 'Fares Abbad',
    ),
    Reciter(
      id: 'Hani_Rifai_192kbps',
      arabicName: 'هاني الرفاعي',
      englishName: 'Hani Ar-Rifai',
    ),
    Reciter(
      id: 'Hudhaify_128kbps',
      arabicName: 'علي الحذيفي',
      englishName: 'Ali Al-Hudhaify',
    ),
    Reciter(
      id: 'Husary_Muallim_128kbps',
      arabicName: 'محمود خليل الحصري',
      englishName: 'Mahmoud Al-Husary',
      style: 'المعلم',
    ),
    Reciter(
      id: 'Khaalid_Abdullaah_al-Qahtaanee_192kbps',
      arabicName: 'خالد القحطاني',
      englishName: 'Khalid Al-Qahtani',
    ),
    Reciter(
      id: 'Menshawi_16kbps',
      arabicName: 'محمد صديق المنشاوي',
      englishName: 'Mohamed Al-Minshawy',
      style: 'مرتل',
    ),
    Reciter(
      id: 'Minshawy_Mujawwad_192kbps',
      arabicName: 'محمد صديق المنشاوي',
      englishName: 'Mohamed Al-Minshawy',
      style: 'مجود',
    ),
    Reciter(
      id: 'Muhsin_Al_Qasim_192kbps',
      arabicName: 'محسن القاسم',
      englishName: 'Muhsin Al-Qasim',
    ),
    Reciter(
      id: 'Nabil_Rifa3i_48kbps',
      arabicName: 'نبيل الرفاعي',
      englishName: 'Nabil Ar-Rifai',
    ),
    Reciter(
      id: 'Parhizgar_48kbps',
      arabicName: 'شهريار برهيزكار',
      englishName: 'Parhizgar',
    ),
    Reciter(
      id: 'Sahl_Yassin_128kbps',
      arabicName: 'سهل ياسين',
      englishName: 'Sahl Yassin',
    ),
    Reciter(
      id: 'Salah_Al_Budair_128kbps',
      arabicName: 'صلاح البدير',
      englishName: 'Salah Al-Budair',
    ),
    Reciter(
      id: 'Saood_ash-Shuraym_128kbps',
      arabicName: 'سعود الشريم',
      englishName: 'Saud Ash-Shuraym',
    ),
    Reciter(
      id: 'Yaser_Salamah_128kbps',
      arabicName: 'ياسر سلامة',
      englishName: 'Yaser Salamah',
    ),
    Reciter(
      id: 'aziz_alili_128kbps',
      arabicName: 'عزيز العليلي',
      englishName: 'Aziz Alili',
    ),
    Reciter(
      id: 'mahmoud_ali_al_banna_32kbps',
      arabicName: 'محمود علي البنا',
      englishName: 'Mahmoud Ali Al-Banna',
    ),
  ];

  static Reciter get defaultReciter => all[3]; // Alafasy

  static Reciter? byId(String? id) {
    if (id == null) return null;
    for (final reciter in all) {
      if (reciter.id == id) return reciter;
    }
    return null;
  }
}
