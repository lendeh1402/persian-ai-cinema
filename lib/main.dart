import 'dart:convert';
import 'dart:io';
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

  List _movies = [];
  final Set<String> _favorites = {};
  bool _isLoading = true;
  String _selectedCategory = 'همه';
  bool _hasPersianLocalVoice = false;
  String _activeVoiceLang = 'en-US';

  final List _fallbackMovies = [
    {
      'title': 'Dexter',
      'category': 'سریال',
      'genre': 'جنایی • معمایی',
      'overview': 'کارشناس تحلیل خون پلیس میامی که در زندگی مخفی خود قاتل زنجیره‌ای مجرمان فراری از قانون است.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'دکستر: شب‌ها وقتی شهر می‌خوابد، تاریکی واقعی من بیدار می‌شود.',
        'دکستر: قانون همیشه قاتلان را مجازات نمی‌کند؛ من این کار را می‌کنم.',
        'دبرا: دکستر، بعضی رازها خیلی سنگین‌تر از آنند که پنهان بمانند.',
        'دکستر: من هیچ احساسی ندارم، جز نیاز به کنترل کردن تاریکی درونم.',
        'هری: قانون اول را فراموش نکن؛ هیچ‌وقت گیر نیفت.',
      ],
    },
    {
      'title': 'Sherlock',
      'category': 'سریال',
      'genre': 'معمایی • کارآگاهی',
      'overview': 'شرلوک هلمز و دکتر جان واتسون با هوش و دقت بی‌نظیر، پیچیده‌ترین پرونده‌های جنایی لندن مدرن را حل می‌کنند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'شرلوک: تو می‌بینی، اما مشاهده نمی‌کنی؛ تفاوت این دو بسیار زیاد است.',
        'واتسون: وقتی غیرممکن‌ها را کنار بگذاری، هرچه بماند حقیقت است.',
        'شرلوک: بازی دوباره شروع شده؛ اطلاعات بده.',
        'موریارتی: من همه چیز را می‌بینم؛ حتی وقتی فکر می‌کنی پنهانی.',
        'شرلوک: کسالت برای ذهن من مثل سم است.',
      ],
    },
    {
      'title': 'The Dark Knight',
      'category': 'فیلم',
      'genre': 'اکشن • جنایی',
      'overview': 'بتمن، جیمز گوردون و هاروی دنت برای مقابله با هرج‌ومرج جوکر در شهر گاتهام وارد نبردی سرنوشت‌ساز می‌شوند.',
      'poster_path': null,
      'video_url': '',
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
      'overview': 'خانواده شلبی در بیرمنگام پس از جنگ جهانی اول برای گسترش نفوذ و قدرت خود تلاش می‌کنند.',
      'poster_path': null,
      'video_url': '',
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
      'overview': 'الیور کوئین پس از پنج سال بقا در جزیره‌ای دورافتاده، به استار سیتی بازمی‌گردد تا با کمان و مهارت‌های رزمی عدالت را اجرا کند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'الیور: پنج سال در جهنم زنده ماندم تا امروز برگردم.',
        'الیور: این شهر در تاریکی فرو رفته و کسی باید جلوی آن را بگیرد.',
        'دیگل: پس آماده باش؛ ما از امشب شروع می‌کنیم.',
        'فلیسیتی: اگر سیستم امنیت را دور بزنم، فقط چند ثانیه وقت داریم.',
        'الیور: تو نام این افراد را در دفترچه پدرم دیده‌ای.',
      ],
    },
    {
      'title': 'Inception',
      'category': 'فیلم',
      'genre': 'علمی‌تخیلی • مهیج',
      'overview': 'دزدی ماهر که با نفوذ به لایه‌های عمیق رویا اسرار را می‌رباید، ماموریتی غیرممکن برای کاشت یک ایده قبول می‌کند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'کاب: یک ایده مثل ویروس است؛ مقاوم، مسری و بسیار دشوار برای ریشه‌کن شدن در ذهن.',
        'آریادنه: اگر رویا فرو بریزد چه اتفاقی می‌افتد؟',
        'کاب: ذهن قربانی به شدت واکنش نشان می‌دهد.',
        'آرتور: در رویا هیچ‌وقت کلیدی را فراموش نکن؛ ممکن است نجاتت دهد.',
        'کاب: حقیقت در لایه سوم پنهان است.',
      ],
    },
    {
      'title': 'Breaking Bad',
      'category': 'سریال',
      'genre': 'درام • جنایی',
      'overview': 'معلم شیمی پس از تشخیص بیماری، برای تامین آینده خانواده‌اش وارد دنیای پرخطر تولید مواد می‌شود.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'والتر: من در خطر نیستم اسکایلر؛ من کسی هستم که در را می‌زند.',
        'جسی: یعنی ما الان دقیقاً داریم چیکار می‌کنیم؟',
        'والتر: داریم قوانین بازی را عوض می‌کنیم.',
        'والتر: شیمی یعنی تغییر؛ واکنش‌ها همیشه نتیجه دارند.',
        'جسی: این کار اصلاً ساده و بی‌خطر نیست آقای وایت.',
      ],
    },
    {
      'title': 'Squid Game',
      'category': 'سریال',
      'genre': 'بقا • مهیج',
      'overview': 'صدها فرد بدهکار برای برنده شدن جایزه بزرگ وارد بازی‌های مرگبار و نوستالژیک کودکان می‌شوند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'مجری: بازی اول شروع شد؛ فقط کافی است در لحظه مناسب حرکت نکنید.',
        'گی‌هون: ما که فقط برای یک بازی ساده آمده بودیم!',
        'بازیکن: هیچ راه برگشتی وجود ندارد.',
        'سانگ‌وو: برای زنده ماندن اینجا باید تصمیم سخت بگیری.',
        'مجری: قوانین بازی برای همه یکسان است.',
      ],
    },
    {
      'title': 'Interstellar',
      'category': 'فیلم',
      'genre': 'علمی‌تخیلی • درام',
      'overview': 'گروهی از فضانوردان برای یافتن سیاره‌ای قابل سکونت و نجات بشر وارد کرم‌چاله‌ای فضایی می‌شوند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'کوپر: ما همیشه جایگاه خودمان را در ستاره‌ها فراموش کرده‌ایم.',
        'برند: عشق تنها چیزی است که می‌تواند زمان و فضا را درنوردد.',
        'کوپر: هر ثانیه اینجا، سال‌ها در زمین می‌گذرد.',
        'تارس: میزان صداقت را روی هفتاد درصد تنظیم می‌کنم.',
        'کوپر: ما برای بقا به اینجا نیامده‌ایم، برای نجات آینده آمده‌ایم.',
      ],
    },
    {
      'title': 'Daredevil',
      'category': 'سریال',
      'genre': 'اکشن • جنایی',
      'overview': 'وکیل نابینای روزها و مبارز نقاب‌دار شب‌ها، در محله هلز کیچن با جرم و فساد می‌جنگد.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'مت: من قاضی نیستم، اما در این شهر کسی نباید از قانون فرار کند.',
        'فوگی: تو واقعاً فکر می‌کنی با این ضربه‌ها همه چیز درست می‌شود؟',
        'مت: اگر من نایستم، هیچ‌کس نمی‌ایستد.',
        'کاورن: هلز کیچن هنوز امید دارد تا وقتی تو ایستاده‌ای.',
        'مت: صدای شهر برای من همیشه واضح‌تر از چشم‌هاست.',
      ],
    },
    {
      'title': 'Mr. Robot',
      'category': 'سریال',
      'genre': 'مهیج • سایبری',
      'overview': 'مهندس امنیت سایبری که در روز کارمند امنیتی است و شب‌ها به عنوان هکر زیرزمینی علیه شرکت‌های بزرگ می‌جنگد.',
      'poster_path': null,
      'video_url': '',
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
      'overview': 'داستان جی. رابرت اوپنهایمر و نقش او در پروژه منهتن و ساخت نخستین بمب اتمی تاریخ.',
      'poster_path': null,
      'video_url': '',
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
      'overview': 'گرالت از ریویا، شکارچی هیولاهای جهش‌یافته، در دنیایی پر از جادو، سیاست و موجودات خطرناک سرنوشت خود را دنبال می‌کند.',
      'poster_path': null,
      'video_url': '',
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
      'overview': 'پل آتریدیس در کنار چانی و فرمن‌ها برای انتقام و مقابله با خاندان هارکونن در سیاره آراکیس متحد می‌شود.',
      'poster_path': null,
      'video_url': '',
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
      'overview': 'تحول تدریجی جیمی مک‌گیل، وکیل کم‌درآمد و پرانرژی، به سول گودمن در دنیای پرمخاطره جرم و قانون.',
      'poster_path': null,
      'video_url': '',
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
      'overview': 'قاتل حرفه‌ای بازنشسته پس از تعرض به زندگی آرامش، بار دیگر به دنیای زیرزمینی آدمکش‌ها بازمی‌گردد.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'جان: فقط می‌خواستم در آرامش زندگی کنم.',
        'وینستون: قوانین اینجا ساده است؛ تا وقتی که زیر پا گذاشته شوند.',
        'جان: هر کسی که این کار را کرده، بهایش را می‌دهد.',
      ],
    },
    {
      'title': 'Prison Break',
      'category': 'سریال',
      'genre': 'مهیج • درام',
      'overview': 'مهندس سازه‌ای با نقشه‌ای دقیق وارد زندان می‌شود تا برادر بی‌گناهش را پیش از اجرای حکم نجات دهد.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'مایکل: فقط کافی است به نقشه اعتماد کنی و قدم‌به‌قدم جلو بیایی.',
        'لینکلن: زمان ما خیلی کم است؛ باید همین امشب حرکت کنیم.',
        'سیکروز: ما یک تیمیم؛ هیچ‌کس جا نمی‌ماند.',
      ],
    },
    {
      'title': 'Vikings',
      'category': 'سریال',
      'genre': 'تاریخی • ماجراجویی',
      'overview': 'رگنار لاثبروک، کشاورز و جنگجوی بلندپرواز وایکینگ، برای کشف سرزمین‌های ناشناخته به سوی غرب حرکت می‌کند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'رگنار: قدرت همیشه در دستان کسانی است که جرات عبور از مرزها را دارند.',
        'لاگرتا: ما برای احترام جنگ می‌کنیم، نه صرفاً برای غنیمت.',
        'فلوکی: خدایان مسیر ما را در باد و موج می‌نویسند.',
      ],
    },
    {
      'title': 'The Matrix',
      'category': 'فیلم',
      'genre': 'علمی‌تخیلی • اکشن',
      'overview': 'هکری جوان متوجه می‌شود دنیای اطرافش شبیه‌سازی کامپیوتری است و در نبردی علیه ماشین‌ها قرار می‌گیرد.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'مورفئوس: قرص قرمز را انتخاب کنی، تا عمق خرگوش‌دانه پیش می‌روی.',
        'نئو: یعنی هیچ‌کدام از این‌ها واقعی نیست؟',
        'ترینیتی: ذهن تو آن را واقعی می‌کند.',
      ],
    },
    {
      'title': 'Gladiator',
      'category': 'فیلم',
      'genre': 'تاریخی • اکشن',
      'overview': 'ژنرال رومی پس از خیانت امپراتور به بردگی و گلادیاتوری کشیده می‌شود تا انتقام خانواده‌اش را بگیرد.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'ماکسیموس: آنچه در این زندگی می‌کنیم، در ابدیت طنین می‌اندازد.',
        'کومودوس: من می‌خواستم تو مرا دوست بداری، اما تو نخواستی.',
        'ماکسیموس: قدرت و افتخار من فقط به عدالت وفادار است.',
      ],
    },
    {
      'title': 'Dark',
      'category': 'سریال',
      'genre': 'معمایی • علمی‌تخیلی',
      'overview': 'ناپدید شدن کودکان در شهری کوچک، رازهای سفر در زمان و ارتباط پنهان چهار خانواده را فاش می‌کند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'یوناس: آغاز، پایان است و پایان، آغاز.',
        'کلودیا: هر بار که تلاش می‌کنیم گذشته را تغییر دهیم، چرخه تکرار می‌شود.',
        'اولریش: زمان آن‌قدرها هم که فکر می‌کنیم خطی نیست.',
      ],
    },
    {
      'title': 'Fight Club',
      'category': 'فیلم',
      'genre': 'درام • روان‌شناختی',
      'overview': 'مردی بی‌خواب و خسته از زندگی روزمره با آشنایی با فردی کاریزماتیک وارد باشگاهی زیرزمینی و غیرمنتظره می‌شود.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'تایلر: چیزهایی که در مالکیت تو هستند، در نهایت صاحب تو می‌شوند.',
        'راوی: قانون اول باشگاه مبارزه این است که درباره آن حرف نزنی.',
        'تایلر: تا وقتی همه چیز را از دست ندهی، آزاد نیستی.',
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

  Future<void> _loadMovies() async {
    setState(() => _isLoading = true);
    try {
      final res = await http
          .get(
            Uri.parse(
              'https://api.themoviedb.org/3/trending/all/week?api_key=$tmdbApiKey&language=fa-IR',
            ),
          )
          .timeout(const Duration(seconds: 7));

      if (res.statusCode == 200) {
        final decoded = json.decode(res.body);
        final rawList = decoded['results'];
        final parsed = [];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map) {
              final ov = item['overview'];
              final title = item['title'] ?? item['name'] ?? 'بدون عنوان';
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
                'video_url': '',
                'dialogues': [
                  summary,
                  'نسخه دوبله فارسی برای $title آماده خواندن است.',
                  'این سکانس با ترجمه روان فارسی تنظیم شده است.',
                ],
              });
            }
          }
        }

        setState(() {
          _movies = parsed.isNotEmpty ? parsed : _fallbackMovies;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}

    setState(() {
      _movies = _fallbackMovies;
      _isLoading = false;
    });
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
    if (q.contains('dexter') || q.contains('جنایی') || q.contains('معمایی') || q.contains('قاتل')) {
      return 'پیشنهادهای مشابه Dexter و ژانر جنایی/معمایی:\n'
          '1. Sherlock — معمایی و کارآگاهی با تحلیل دقیق صحنه‌های جرم.\n'
          '2. Dark — معمایی و علمی‌تخیلی با گره‌های پیچیده.\n'
          '3. Breaking Bad — درام جنایی و پرتنش با تحول شخصیت.';
    }
    if (q.contains('arrow') || q.contains('اکشن') || q.contains('ابرقهرمان') || q.contains('بتمن') || q.contains('جان ویک')) {
      return 'پیشنهادهای مشابه اکشن و ماجراجویی:\n'
          '1. The Dark Knight — اکشن و جنایی.\n'
          '2. John Wick — اکشن و مهیج.\n'
          '3. Gladiator — تاریخی و اکشن.';
    }
    if (q.contains('سریال') || q.contains('درام') || q.contains('peaky') || q.contains('vikings')) {
      return 'پیشنهاد سریال:\n'
          '1. Peaky Blinders — درام و تاریخی.\n'
          '2. Better Call Saul — درام و حقوقی.\n'
          '3. Vikings — تاریخی و ماجراجویی.';
    }
    return 'پیشنهاد فیلم و سریال:\n'
        '1. Oppenheimer — بیوگرافی و تاریخی.\n'
        '2. Dune: Part Two — علمی‌تخیلی و حماسی.\n'
        '3. The Matrix — علمی‌تخیلی و اکشن.';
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

    try {
      await _tts.stop();
      await _tts.setLanguage(_activeVoiceLang);
      if (_hasPersianLocalVoice) {
        await _tts.speak(textToDisplay);
      }
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _hasPersianLocalVoice
                ? 'در حال پخش: $textToDisplay'
                : 'صدای فارسی در گوشی نیست؛ متن فارسی در صفحه آماده است.',
          ),
        ),
      );
    }
  }

  Future<void> _speakMovieDub(Map item) async {
    final dialogues = item['dialogues'];
    if (dialogues is List && dialogues.isNotEmpty) {
      await _speakLine(dialogues.first.toString());
      return;
    }
    await _speakLine((item['overview'] ?? item['title'] ?? '').toString());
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
                    'فایل‌های دوبله ذخیره‌شده (${entries.length})',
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
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final file = entries[index] as File;
                          final name = file.path.split('/').last;
                          return Card(
                            color: const Color(0xFF21212D),
                            child: ListTile(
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
    final videoUrl = (movie['video_url'] ?? '').toString().trim();
    if (movie['dialogues'] is! List) {
      movie['dialogues'] = [];
    }
    final List dialogues = movie['dialogues'] as List;
    bool generatingDialogue = false;

    VideoPlayerController? controller;
    if (videoUrl.isNotEmpty) {
      controller = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
      try {
        await controller.initialize();
        await controller.play();
      } catch (_) {}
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
              padding: const EdgeInsets.all(16),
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
                    height: 155,
                    color: Colors.black,
                    child: isInit
                        ? AspectRatio(
                            aspectRatio: controller!.value.aspectRatio,
                            child: VideoPlayer(controller),
                          )
                        : const Center(
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: Text(
                                'لینک ویدیوی مستقیم برای این اثر تنظیم نشده است؛ متن دیالوگ‌های دوبله فارسی در پایین آماده است.',
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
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
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: ListView.builder(
                      shrinkWrap: true,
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
                            trailing: IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () => _copyPersianText(line),
                            ),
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
      if (videoUrl.isNotEmpty) {
        final path = '${dir.path}/$safeTitle.mp4';
        await Dio().download(videoUrl, path);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('ویدیو ذخیره شد: $path')),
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
          SnackBar(content: Text('متن دوبله ذخیره شد: $txtPath')),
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
          if (!_hasPersianLocalVoice)
            Container(
              width: double.infinity,
              color: const Color(0xFF231D12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: const Text(
                'حالت متنی فارسی فعال است (صدای فارسی سیستمی روی گوشی نصب نیست؛ متن دوبله و کپی در دسترس است).',
                textDirection: TextDirection.rtl,
                style: TextStyle(fontSize: 11.5, color: Color(0xFFFFD166)),
              ),
            ),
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
                      final poster = movie['poster_path'];
                      final isFav = _favorites.contains(title);

                      return Card(
                        color: const Color(0xFF181820),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openPlayerSheet(movie),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: poster != null
                                    ? Image.network(
                                        'https://image.tmdb.org/t/p/w500$poster',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const Center(
                                          child: Icon(Icons.play_circle_fill, size: 48),
                                        ),
                                      )
                                    : const Center(
                                        child: Icon(Icons.play_circle_fill, size: 48),
                                      ),
                              ),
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
                                          tooltip: 'ذخیره دوبله/رسانه',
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
