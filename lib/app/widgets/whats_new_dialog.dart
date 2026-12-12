// GENERATED — DO NOT EDIT BY HAND
// Run: dart run scripts/update_whats_new.dart
// Version: 1.30.0

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore_for_file: lines_longer_than_80_chars ()

class WhatsNewDialog extends StatelessWidget {
  const WhatsNewDialog({super.key});

  static const String _currentVersion = '1.31.0';
  static const String _seenKey = 'whats_new_seen_version';

  static Future<void> showIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final seenVersion = prefs.getString(_seenKey);
    if (seenVersion == _currentVersion) return;
    if (!context.mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const WhatsNewDialog(),
    );

    await prefs.setString(_seenKey, _currentVersion);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_awesome,
                        size: 28,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'ما الجديد؟',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      _VersionSection(
                        version: '1.31.0',
                        isCurrent: true,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'قسم جديد للصحيفة السجادية الكاملة: ٥٤ دعاءً للإمام زين العابدين (ع).',
                              'قسم جديد للمناجاة الخمس عشرة للإمام السجاد (ع).',
                              'قسم جديد لوصايا الإمام علي (ع) من نهج البلاغة، ومنها عهد مالك الأشتر ووصيته لولديه الحسن والحسين (ع).',
                              'إضافة ٥ زيارات: مسلم بن عقيل (ع)، النبي (ص) عند قبره الشريف، والإمام الحسين (ع) في ليلة القدر والعيد ورجب وشعبان ونصف شعبان.',
                              'تصنيف الأدعية والزيارات حسب المعصوم مع فلتر سريع.',
                              'عرض المعصوم والمصدر لكل نص.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.30.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'تسبيح الزهراء (ع) في المسبحة بمراحله: ٣٤ تكبيرة ثم ٣٣ تحميدة ثم ٣٣ تسبيحة.',
                              'إضافة تسبيح النبي (ص) وتسبيح أهل البيت (ع) إلى المسبحة.',
                              'حكمة اليوم أصبحت داخل بطاقة الصلاة والتاريخ في الشاشة الرئيسية، مع نسخها وتصديرها.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.29.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'إضافة 17 دعاءً وزيارة جديدة إلى المكتبة، منها دعاء عرفة والقنوت والوتر وختم القرآن وأدعية الرزق وليلة القدر.',
                              'إضافة زيارات الإمام الرضا (ع) والكاظمين (ع) والعسكريين (ع) والسيدة الزهراء (ع) والإمام الحسين (ع) والزيارة الجامعة الصغيرة.',
                              'عرض مصدر كل نص مضاف من مواقع شيعية معروفة.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.28.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'تصدير الحكم كصور وPDF بكل الخيارات: السمة والمقاس والدقة والصيغة والخط والخلفية والعناصر.',
                              'إضافة شرح شخصي لكل حكمة وحفظه وإظهاره على بطاقة التصدير.',
                            ],
                          ),
                          _CategorySection(
                            title: 'إصلاحات',
                            icon: Icons.build_circle_outlined,
                            color: Colors.orange,
                            items: [
                              'معاينة حجم خط الأذكار تتفاعل مع الشريط مباشرة.',
                              'إزالة الرابط من نص الآية عند النسخ أو المشاركة النصية.',
                              'إصلاح ظهور الحروف كمربعات في ملفات PDF.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.27.2',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'إصلاحات',
                            icon: Icons.build_circle_outlined,
                            color: Colors.orange,
                            items: [
                              'فرض اتجاه الواجهة من اليمين إلى اليسار في جميع الشاشات.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.27.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'إصلاحات',
                            icon: Icons.build_circle_outlined,
                            color: Colors.orange,
                            items: [
                              'تحسين توافق التثبيت على مختلف أجهزة أندرويد وتقليل حجم الحزمة.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.27.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'طلب تحديد الموقع تلقائيًا عند فتح التطبيق لضبط مواقيت الصلاة والطقس على موقعك.',
                              'إعادة ترتيب بطاقة الصلاة القادمة بشكل منظم: الاسم والعد التنازلي ووقت الأذان، ثم الهجري والميلادي والموقع.',
                              'شريط مواقيت صلاة أوضح بخلايا متساوية وتمييز أنيق للصلاة القادمة.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.26.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'تأكيد قبل الخروج من التطبيق عند الرجوع من الشاشة الرئيسية.',
                              'دليل كامل لأحكام التجويد مع أمثلة قرآنية وبحث، من إعدادات المظهر أو قائمة القارئ.',
                              'أسماء السور بالعربية فقط في فهرس السور وصفحة الاستماع والرئيسية.',
                            ],
                          ),
                          _CategorySection(
                            title: 'ملاحظة',
                            icon: Icons.info_outline,
                            color: Colors.blue,
                            items: [
                              'تغيّر معرّف التطبيق إلى com.quran.techcsl، لذا يُثبَّت كتطبيق مستقل عن الإصدار السابق.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.25.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'بطاقة «أكمل القراءة» تعرض السورة والآية والجزء والصفحة مع شريط تقدم وتفتح المصحف مباشرة.',
                              'بطاقة الختمة مع صفحات اليوم وحالة التقدم، وعد تنازلي لأقرب مناسبة هجرية.',
                              'رأس موحد يجمع الصلاة القادمة والتاريخ الهجري والطقس، وشريط صلوات تفاعلي يميز الصلاة القادمة والماضية.',
                              'تخصيص الرئيسية: إخفاء البطاقات وإعادة ترتيبها، ووضع مختصر، وترتيب سياقي يرفع أذكار الوقت الحالي.',
                              'استئناف التلاوة من الرئيسية مع مؤقت نوم، وبحث سريع في القرآن من شريط العنوان.',
                              'هياكل تحميل وحركات ظهور متتابعة، وحالة واضحة عند تعذر جلب الطقس.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.24.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'عدّاد محفوظ لكل ذكر مع تصفير يومي تلقائي وسلسلة إنجاز عند إتمام أذكار الصباح والمساء.',
                              'مفضلة الأذكار، والبحث الذكي، والنسخ، والمشاركة النصية ومشاركة بطاقة صورة.',
                              'وضع تركيز بملء الشاشة مع الانتقال التلقائي للذكر التالي، ومسبحة دائرية بأهداف ٣٣ و١٠٠ و١٠٠٠.',
                              'تذكيرات محلية لأذكار الصباح والمساء، وبطاقة أذكار سياقية في الرئيسية حسب الوقت وبعد الصلاة.',
                              '٢٢ مجموعة و٨٩ ذكرًا مع المصادر والأحاديث والدرجات والفضائل، ونصوص كاملة لآية الكرسي وسور المعوذات.',
                              'وصول سريع لقسم الأذكار من الرئيسية، وإعادة تنظيم شاشته بالمجموعات والمفضلة والأدوات.',
                            ],
                          ),
                          _CategorySection(
                            title: 'إصلاحات',
                            icon: Icons.build_circle_outlined,
                            color: Colors.orange,
                            items: [
                              'عرض الآيات داخل الأذكار بخط قرآني يدعم الحروف العثمانية والعلامات الوقفية.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.23.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'إصلاحات',
                            icon: Icons.build_circle_outlined,
                            color: Colors.orange,
                            items: [
                              'إصلاح عدم ظهور ألوان التجويد عند استخدام خط حفص الذكي: تُستخرج الأحكام الآن من النص العثماني وتُطبَّق على كلمات النص المرسوم، فتعمل الألوان مع جميع الخطوط والروايات.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.23.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'زر «تلوين أحكام التجويد» في إعدادات المظهر لتلوين المد والغنة والقلقلة والإدغام والإخفاء والإقلاب والإظهار في صفحة المصحف.',
                              'مفتاح ألوان توضيحي لكل حكم تجويد أسفل المفتاح.',
                              'صفحة خطوط مستقلة ومنظّمة لخط التطبيق وخط التصدير، ببطاقات أنيقة ومعاينة موحّدة لكل خط.',
                              'البحث عن الخطوط بالاسم، وإضافة الملفات أو ZIP، وحذف الخطوط من مكان واحد.',
                            ],
                          ),
                          _CategorySection(
                            title: 'تحسينات',
                            icon: Icons.speed,
                            color: Colors.teal,
                            items: [
                              'تحميل الخطوط عند الحاجة فقط بدل تحميلها كلها عند الإقلاع، فلم يعد التطبيق يثقل عند استيراد أكثر من ١٠٠ خط.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.22.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'أمان',
                            icon: Icons.shield_outlined,
                            color: Colors.blueGrey,
                            items: [
                              'التحقق من التوقيع الرقمي للتطبيق ورفض تشغيل أي نسخة معدّلة أو موقّعة بمفتاح مختلف.',
                              'رصد أدوات الفحص والهندسة العكسية (Frida) ومصحّح الأخطاء وإيقاف التشغيل عند اكتشافها.',
                              'تفعيل تشويش رموز Dart لإخفاء أسماء الدوال والأصناف من ملف libapp.so.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.21.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'استيراد أي عدد من خطوط TTF/OTF/TTC دفعة واحدة من ملفات الجهاز (تحديد متعدد).',
                              'استيراد ملف مضغوط ZIP يحتوي على مجموعة خطوط واستخراج الخطوط الصالحة منه تلقائياً.',
                              '«وضع المؤذن» التفاعلي: رفع الأذان تلقائياً عند دخول وقت الصلاة، وشريط بارز أثناء الأذان مع زر إيقاف.',
                              'كتم الإشعارات والمكالمات أثناء الأذان عبر خاصية «عدم الإزعاج»، مع استعادتها بعد انتهائه.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.20.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'تحسينات',
                            icon: Icons.auto_awesome,
                            color: Colors.green,
                            items: [
                              'تطبيق الخط المختار على بطاقة «رحلتي» مع قائمة خطوط بنفس المعاينة الحيّة وإمكانية رفع الخطوط.',
                              'تطبيق الخط المختار على نص الإضافة في بطاقة الآية.',
                              'احترام الإعدادات الافتراضية للتصدير (السمة، المقاس، الدقة، الصيغة، الخط) في بطاقتي اليوم والرحلة أيضاً.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.20.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'سمات تصدير جديدة (ملكي، وردي، قرمزي، غابة، نعناعي، منتصف الليل، رملي، لافندر، رخامي، سيبيا، فيروزي).',
                              'دقات متعددة للتصدير (عادي، عالي، فائق) لعرض الأبعاد الكاملة بالبكسل قبل الحفظ.',
                              'صيغ تصدير إضافية: BMP وTIFF إلى جانب PNG وJPEG وWebP وPDF.',
                              'قائمة خطوط قابلة للتمرير تعرض شكل كل خط قبل استخدامه، مع إمكانية رفع أي عدد من خطوط TTF/OTF/TTC للتصدير دون التأثير على خطّ القرآن.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.19.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'توسيع مكتبة الأذان إلى أكثر من مئة مؤذن وأكثر من مئة تسجيل أذان بصيغ عالية الجودة.',
                              'إضافة «المفضلة» للأذان: ضع نجمة بجانب أي مؤذن ليظهر في مقدمة القائمة وفي تبويب المفضلة.',
                              '«وضع المؤذن» الجديد: شاشة مخصّصة للمؤذن في المسجد أو الحسينية تعرض الساعة وأوقات الصلاة والعدّاد التنازلي ورفع الأذان بلمسة واحدة من المفضلة.',
                              'حفظ الأذان في الجهاز وتشغيله دون اتصال بالإنترنت بعد تنزيله مرة واحدة.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.18.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'مربع حوار دعوة «قلعة التقنيات» عند فتح التطبيق مع زرّي «اشتراك» و«لاحقاً»، ورابط القناة محفوظ بصيغة مُعمّاة لا يمكن قراءتها.',
                              'قسم «إهداء» أنيق في الإعدادات إلى أرواح: ياسين مطر، وكامل مطر، ومهند حسن، وحسين ناصر، والأستاذ نعيم عامر.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.17.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إكمال نصوص الأذكار التي كانت مختصرة بنقاط (المعوذات والإخلاص والفلق والناس) وكتابتها كاملة.',
                              'عرض الآيات القرآنية داخل الأذكار (آية الكرسي والمعوذات وغيرها) بخط المصحف الكريم.',
                              'عرض العدّاد التنازلي للصلاة القادمة بصيغة ساعة:دقيقة:ثانية بخانتين لكل جزء.',
                              'جعل خط اسم الشهر الهجري في بطاقة اليوم المُصدَّرة يتبع خط التطبيق تلقائيًا.',
                              'إزالة خاصية رمز QR (الباركود) من بطاقات مشاركة الآيات.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.17.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'قائمة «علوم الآية» في شاشة القراءة: تفسير، معنى الكلمة، إعراب، صرف، بلاغة، فوائد، معجم الكلمات، وأسباب النزول — تعمل دون اتصال.',
                              'الإعراب الكامل والصرف من مدونة القرآن العربي كلمةً كلمة، ومعجم كلمات القرآن بالبحث عن الجذر.',
                              'أسباب النزول الصحيحة لكل آية.',
                              'قسم الاستماع: تشغيل السورة كاملة مع أكثر من ٤٠ قارئاً وتحميل السور للاستماع دون اتصال.',
                              'حفظ مواضع القراءة والعودة إليها، وخيار الفتح الفوري للتفسير بلمسة واحدة.',
                              'ألوان خلفية صفحة المصحف ووضع القراءة الليلية بخلفية سوداء ونص أبيض.',
                              'أذكار المسلم مقسّمة إلى الصباح والمساء والنوم والاستيقاظ والصلاة والعامة مع عدّاد لكل ذكر.',
                              'البحث الفوري في نص القرآن مع الانتقال إلى الصفحة وتظليل الآية.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.16.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'اختيار خط من ملفات جهازك (TTF/OTF/TTC) لتطبيقه على كامل واجهة التطبيق، مع إدارة خطوطك، دون التأثير على خطّ القرآن الكريم الذي يبقى بروايته.',
                              'الربط بالطقس: عند نزول المطر في منطقتك تظهر آية أو دعاء المطر في الصفحة الرئيسية مع إشعار.',
                              'عرض «حدث في مثل هذا اليوم» من الأحداث العالمية مع سنة وقوع كل حدث وإشعار يومي.',
                            ],
                          ),
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إزالة الترقيم الملحق بنهاية نصوص الحِكَم.',
                              'عند تحديد موقعك يُكتَب اسم مدينتك الفعلي بدل «موقعي الحالي».',
                              'نقل التاريخ الهجري إلى أعلى بطاقة اليوم المُصدَّرة.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.15.2',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح تداخل شريط التاريخ الهجري مع معلومات صفحة القرآن في شاشة القراءة.',
                              'فصل زر الرجوع عن زر تشغيل التلاوة بحيث لا يظهران متلاصقين في الشريط العلوي.',
                              'نقل أدوات الملاحظات والمناسبات والمظهر والإعدادات إلى قائمة «المزيد» لترتيب أوضح للشريط العلوي.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.15.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'ربط المناسبات بالتاريخ الهجري لتتكرر سنويًا على نفس اليوم الهجري، مع إشعار صباحي في يوم المناسبة وجدولة مستمرة تتجدّد عند فتح التطبيق.',
                              'عرض الساعة والعدّاد التنازلي من اليسار إلى اليمين بالأرقام العربية.',
                              'ترتيب التاريخ الهجري في بطاقة اليوم المُصدَّرة بحيث لا تتناثر حروف الشهر فوق التاريخ.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.15.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'صفحة «رحلتي» الجديدة: حلقة تغطية المصحف، وعدّادات الصفحات والآيات والدقائق، وسلسلة المداومة وأطول سلسلة.',
                              'قياس دقيق لزمن القراءة عبر تتبّع جلسات القراءة مع إيقاف تلقائي عند الخمول، وتقدير عدد الآيات المقروءة.',
                              'مخطط وِرد القراءة لآخر ٧ / ٣٠ / ٩٠ يومًا، وخريطة حرارية لسجل المداومة مع تبديل العرض بين الصفحات والدقائق.',
                              'خريطة تغطية القرآن لكل سورة، ولوحة للختمة (الوتيرة والمتوقع والمتبقي ووِرد اليوم)، ولوحة للحفظ.',
                              'لوحة إنجازات وخلاصة ذكية، وبطاقة «رحلتي» في الصفحة الرئيسية تعرض التقدم اليومي.',
                              'تصدير ملخص «رحلتي» بأربعة مقاسات (مربع، ٤:٥، ستوري، عريض) وبصيغ PNG وJPEG وWebP وPDF.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.14.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'صفحة رئيسية جديدة عند فتح التطبيق تعرض مواقيت الصلاة والتاريخ الهجري والمناسبة اليومية، مع عدّاد تنازلي حتى الصلاة القادمة واختصارات سريعة.',
                              'اختيار خط واجهة التطبيق (الافتراضي، أميري، المراعي) من الإعدادات دون التأثير على خطّ القرآن الكريم.',
                              'واجهة مفاتيح الجنان تعرض عناوين الأقسام وشارات النوع والاقتباسات والهوامش والتنبيهات، مع عرض السور والآيات في بطاقات مرقّمة.',
                              'مصمّم تصدير الصور: أحجام جاهزة (مربع، ٤:٥، ستوري، عريض) بدقة مطابقة، واثنتا عشرة سمة، وطبقات اختيارية، وخلفية من صورك.',
                              'استيراد خطوط المستخدم (TTF/OTF) لاستخدامها في الصور فقط دون التأثير على خطّ القرآن.',
                              'تصدير الصور بصيغ PNG وJPEG وWebP، وبطاقة PDF قابلة للطباعة.',
                            ],
                          ),
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح فواصل النص الفارغة في مفاتيح الجنان بحيث لا تنقسم السور ولا تظهر فراغات عشوائية.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.14.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'كتاب «مفاتيح الجنان» كاملاً مدمجاً داخل التطبيق مع فهرس الأجزاء والأقسام وبحث فوري، والنص قابل للنسخ والمشاركة دون اتصال.',
                              'إعادة تنظيم الكتاب في «مفاتيح الجنان» و«الباقيات الصالحات» مع قسم للمقدمات وقسم للفهرس، وعرض عنوان كل مجموعة.',
                              'تقسيم محتوى الأقسام المرقّم (الأول، الثاني…) إلى عناصر مستقلة، وترتيب فهرس الموضوعات بأرقام الصفحات.',
                              'تلوين الإعراب حسب الوظيفة النحوية (فعل، فاعل، مفعول، مبتدأ، خبر، جرّ، حال، صفة...) مع شارة لكل وظيفة.',
                              'لون مميّز لكل مصدر تفسير في قائمة المصادر وفي بطاقات العرض لتمييزها بسهولة.',
                              'إعادة تنظيم الإعدادات في سبعة أقسام مع حقل بحث للوصول السريع لأي إعداد.',
                              'قسم لاختيار مصدر التفسير الافتراضي وضبط إعدادات الأذان من مكان واحد مشترك.',
                            ],
                          ),
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'تنظيف فواصل النص والعلامات الزائدة من محتوى مفاتيح الجنان.',
                            ],
                          ),
                          _CategorySection(
                            title: 'التحسينات',
                            icon: Icons.trending_up,
                            color: Colors.blue,
                            items: [
                              'الألوان تناسب الوضعين الفاتح والداكن في الإعراب والتفاسير.',
                              'زر الإعدادات يفتح قسم المتابعة عند الضغط المطوّل.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.13.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'خمسة تفاسير شيعية كاملة مدمجة داخل التطبيق وتعمل دون اتصال: الميزان، الأمثل، مجمع البيان، النور، ونقول وروايات.',
                              'إعراب القرآن الكريم (إعراب الكرباسي) لكل آية كلمة بكلمة.',
                              'نافذة التفسير تعرض قائمة مصادر للاختيار بين التفسير والترجمة العامة والتفاسير الخمسة والإعراب.',
                              'زر «إعراب» في قائمة خيارات الآية.',
                            ],
                          ),
                          _CategorySection(
                            title: 'التحسينات',
                            icon: Icons.trending_up,
                            color: Colors.blue,
                            items: [
                              'صوت الأذان الذي تحمّله يُحفظ في ملفات بيانات التطبيق ليُعاد تشغيله لاحقاً دون إعادة التحميل.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.12.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'تلاوة الآيات مع تظليل الآية الجارية والتمرير التلقائي، مع ٢٤ قارئاً وتحكم بالسرعة والتكرار.',
                              'التفسير والترجمة لكل آية (الميسّر، الجلالين، والترجمة الإنجليزية) مع تخزين مؤقت للاستخدام دون اتصال.',
                              'خطة ختمة القرآن مع متابعة الورد اليومي وشريط التقدم.',
                              'إحصاءات القراءة اليومية وسلسلة المواصلة وآخر ٧ أيام.',
                              'وضع الحفظ: إخفاء الكلمات تدريجياً، اختبار الحفظ، والاستماع مع التكرار.',
                              'أدوات التلاوة والتفسير والحفظ من قائمة خيارات الآية مباشرة.',
                            ],
                          ),
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'تصحيح تحويل التاريخ الهجري إلى ميلادي وبالعكس.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.8.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح تصدير نسحة احتياطية على الويب ونظام لينكس',
                            ],
                          ),
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'ميزة التمرير التلقائي للقراءة بدون لمس',
                              'تصميم جديد للإعدادات',
                            ],
                          ),
                          _CategorySection(
                            title: 'أخرى',
                            icon: Icons.auto_awesome,
                            color: Colors.blueGrey,
                            items: [
                              'حفظ العلامات تلقائياً عند وجود تصنيف واحد',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.7.6',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح مشكلة عدم ظهور الآية بشكل كامل بعد الانتقال إليها.',
                            ],
                          ),
                          _CategorySection(
                            title: 'التحسينات',
                            icon: Icons.trending_up,
                            color: Colors.blue,
                            items: [
                              'تم تحسين التبديل بين وضع الكتاب والتمرير العمودي لتجربة أكثر سلاسة.',
                            ],
                          ),
                          _CategorySection(
                            title: 'أخرى',
                            icon: Icons.auto_awesome,
                            color: Colors.blueGrey,
                            items: ['تظليل الآية عند استعادة آخر موضع قراءة.'],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.7.5',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح مشكلة الصفحتين 488 - 489 في رواية ورش',
                              'إصلاح مشكلة ظهور نتائج البحث بدون تظليل الكلمة المطابقة.',
                              'إصلاح مشكلة في مظهر ألوان الجهاز (Dynamic) كانت تجعل معظم الأسطح تستخدم نفس لون.',
                              'إصلاح تعطل تطبيق الويب',
                            ],
                          ),
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'إضافة ميزة النسخ الاحتياطي والاستيراد للعلامات المرجعية والملاحظات.',
                              'إضافة مظهر جديد سيبيا (Sepia).',
                              'إضافة خيارات مطابقة متعددة للبحث (تلقائي/مطابق/بداية الكلمة/داخل الكلمة/مرن).',
                            ],
                          ),
                          _CategorySection(
                            title: 'الأداء',
                            icon: Icons.speed,
                            color: Colors.indigo,
                            items: ['تحسينات طفيفة في الأداء والاستقرار.'],
                          ),
                          _CategorySection(
                            title: 'التحسينات',
                            icon: Icons.trending_up,
                            color: Colors.blue,
                            items: [
                              'تحسين صفحة الإعدادات.',
                              'تحسين البحث ليعطي نتائج أكثر دقة عند كتابة حرفين أو أكثر.',
                            ],
                          ),
                          _CategorySection(
                            title: 'العلامات',
                            icon: Icons.bookmarks,
                            color: Colors.orange,
                            items: [
                              'فصل الملاحظات عن العلامات المرجعية لتصبح مرتبطة بالآية مباشرة.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.6.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح مشكلة التظليل في نتائج البحث للكلمات المطابقة',
                            ],
                          ),
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'إضافة خيار عرض رقم الحزب في رأس الصفحة',
                              'إضافة خيار لتغيير ارتفاع الأسطر',
                              'إضافة ميزة إبقاء الشاشة مضاءة أثناء القراءة',
                              'دعم Material You (استخدام الوان الجهاز في التطبيق)',
                            ],
                          ),
                          _CategorySection(
                            title: 'التحسينات',
                            icon: Icons.trending_up,
                            color: Colors.blue,
                            items: [
                              'تحسين ألوان وضع القراءة الفاتح',
                              'تحسين تجربة القراءة في الوضع الأفقي',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.5.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'نظام علامات مرجعية جديد مع تصنيفات وألوان قابلة للتخصيص',
                            ],
                          ),
                          _CategorySection(
                            title: 'واجهة المستخدم',
                            icon: Icons.palette,
                            color: Colors.purple,
                            items: [
                              'شاشة مخصصة لعرض وتصفية العلامات حسب التصنيف',
                            ],
                          ),
                          _CategorySection(
                            title: 'الملاحظات',
                            icon: Icons.edit_note,
                            color: Colors.teal,
                            items: [
                              'أرقام الآيات المحفوظة تظهر الآن بلون التصنيف مع تمييز الملاحظات',
                            ],
                          ),
                          _CategorySection(
                            title: 'أخرى',
                            icon: Icons.auto_awesome,
                            color: Colors.blueGrey,
                            items: [
                              'إعادة تصميم قائمة الآية لتجربة أسرع وأبسط',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.4.4',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'رواية ورش عن نافع: دعم كامل لرواية ورش بالرسم العثماني المخصص، مع ضبط فواصل الآيات والترقيم الخاص بالرواية.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.4.3',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح: الانتقال إلى آية أو سورة أو صفحة معينة في وضع الكتاب.',
                              'إصلاح: استعادة آخر موضع قراءة الآن بشكل صحيح عند فتح التطبيق في وضع الكتاب.',
                            ],
                          ),
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'ميزة: الحفاظ على موضع القراءة عند التبديل بين وضع الكتاب والوضع العادي.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.4.2',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح: خطأ إملائي في الآية 46 من سورة الأعراف.',
                            ],
                          ),
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'إضافة وضع الكتاب للتنقل بين الصفحات بالسحب.',
                              'إضافة خيار اللون الأسود الحقيقي لشاشات OLED.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.3.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح مشكلة عدم تطبيق إعدادات سماكة الخط.',
                              'إصلاح مشكلة الخط في النصوص المنسوخة.',
                            ],
                          ),
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'إضافة زر "انتقال" لتسهيل التنقل عند استخدام نوافذ الانتقال.',
                              'تصميم جديد ومحسّن لنافذة خيارات الآية.',
                            ],
                          ),
                          _CategorySection(
                            title: 'الأداء',
                            icon: Icons.speed,
                            color: Colors.indigo,
                            items: ['تحسينات عامة على أداء التطبيق وسرعته.'],
                          ),
                          _CategorySection(
                            title: 'أخرى',
                            icon: Icons.auto_awesome,
                            color: Colors.blueGrey,
                            items: [
                              'أصبح التطبيق متاحًا الآن كتطبيق ويب تقدمي (PWA)!',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.2.5',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح مشكلة ظهور فجوات بين الكلمات عند تكبير الخط.',
                            ],
                          ),
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'إضافة نص القرآن الكريم بخط حفص بالرسم العثماني(على رواية حفص).',
                            ],
                          ),
                          _CategorySection(
                            title: 'أخرى',
                            icon: Icons.auto_awesome,
                            color: Colors.blueGrey,
                            items: [
                              'يمكنك الآن النقر مباشرة على العناصر في عجلات التنقل لتحديدها.',
                              'النقر على السورة أو الجزء أو الصفحة في الترويسة المثبتة سيفتح مربع حوار إدخال للتنقل السريع إلى السورة/الجزء/الصفحة.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.2.4',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح: قص بداية الآيات الطويلة تلقائياً لضمان ظهور الكلمة المبحوث عنها في المعاينة',
                            ],
                          ),
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'ميزة: إضافة خيار إظهار نتائج البحث المطابقة فقط',
                              'بالإضافة إلى تحسينات طفيفة في أداء التطبيق بشكل عام.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.2.3',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'واجهة المستخدم',
                            icon: Icons.palette,
                            color: Colors.purple,
                            items: [
                              'FIX: reproducible build is failing due to Flutter SDK mismatch',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.2.2',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: ['إصلاح عدد الآيات في ترويسة السورة'],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.2.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'واجهة المستخدم',
                            icon: Icons.palette,
                            color: Colors.purple,
                            items: [
                              'build: update the release workflow to support reproducible builds on F-Droid',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.2.0',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'الإصلاحات',
                            icon: Icons.bug_report,
                            color: Colors.red,
                            items: [
                              'إصلاح مشكلة عدم ظهور نتائج عند البحث عن بعض الكلمات مثل لفظ الجلالة (الله)',
                            ],
                          ),
                          _CategorySection(
                            title: 'التحسينات',
                            icon: Icons.trending_up,
                            color: Colors.blue,
                            items: ['تحسين دقة نتائج البحث', 'تحسينات أخرى:'],
                          ),
                          _CategorySection(
                            title: 'أخرى',
                            icon: Icons.auto_awesome,
                            color: Colors.blueGrey,
                            items: [
                              'تقليل حجم الفهرس  عن طريق استبعاد الرموز القرآنية، علامات الترقيم، والأرقام من الفهرس',
                              'استخدام تأثير الزجاج للزر العائم',
                              'زيادة حجم فواصل الآيات',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.1.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'ميزات جديدة',
                            icon: Icons.new_releases,
                            color: Colors.green,
                            items: [
                              'مما يحسن إمكانية الوصول إلى هذه الميزات الأساسية.',
                            ],
                          ),
                          _CategorySection(
                            title: 'البحث',
                            icon: Icons.search,
                            color: Colors.blueGrey,
                            items: [
                              'يتميز شريط التطبيق الآن بأيقونات مخصصة للبحث والإشارات المرجعية،',
                            ],
                          ),
                          _CategorySection(
                            title: 'واجهة المستخدم',
                            icon: Icons.palette,
                            color: Colors.purple,
                            items: [
                              'تم إعادة تصميم واجهة التنقل السريع لتجربة مستخدم أكثر سهولة.',
                            ],
                          ),
                          _CategorySection(
                            title: 'أخرى',
                            icon: Icons.auto_awesome,
                            color: Colors.blueGrey,
                            items: [
                              'يقدم هذا الإصدار إعادة تصميم للصفحة الرئيسية.',
                              'التغييرات الرئيسية تشمل:',
                              'تم استبدال شريط التنقل السفلي بزر عائم للوصول',
                              'السريع إلى التنقل السريع.',
                            ],
                          ),
                        ],
                      ),
                      _VersionSection(
                        version: '1.0.1',
                        isCurrent: false,
                        categories: [
                          _CategorySection(
                            title: 'التحسينات',
                            icon: Icons.trending_up,
                            color: Colors.blue,
                            items: [
                              'إعطاء الألف الخنجرية مساحة أكبر في نص القرآن لتحسين القراءة.',
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('فهمت، شكراً'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VersionSection extends StatelessWidget {
  const _VersionSection({
    required this.version,
    required this.isCurrent,
    required this.categories,
  });

  final String version;
  final bool isCurrent;
  final List<_CategorySection> categories;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ExpansionTile(
        key: isCurrent ? const Key('current_version') : null,
        initiallyExpanded: isCurrent,
        tilePadding: const EdgeInsets.symmetric(horizontal: 8),
        childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        title: Row(
          children: [
            Text(
              'v$version',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (isCurrent) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'الحالي',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        children: [for (final cat in categories) cat],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final t in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, right: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: textTheme.bodyMedium),
                  Expanded(child: Text(t, style: textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
