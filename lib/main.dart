import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

void main() {
  runApp(const NextDubCinemaApp());
}

class NextDubCinemaApp extends StatelessWidget {
  const NextDubCinemaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'سینمای دوبله هوشمند',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: const Color(0xFFE50914),
        scaffoldBackgroundColor: const Color(0xFF0E0E12),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE50914),
          secondary: Color(0xFFFFB703),
        ),
      ),
      home: const CinemaHomeScreen(),
    );
  }
}

class CinemaHomeScreen extends StatefulWidget {
  const CinemaHomeScreen({super.key});

  @override
  State<CinemaHomeScreen> createState() => _CinemaHomeScreenState();
}

class _CinemaHomeScreenState extends State<CinemaHomeScreen> {
  final String tmdbApiKey = '73b6e792b12c9e8d83a7305843821eb9';
  final String geminiApiKey = 'AQ.Ab8RN6JMmv_6F7ue5hAVlks7c9irWB3MXCA0TJBsCXxQ5bf3EQ';

  final FlutterTts _tts = FlutterTts();
  final TextEditingController _searchController = TextEditingController();

  List> _movies = [];
  final Set<String> _favorites = {};
  bool _isLoading = true;
  String _selectedCategory = 'همه';
  String _activeVoiceLang = 'en-US';
  bool _hasPersianLocalVoice = false;

  final List> _fallbackMovies = [
    {
      'title': 'Big Buck Bunny',
      'category': 'فیلم',
      'genre': 'انیمیشن متن‌باز • کمدی',
      'accent': Color(0xFF047857),
      'icon': Icons.pets,
      'overview': 'انیمیشن کوتاه متن‌باز ساخت استودیوی بلندر درباره خرگوشی مهربان که در برابر شیطنت‌های سه سنجاب می‌ایستد.',
      'poster_path': null,
      'video_url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      'is_local': false,
      'dialogues': [
        'راوی: روزی زیبا در جنگل آغاز می‌شود و همه چیز آرام به نظر می‌رسد.',
        'خرگوش بزرگ: امروز قرار است از این روز زیبای بهاری لذت ببرم.',
        'سنجاب‌ها: بیایید کمی شوخی و شیطنت راه بیندازیم!',
      ],
    },
    {
      'title': 'Sintel',
      'category': 'فیلم',
      'genre': 'فانتزی متن‌باز • ماجراجویی',
      'accent': Color(0xFF6D28D9),
      'icon': Icons.auto_awesome,
      'overview': 'فیلم کوتاه متن‌باز بنیاد بلندر درباره دختری جوان که در جستجوی اژدهای دوست‌داشتنی خود سفری پرمخاطره را آغاز می‌کند.',
      'poster_path': null,
      'video_url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4',
      'is_local': false,
      'dialogues': [
        'سینتل: سال‌هاست به دنبال تو گشته‌ام؛ هر کجا که باشی پیدایت می‌کنم.',
        'پیرمرد: بعضی سفرها برای پیدا کردن چیزی است که از اول در درون تو بوده است.',
        'سینتل: این سفر فقط به خاطر دوستی ماست.',
      ],
    },
    {
      'title': 'Tears of Steel',
      'category': 'فیلم',
      'genre': 'علمی‌تخیلی متن‌باز • اکشن',
      'accent': Color(0xFF0369A1),
      'icon': Icons.precision_manufacturing,
      'overview': 'فیلم علمی‌تخیلی متن‌باز درباره گروهی از دانشمندان و مبارزان در آینده‌ای تحت سلطه ربات‌ها.',
      'poster_path': null,
      'video_url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',
      'is_local': false,
      'dialogues': [
        'تام: باید ماشین را دوباره روشن کنیم؛ این تنها راه نجات است.',
        'سلیا: اگر زمان را از دست بدهیم، همه چیز تمام می‌شود.',
        'تام: آماده باشید؛ لحظه سرنوشت‌ساز فرا رسیده است.',
      ],
    },
    {
      'title': 'Dexter',
      'category': 'سریال',
      'genre': 'جنایی • معمایی',
      'accent': Color(0xFF7F1D1D),
      'icon': Icons.bloodtype,
      'overview': 'کارشناس تحلیل خون پلیس میامی که در زندگی مخفی خود قاتل زنجیره‌ای مجرمان فراری از قانون است.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'دکستر: شب‌ها وقتی شهر می‌خوابد، تاریکی واقعی من بیدار می‌شود.',
        'دکستر: قانون همیشه قاتلان را مجازات نمی‌کند؛ من این کار را می‌کنم.',
        'دبرا: دکستر، بعضی رازها خیلی سنگین‌تر از آنند که پنهان بمانند.',
      ],
    },
    {
      'title': 'Sherlock',
      'category': 'سریال',
      'genre': 'معمایی • کارآگاهی',
      'accent': Color(0xFF1E3A8A),
      'icon': Icons.search,
      'overview': 'شرلوک هلمز و دکتر جان واتسون با هوش و دقت بی‌نظیر، پیچیده‌ترین پرونده‌های جنایی لندن مدرن را حل می‌کنند.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'شرلوک: تو می‌بینی، اما مشاهده نمی‌کنی؛ تفاوت این دو بسیار زیاد است.',
        'واتسون: وقتی غیرممکن‌ها را کنار بگذاری، هرچه بماند حقیقت است.',
        'شرلوک: بازی دوباره شروع شده؛ اطلاعات بده.',
      ],
    },
    {
      'title': 'The Dark Knight',
      'category': 'فیلم',
      'genre': 'اکشن • جنایی',
      'accent': Color(0xFF312E81),
      'icon': Icons.shield,
      'overview': 'بتمن، جیمز گوردون و هاروی دنت برای مقابله با هرج‌ومرج جوکر در شهر گاتهام وارد نبردی سرنوشت‌ساز می‌شوند.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'جوکر: چرا این‌قدر جدی هستی؟',
        'بتمن: قهرمان‌ها می‌توانند حتی به قیمت از دست دادن همه چیز، انتخاب درستی بکنند.',
        'گوردون: او نگهبان خاموش و شوالیه تاریکی است.',
      ],
    },
    {
      'title': 'Peaky Blinders',
      'category': 'سریال',
      'genre': 'درام • تاریخی',
      'accent': Color(0xFF78350F),
      'icon': Icons.workspace_premium,
      'overview': 'خانواده شلبی در بیرمنگام پس از جنگ جهانی اول برای گسترش نفوذ و قدرت خود تلاش می‌کنند.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'تامی: من همیشه برنامه‌ای دارم؛ فقط باید زمانش برسد.',
        'پالی: در این خانواده، وفاداری از هر چیز دیگری مهم‌تر است.',
        'آرتور: ما به این شهر تعلق داریم، چه بخواهند چه نخواهند.',
      ],
    },
    {
      'title': 'Arrow',
      'category': 'سریال',
      'genre': 'اکشن • ماجراجویی',
      'accent': Color(0xFF065F46),
      'icon': Icons.gps_fixed,
      'overview': 'الیور کوئین پس از پنج سال بقا در جزیره‌ای دورافتاده، به استار سیتی بازمی‌گردد تا با کمان و مهارت‌های رزمی عدالت را اجرا کند.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'الیور: پنج سال در جهنم زنده ماندم تا امروز برگردم.',
        'الیور: این شهر در تاریکی فرو رفته و کسی باید جلوی آن را بگیرد.',
        'دیگل: پس آماده باش؛ ما از امشب شروع می‌کنیم.',
      ],
    },
    {
      'title': 'Inception',
      'category': 'فیلم',
      'genre': 'علمی‌تخیلی • مهیج',
      'accent': Color(0xFF1D4ED8),
      'icon': Icons.blur_on,
      'overview': 'دزدی ماهر که با نفوذ به لایه‌های عمیق رویا اسرار را می‌رباید، ماموریتی غیرممکن برای کاشت یک ایده قبول می‌کند.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'کاب: یک ایده مثل ویروس است؛ مقاوم، مسری و بسیار دشوار برای ریشه‌کن شدن در ذهن.',
        'آریادنه: اگر رویا فرو بریزد چه اتفاقی می‌افتد؟',
        'کاب: ذهن قربانی به شدت واکنش نشان می‌دهد.',
      ],
    },
    {
      'title': 'Breaking Bad',
      'category': 'سریال',
      'genre': 'درام • جنایی',
      'accent': Color(0xFF14532D),
      'icon': Icons.science,
      'overview': 'معلم شیمی پس از تشخیص بیماری، برای تامین آینده خانواده‌اش وارد دنیای پرخطر تولید مواد می‌شود.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'والتر: من در خطر نیستم اسکایلر؛ من کسی هستم که در را می‌زند.',
        'جسی: یعنی ما الان دقیقاً داریم چیکار می‌کنیم؟',
        'والتر: داریم قوانین بازی را عوض می‌کنیم.',
      ],
    },
    {
      'title': 'Squid Game',
      'category': 'سریال',
      'genre': 'بقا • مهیج',
      'accent': Color(0xFF9D174D),
      'icon': Icons.change_history,
      'overview': 'صدها فرد بدهکار برای برنده شدن جایزه بزرگ وارد بازی‌های مرگبار و نوستالژیک کودکان می‌شوند.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'مجری: بازی اول شروع شد؛ فقط کافی است در لحظه مناسب حرکت نکنید.',
        'گی‌هون: ما که فقط برای یک بازی ساده آمده بودیم!',
        'بازیکن: هیچ راه برگشتی وجود ندارد.',
      ],
    },
    {
      'title': 'Interstellar',
      'category': 'فیلم',
      'genre': 'علمی‌تخیلی • درام',
      'accent': Color(0xFF0F766E),
      'icon': Icons.public,
      'overview': 'گروهی از فضانوردان برای یافتن سیاره‌ای قابل سکونت و نجات بشر وارد کرم‌چاله‌ای فضایی می‌شوند.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'کوپر: ما همیشه جایگاه خودمان را در ستاره‌ها فراموش کرده‌ایم.',
        'برند: عشق تنها چیزی است که می‌تواند زمان و فضا را درنوردد.',
        'کوپر: هر ثانیه اینجا، سال‌ها در زمین می‌گذرد.',
      ],
    },
    {
      'title': 'Daredevil',
      'category': 'سریال',
      'genre': 'اکشن • جنایی',
      'accent': Color(0xFF991B1B),
      'icon': Icons.hearing,
      'overview': 'وکیل نابینای روزها و مبارز نقاب‌دار شب‌ها، در محله هلز کیچن با جرم و فساد می‌جنگد.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'مت: من قاضی نیستم، اما در این شهر کسی نباید از قانون فرار کند.',
        'فوگی: تو واقعاً فکر می‌کنی با این ضربه‌ها همه چیز درست می‌شود؟',
        'مت: اگر من نایستم، هیچ‌کس نمی‌ایستد.',
      ],
    },
    {
      'title': 'Mr. Robot',
      'category': 'سریال',
      'genre': 'مهیج • سایبری',
      'accent': Color(0xFF334155),
      'icon': Icons.terminal,
      'overview': 'مهندس امنیت سایبری که در روز کارمند امنیتی است و شب‌ها به عنوان هکر زیرزمینی علیه شرکت‌های بزرگ می‌جنگد.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'الیوت: سلام دوست من؛ آیا واقعاً می‌خواهی حقیقت را بدانی؟',
        'مستر ربات: کنترل یک توهم است؛ ما فقط می‌توانیم کدها را عوض کنیم.',
        'دارلین: اگر قرار است سیستم را بزنیم، باید بی‌رحم و دقیق باشیم.',
      ],
    },
    {
      'title': 'Oppenheimer',
      'category': 'فیلم',
      'genre': 'بیوگرافی • تاریخی',
      'accent': Color(0xFFB45309),
      'icon': Icons.bolt,
      'overview': 'داستان جی. رابرت اوپنهایمر و نقش او در پروژه منهتن و ساخت نخستین بمب اتمی تاریخ.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'اوپنهایمر: نظریه اینجا تا کجا می‌تواند ما را ببرد؟',
        'استراوس: تاریخ فقط وقتی به نفع ماست که خودمان آن را بنویسیم.',
        'اوپنهایمر: حالا من به مرگ تبدیل شده‌ام، نابودکننده جهان‌ها.',
      ],
    },
    {
      'title': 'The Witcher',
      'category': 'سریال',
      'genre': 'فانتزی • اکشن',
      'accent': Color(0xFF4C1D95),
      'icon': Icons.auto_fix_high,
      'overview': 'گرالت از ریویا، شکارچی هیولاهای جهش‌یافته، در دنیایی پر از جادو، سیاست و موجودات خطرناک سرنوشت خود را دنبال می‌کند.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'گرالت: شر همان شر است؛ چه بزرگ باشد، چه کوچک، چه کمتر.',
        'ینیفر: قدرت بهایی دارد که همه حاضر به پرداختنش نیستند.',
        'سیری: من دیگر نمی‌خواهم فرار کنم؛ می‌خواهم یاد بگیرم.',
      ],
    },
    {
      'title': 'Dune: Part Two',
      'category': 'فیلم',
      'genre': 'علمی‌تخیلی • حماسی',
      'accent': Color(0xFF92400E),
      'icon': Icons.landscape,
      'overview': 'پل آتریدیس در کنار چانی و فرمن‌ها برای انتقام و مقابله با خاندان هارکونن در سیاره آراکیس متحد می‌شود.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'پل: من به دنبال قدرت نیستم؛ فقط می‌خواهم مردمم زنده بمانند.',
        'چانی: صحرا همه چیز را پس می‌گیرد، مگر اینکه بلد باشی در آن بمانی.',
        'استیلگار: نشانه‌ها روشن است؛ او همان است.',
      ],
    },
    {
      'title': 'Better Call Saul',
      'category': 'سریال',
      'genre': 'درام • حقوقی',
      'accent': Color(0xFFA16207),
      'icon': Icons.gavel,
      'overview': 'تحول تدریجی جیمی مک‌گیل، وکیل کم‌درآمد و پرانرژی، به سول گودمن در دنیای پرمخاطره جرم و قانون.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'جیمی: اگر قانون درت نمی‌دهد، باید راه خودش را پیدا کنی.',
        'مایک: وقتی وارد این بازی می‌شوی، دیگر راه برگشتی نیست.',
        'کیم: ما دقیقاً می‌دانستیم داریم چه کاری می‌کنیم.',
      ],
    },
    {
      'title': 'John Wick',
      'category': 'فیلم',
      'genre': 'اکشن • مهیج',
      'accent': Color(0xFF1F2937),
      'icon': Icons.local_fire_department,
      'overview': 'قاتل حرفه‌ای بازنشسته پس از تعرض به زندگی آرامش، بار دیگر به دنیای زیرزمینی آدمکش‌ها بازمی‌گردد.',
      'poster_path': null,
      'video_url': '',
      'is_local': false,
      'dialogues': [
        'جان: فقط می‌خواستم در آرامش زندگی کنم.',
        'وینستون: قوانین اینجا ساده است؛ تا وقتی که زیر پا گذاشته شوند.',
        'جان: هر کسی که این کار را کرده، بهایش را می‌دهد.',
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _setupTts();
    _loadMovies();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _setupTts() async {
    try {
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      final langs = await _tts.getLanguages;
      if (langs is List && langs.isNotEmpty) {
        final hasFa = langs.any((l) => l.toString().toLowerCase().startsWith('fa'));
        _hasPersianLocalVoice = hasFa;
        if (hasFa) {
          _activeVoiceLang = 'fa-IR';
        } else {
          final hasEn = langs.any((l) => l.toString().toLowerCase().startsWith('en'));
          _activeVoiceLang = hasEn ? 'en-US' : langs.first.toString();
        }
        await _tts.setLanguage(_activeVoiceLang);
      }
    } catch (_) {}
  }

  Future<void> _loadArchiveMovies() async {
    setState(() => _isLoading = true);
    try {
      final searchUri = Uri.parse(
        'https://archive.org/advancedsearch.php?q=mediatype:(movies)+AND+format:(MPEG4)&fl[]=identifier,title,description&rows=12&page=1&output=json',
      );
      final res = await http.get(searchUri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final decoded = json.decode(res.body);
        final docs = decoded['response']?['docs'];
        final archiveItems = >[];

        if (docs is List) {
          for (final doc in docs) {
            if (doc is Map && doc['identifier'] != null) {
              final id = doc['identifier'].toString();
              final title = (doc['title'] ?? id).toString();
              final rawDesc = doc['description'];
              final desc = (rawDesc is String && rawDesc.isNotEmpty)
                  ? rawDesc.replaceAll(RegExp(r'<[^>]*>'), '').trim()
                  : 'فیلم آزاد از آرشیو اینترنت (Internet Archive) آماده پخش مستقیم.';
              final shortDesc = desc.length > 180 ? '${desc.substring(0, 180)}...' : desc;

              String mp4Url = '';
              try {
                final metaRes = await http
                    .get(Uri.parse('https://archive.org/metadata/$id/files'))
                    .timeout(const Duration(seconds: 5));
                if (metaRes.statusCode == 200) {
                  final metaJson = json.decode(metaRes.body);
                  final files = metaJson['result'];
                  if (files is List) {
                    for (final f in files) {
                      if (f is Map) {
                        final fname = (f['name'] ?? '').toString();
                        if (fname.toLowerCase().endsWith('.mp4')) {
                          mp4Url = 'https://archive.org/download/$id/${Uri.encodeComponent(fname)}';
                          break;
                        }
                      }
                    }
                  }
                }
              } catch (_) {}

              if (mp4Url.isNotEmpty) {
                archiveItems.add({
                  'title': title,
                  'category': 'فیلم',
                  'genre': 'آرشیو آزاد • پخش مستقیم',
                  'accent': const Color(0xFF0F766E),
                  'icon': Icons.cloud_done,
                  'overview': shortDesc,
                  'poster_path': null,
                  'video_url': mp4Url,
                  'is_local': false,
                  'dialogues': [
                    'دوبله فارسی: این اثر از آرشیو آزاد برای پخش مستقیم آماده شده است.',
                    shortDesc,
                  ],
                });
              }
            }
          }
        }

        if (archiveItems.isNotEmpty) {
          setState(() {
            _movies = [...archiveItems, ..._fallbackMovies];
            _isLoading = false;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${archiveItems.length} فیلم رایگان از آرشیو اضافه شد.')),
            );
          }
          return;
        }
      }
    } catch (_) {}

    setState(() => _isLoading = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('دریافت فیلم از آرشیو انجام نشد؛ لیست آماده نمایش داده شد.')),
      );
    }
  }

  Future<void> _loadMovies() async {
    setState(() => _isLoading = true);
    try {
      final res = await http
          .get(
            Uri.parse(
              'https://api.themoviedb.org/3/trending/all/week?api_key=$tmdbApiKey&language=fa-IR',
            ),
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        final decoded = json.decode(res.body);
        final rawList = decoded['results'];
        final parsed = >[];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map) {
              final ov = item['overview'];
              final title = (item['title'] ?? item['name'] ?? 'بدون عنوان').toString();
              final summary = (ov is String && ov.isNotEmpty)
                  ? ov
                  : 'خلاصه داستان این اثر برای دوبله فارسی آماده است.';
              final cat = item['media_type'] == 'tv' ? 'سریال' : 'فیلم';
              parsed.add({
                'title': title,
                'overview': summary,
                'poster_path': item['poster_path'],
                'category': cat,
                'genre': cat,
                'accent': const Color(0xFF1E293B),
                'icon': Icons.movie_creation_outlined,
                'video_url': '',
                'is_local': false,
                'dialogues': [
                  summary,
                  'نسخه دوبله فارسی برای $title آماده خواندن است.',
                ],
              });
            }
          }
        }

        setState(() {
          _movies = parsed.isNotEmpty
              ? [..._fallbackMovies, ...parsed]
              : List>.from(_fallbackMovies);
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}

    setState(() {
      _movies = List>.from(_fallbackMovies);
      _isLoading = false;
    });
  }

  Widget _buildPosterWidget(Map movie) {
    final poster = movie['poster_path'];
    final title = (movie['title'] ?? 'اثر').toString();
    final genre = (movie['genre'] ?? movie['category'] ?? '').toString();
    final Color accent = (movie['accent'] is Color)
        ? movie['accent'] as Color
        : const Color(0xFF1E293B);
    final IconData icon = (movie['icon'] is IconData)
        ? movie['icon'] as IconData
        : Icons.movie;

    Widget fallbackPoster() {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accent.withOpacity(0.95),
              const Color(0xFF121218),
            ],
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 42, color: Colors.white.withOpacity(0.9)),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Colors.white,
              ),
            ),
            if (genre.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                genre,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: Colors.white70),
              ),
            ],
          ],
        ),
      );
    }

    if (poster != null && poster.toString().isNotEmpty) {
      return Image.network(
        'https://image.tmdb.org/t/p/w500$poster',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallbackPoster(),
      );
    }
    return fallbackPoster();
  }

  Future<File?> _savePosterPng(Map movie, String safeTitle, Directory dir) async {
    try {
      final Color accent = (movie['accent'] is Color)
          ? movie['accent'] as Color
          : const Color(0xFF1E293B);
      final title = (movie['title'] ?? 'Movie').toString();

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 300, 420));
      final paint = Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, 420),
          [accent, const Color(0xFF121218)],
        );
      canvas.drawRect(const Rect.fromLTWH(0, 0, 300, 420), paint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 2,
      )..layout(maxWidth: 260);
      textPainter.paint(canvas, const Offset(20, 185));

      final picture = recorder.endRecording();
      final img = await picture.toImage(300, 420);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;

      final pngPath = '${dir.path}/${safeTitle}_poster.png';
      final file = File(pngPath);
      await file.writeAsBytes(byteData.buffer.asUint8List());
      return file;
    } catch (_) {
      return null;
    }
  }

  void _toggleFavorite(String title) {
    setState(() {
      if (_favorites.contains(title)) {
        _favorites.remove(title);
      } else {
        _favorites.add(title);
      }
    });
  }

  Future<void> _copyPersianText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('متن فارسی کپی شد.')),
      );
    }
  }

  Future<void> _speakLine(String rawLine) async {
    final cleanLine = rawLine.contains('：')
        ? rawLine.split('：').sublist(1).join('：').trim()
        : (rawLine.contains(':')
            ? rawLine.split(':').sublist(1).join(':').trim()
            : rawLine.trim());
    final source = cleanLine.isNotEmpty ? cleanLine : rawLine.trim();
    if (source.isEmpty) return;

    String textToDisplay = source;
    try {
      final model = GenerativeModel(
        model: 'gemini-2.0-flash',
        apiKey: geminiApiKey,
      );
      final response = await model.generateContent([
        Content.text(
          'دیالوگ زیر را به فارسی روان و مناسب دوبله بازنویسی کن و فقط متن فارسی بده:\n$source',
        ),
      ]).timeout(const Duration(seconds: 6));

      final txt = response.text?.trim();
      if (txt != null && txt.isNotEmpty) {
        textToDisplay = txt;
      }
    } catch (_) {}

    bool spoke = false;
    try {
      await _setupTts();
      await _tts.stop();
      if (_hasPersianLocalVoice) {
        await _tts.speak(textToDisplay);
        spoke = true;
      } else {
        await _tts.speak('Persian dialogue ready');
        spoke = true;
      }
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _hasPersianLocalVoice && spoke
                ? 'در حال پخش صدای فارسی: $textToDisplay'
                : 'بسته صدای فارسی در تنظیمات گوشی فعال نیست؛ متن دوبله آماده است.',
          ),
        ),
      );
    }
  }

  Future<String> _generateNewPersianDialogue(Map movie) async {
    final title = (movie['title'] ?? 'این اثر').toString();
    final genre = (movie['genre'] ?? movie['category'] ?? '').toString();
    try {
      final model = GenerativeModel(
        model: 'gemini-2.0-flash',
        apiKey: geminiApiKey,
      );
      final res = await model.generateContent([
        Content.text(
          'یک دیالوگ کوتاه، سینمایی و مناسب دوبله فارسی برای فیلم یا سریال "$title" با ژانر "$genre" بنویس. قالب دقیقاً به شکل "شخصیت: دیالوگ" و فقط یک خط باشد.',
        ),
      ]).timeout(const Duration(seconds: 7));

      final txt = res.text?.trim();
      if (txt != null && txt.isNotEmpty) {
        return txt.split('\n').first.trim();
      }
    } catch (_) {}

    return 'شخصیت اصلی ($title): در این لحظه همه چیز تغییر می‌کند و تصمیم نهایی باید گرفته شود.';
  }

  String _offlineAiSuggestion(String query) {
    final q = query.toLowerCase();
    if (q.contains('dexter') || q.contains('جنایی') || q.contains('معمایی')) {
      return 'پیشنهادهای مشابه Dexter:\n'
          '1. Sherlock — معمایی و کارآگاهی.\n'
          '2. The Dark Knight — اکشن و جنایی.\n'
          '3. Breaking Bad — درام و جنایی.';
    }
    if (q.contains('arrow') || q.contains('اکشن') || q.contains('جان ویک')) {
      return 'پیشنهادهای مشابه اکشن:\n'
          '1. The Dark Knight — اکشن و جنایی.\n'
          '2. John Wick — اکشن و مهیج.\n'
          '3. Tears of Steel — علمی‌تخیلی و اکشن.';
    }
    return 'پیشنهاد فیلم و سریال:\n'
        '1. Big Buck Bunny — انیمیشن متن‌باز آماده پخش.\n'
        '2. Sintel — فانتزی متن‌باز آماده پخش.\n'
        '3. Interstellar — علمی‌تخیلی و درام.';
  }

  Future<void> _openSavedFilesSheet() async {
    final dir = await getApplicationDocumentsDirectory();
    List entries = dir.listSync().whereType<File>().toList();

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF17171F),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'فایل‌های دوبله، ویدیو و پوستر (${entries.length})',
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  if (entries.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'هنوز فایلی ذخیره نشده است. روی آیکون ذخیره هر فیلم یا سریال بزنید.',
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 320),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final file = entries[index] as File;
                          final name = file.path.split('/').last;
                          final isImage = name.endsWith('.png') || name.endsWith('.jpg');
                          final isVideo = name.endsWith('.mp4') || name.endsWith('.mkv') || name.endsWith('.webm');
                          return Card(
                            color: const Color(0xFF21212D),
                            child: ListTile(
                              leading: isImage
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Image.file(
                                        file,
                                        width: 42,
                                        height: 58,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : Icon(isVideo ? Icons.movie : Icons.description),
                              title: Text(name),
                              subtitle: Text(
                                file.path,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  try {
                                    await file.delete();
                                    entries = dir.listSync().whereType<File>().toList();
                                    setModalState(() {});
                                  } catch (_) {}
                                },
                              ),
                              onTap: () async {
                                if (isVideo) {
                                  Navigator.pop(ctx);
                                  await _openPlayerSheet({
                                    'title': name,
                                    'category': 'فیلم',
                                    'genre': 'فایل ویدیویی محلی',
                                    'overview': 'پخش فایل ویدیویی ذخیره‌شده از حافظه برنامه.',
                                    'video_url': file.path,
                                    'is_local': true,
                                    'dialogues': ['پخش فایل محلی: $name'],
                                  });
                                  return;
                                }
                                if (isImage) {
                                  if (!ctx.mounted) return;
                                  showDialog(
                                    context: ctx,
                                    builder: (_) => AlertDialog(
                                      title: Text(name),
                                      content: Image.file(file),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('بستن'),
                                        ),
                                      ],
                                    ),
                                  );
                                  return;
                                }
                                if (!name.endsWith('.txt')) return;
                                final txt = await file.readAsString();
                                if (!ctx.mounted) return;
                                showDialog(
                                  context: ctx,
                                  builder: (_) => AlertDialog(
                                    title: Text(name),
                                    content: SingleChildScrollView(
                                      child: SelectableText(
                                        txt,
                                        textDirection: TextDirection.rtl,
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => _copyPersianText(txt),
                                        child: const Text('کپی متن'),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('بستن'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openAiSmartPicker() async {
    final controller = TextEditingController();
    String resultText = '';
    bool loading = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF17171F),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> generatePick() async {
              final q = controller.text.trim();
              if (q.isEmpty) return;
              setModalState(() {
                loading = true;
                resultText = '';
              });
              try {
                final model = GenerativeModel(
                  model: 'gemini-2.0-flash',
                  apiKey: geminiApiKey,
                );
                final res = await model.generateContent([
                  Content.text(
                    'کاربر به دنبال فیلم یا سریال با این درخواست است: "$q". سه گزینه مناسب با توضیح کوتاه و جذاب به فارسی پیشنهاد بده.',
                  ),
                ]).timeout(const Duration(seconds: 7));
                setModalState(() {
                  resultText = res.text ?? _offlineAiSuggestion(q);
                  loading = false;
                });
              } catch (_) {
                setModalState(() {
                  resultText = _offlineAiSuggestion(q);
                  loading = false;
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'انتخاب هوشمند فیلم و سریال با AI',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
                    textDirection: TextDirection.rtl,
                    decoration: const InputDecoration(
                      hintText: 'مثلاً: dexter یا سریال جنایی...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: loading ? null : generatePick,
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(loading ? 'در حال بررسی...' : 'پیشنهاد بده'),
                  ),
                  const SizedBox(height: 12),
                  if (resultText.isNotEmpty)
                    Flexible(
                      child: SingleChildScrollView(
                        child: SelectableText(
                          resultText,
                          textDirection: TextDirection.rtl,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openPlayerSheet(Map movie) async {
    final title = (movie['title'] ?? 'پخش ویدیو').toString();
    final genre = (movie['genre'] ?? movie['category'] ?? '').toString();
    final overview = (movie['overview'] ?? '').toString();
    String currentUrl = (movie['video_url'] ?? '').toString().trim();
    bool isLocalFile = movie['is_local'] == true;

    if (movie['dialogues'] is! List) {
      movie['dialogues'] = [];
    }
    final List dialogues = movie['dialogues'] as List;
    final urlController = TextEditingController(text: currentUrl);

    bool generatingDialogue = false;
    bool playerLoading = false;
    String playerError = '';
    VideoPlayerController? controller;

    Future<void> initVideoSource(String source, bool local, StateSetter setModalState) async {
      final clean = source.trim();
      if (clean.isEmpty) {
        setModalState(() {
          playerError = '';
        });
        return;
      }

      setModalState(() {
        playerLoading = true;
        playerError = '';
      });

      try {
        await controller?.dispose();
        final nextController = local || !clean.startsWith('http')
            ? VideoPlayerController.file(File(clean))
            : VideoPlayerController.networkUrl(Uri.parse(clean));
        controller = nextController;
        await nextController.initialize().timeout(const Duration(seconds: 12));
        await nextController.play();
        setModalState(() {
          playerLoading = false;
          playerError = '';
        });
      } catch (_) {
        setModalState(() {
          playerLoading = false;
          playerError = 'امکان پخش این لینک یا فایل ویدیویی در شبکه فعلی وجود نداشت.';
        });
      }
    }

    if (currentUrl.isNotEmpty) {
      try {
        controller = isLocalFile || !currentUrl.startsWith('http')
            ? VideoPlayerController.file(File(currentUrl))
            : VideoPlayerController.networkUrl(Uri.parse(currentUrl));
        await controller.initialize().timeout(const Duration(seconds: 10));
        await controller.play();
      } catch (_) {
        playerError = 'امکان پخش لینک پیش‌فرض در شبکه فعلی وجود نداشت.';
      }
    }

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14141B),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final isInit = controller?.value.isInitialized == true;
            final isPlaying = controller?.value.isPlaying == true;

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (genre.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        genre,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Color(0xFFFFB703), fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Container(
                      height: 175,
                      color: Colors.black,
                      child: playerLoading
                          ? const Center(child: CircularProgressIndicator())
                          : (isInit
                              ? AspectRatio(
                                  aspectRatio: controller!.value.aspectRatio,
                                  child: VideoPlayer(controller),
                                )
                              : _buildPosterWidget(movie)),
                    ),
                    if (playerError.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        playerError,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextField(
                      controller: urlController,
                      decoration: const InputDecoration(
                        hintText: 'آدرس مستقیم .mp4 یا مسیر فایل ویدیویی روی گوشی...',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        currentUrl = urlController.text.trim();
                        isLocalFile = currentUrl.isNotEmpty && !currentUrl.startsWith('http');
                        movie['video_url'] = currentUrl;
                        movie['is_local'] = isLocalFile;
                        await initVideoSource(currentUrl, isLocalFile, setModalState);
                      },
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text('اعمال و پخش لینک / فایل'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      overview,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceEvenly,
                      children: [
                        if (isInit)
                          ElevatedButton.icon(
                            onPressed: () async {
                              if (isPlaying) {
                                await controller!.pause();
                              } else {
                                await controller!.play();
                              }
                              setModalState(() {});
                            },
                            icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                            label: Text(isPlaying ? 'توقف ویدیو' : 'پخش ویدیو'),
                          ),
                        ElevatedButton.icon(
                          onPressed: generatingDialogue
                              ? null
                              : () async {
                                  setModalState(() => generatingDialogue = true);
                                  final newLine = await _generateNewPersianDialogue(movie);
                                  dialogues.insert(0, newLine);
                                  setModalState(() => generatingDialogue = false);
                                },
                          icon: const Icon(Icons.auto_awesome),
                          label: Text(
                            generatingDialogue ? 'در حال ساخت...' : 'دیالوگ جدید با AI',
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _copyPersianText(dialogues.join('\n')),
                          icon: const Icon(Icons.copy),
                          label: const Text('کپی دیالوگ‌ها'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'متن دیالوگ‌های دوبله فارسی:',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 180),
                      child: ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: dialogues.length,
                        itemBuilder: (context, idx) {
                          final line = dialogues[idx].toString();
                          return Card(
                            color: const Color(0xFF20202B),
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              dense: true,
                              title: SelectableText(
                                line,
                                textDirection: TextDirection.rtl,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.volume_up),
                                    onPressed: () => _speakLine(line),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.copy),
                                    onPressed: () => _copyPersianText(line),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    urlController.dispose();
    try {
      await _tts.stop();
    } catch (_) {}
    await controller?.dispose();
  }

  Future<void> _downloadOrSaveScript(Map movie) async {
    final safeTitle = (movie['title'] ?? 'media')
        .toString()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    final videoUrl = (movie['video_url'] ?? '').toString().trim();

    try {
      final dir = await getApplicationDocumentsDirectory();
      await _savePosterPng(movie, safeTitle, dir);

      if (videoUrl.startsWith('http')) {
        final path = '${dir.path}/$safeTitle.mp4';
        await Dio().download(videoUrl, path);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('ویدیو و پوستر ذخیره شدند: $path')),
          );
        }
        return;
      }

      final dialogues = (movie['dialogues'] is List) ? (movie['dialogues'] as List) : [];
      final content =
          'عنوان: ${movie['title']}\nژانر: ${movie['genre'] ?? movie['category'] ?? ''}\n\nخلاصه: ${movie['overview']}\n\nدیالوگ‌های دوبله فارسی:\n${dialogues.join('\n')}';
      final txtPath = '${dir.path}/${safeTitle}_dub.txt';
      final file = File(txtPath);
      await file.writeAsString(content);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('متن دوبله و پوستر ذخیره شدند: $txtPath')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خطا در ذخیره فایل در حافظه برنامه')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _movies.where((item) {
      final title = (item['title'] ?? '').toString();
      final lowerTitle = title.toLowerCase();
      final cat = (item['category'] ?? 'همه').toString();
      final matchesCategory = _selectedCategory == 'همه'
          ? true
          : (_selectedCategory == 'علاقه‌مندی‌ها'
              ? _favorites.contains(title)
              : cat == _selectedCategory);
      final matchesQuery = query.isEmpty || lowerTitle.contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('سینمای دوبله AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.video_library),
            tooltip: 'فیلم‌های رایگان آرشیو',
            onPressed: _loadArchiveMovies,
          ),
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: 'فایل‌های ذخیره‌شده',
            onPressed: _openSavedFilesSheet,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMovies,
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: _openAiSmartPicker,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'جستجوی فیلم یا سریال...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFF1A1A22),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: ['همه', 'فیلم', 'سریال', 'علاقه‌مندی‌ها'].map((cat) {
                final selected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.58,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final movie = filtered[index];
                      final title = (movie['title'] ?? 'بدون عنوان').toString();
                      final genre = (movie['genre'] ?? movie['category'] ?? '').toString();
                      final isFav = _favorites.contains(title);

                      return Card(
                        color: const Color(0xFF181820),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openPlayerSheet(movie),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _buildPosterWidget(movie)),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    if (genre.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        genre,
                                        textDirection: TextDirection.rtl,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            isFav ? Icons.favorite : Icons.favorite_border,
                                            size: 20,
                                            color: isFav ? const Color(0xFFE50914) : null,
                                          ),
                                          tooltip: 'علاقه‌مندی',
                                          onPressed: () => _toggleFavorite(title),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.download, size: 20),
                                          tooltip: 'ذخیره دوبله و پوستر',
                                          onPressed: () => _downloadOrSaveScript(movie),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
