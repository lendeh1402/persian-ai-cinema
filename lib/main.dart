import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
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
  bool _isLoading = true;
  String _selectedCategory = 'همه';
  String _activeTtsLang = 'en-US';
  bool _hasPersianVoice = false;

  final List _fallbackMovies = [
    {
      'title': 'Dexter',
      'category': 'سریال',
      'overview': 'کارشناس تحلیل خون پلیس میامی که در زندگی مخفی خود قاتل زنجیره‌ای مجرمان فراری از قانون است.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'دکستر: شب‌ها وقتی شهر می‌خوابد، تاریکی واقعی من بیدار می‌شود.',
        'دکستر: قانون همیشه قاتلان را مجازات نمی‌کند؛ من این کار را می‌کنم.',
        'دبرا: دکستر، بعضی رازها خیلی سنگین‌تر از آنند که پنهان بمانند.',
      ],
    },
    {
      'title': 'Sherlock',
      'category': 'سریال',
      'overview': 'شرلوک هلمز و دکتر جان واتسون با هوش و دقت بی‌نظیر، پیچیده‌ترین پرونده‌های جنایی لندن مدرن را حل می‌کنند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'شرلوک: تو می‌بینی، اما مشاهده نمی‌کنی؛ تفاوت این دو بسیار زیاد است.',
        'واتسون: وقتی غیرممکن‌ها را کنار بگذاری، هرچه بماند حقیقت است.',
        'شرلوک: بازی دوباره شروع شده؛ اطلاعات بده.',
      ],
    },
    {
      'title': 'Arrow',
      'category': 'سریال',
      'overview': 'الیور کوئین پس از پنج سال بقا در جزیره‌ای دورافتاده، به استار سیتی بازمی‌گردد تا با کمان و مهارت‌های رزمی عدالت را اجرا کند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'الیور: پنج سال در جهنم زنده ماندم تا امروز برگردم.',
        'الیور: این شهر در تاریکی فرو رفته و کسی باید جلوی آن را بگیرد.',
        'دیگل: پس آماده باش؛ ما از امشب شروع می‌کنیم.',
      ],
    },
    {
      'title': 'Inception',
      'category': 'فیلم',
      'overview': 'دزدی ماهر که با نفوذ به لایه‌های عمیق رویا اسرار را می‌رباید، ماموریتی غیرممکن برای کاشت یک ایده قبول می‌کند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'کاب: یک ایده مثل ویروس است؛ مقاوم، مسری و بسیار دشوار برای ریشه‌کن شدن در ذهن.',
        'آریادنه: اگر رویا فرو بریزد چه اتفاقی می‌افتد؟',
        'کاب: ذهن قربانی به شدت واکنش نشان می‌دهد.',
      ],
    },
    {
      'title': 'Breaking Bad',
      'category': 'سریال',
      'overview': 'معلم شیمی پس از تشخیص بیماری، برای تامین آینده خانواده‌اش وارد دنیای پرخطر تولید مواد می‌شود.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'والتر: من در خطر نیستم اسکایلر؛ من کسی هستم که در را می‌زند.',
        'جسی: یعنی ما الان دقیقاً داریم چیکار می‌کنیم؟',
        'والتر: داریم قوانین بازی را عوض می‌کنیم.',
      ],
    },
    {
      'title': 'Squid Game',
      'category': 'سریال',
      'overview': 'صدها فرد بدهکار برای برنده شدن جایزه بزرگ وارد بازی‌های مرگبار و نوستالژیک کودکان می‌شوند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'مجری: بازی اول شروع شد؛ فقط کافی است در لحظه مناسب حرکت نکنید.',
        'گی‌هون: ما که فقط برای یک بازی ساده آمده بودیم!',
        'بازیکن: هیچ راه برگشتی وجود ندارد.',
      ],
    },
    {
      'title': 'Interstellar',
      'category': 'فیلم',
      'overview': 'گروهی از فضانوردان برای یافتن سیاره‌ای قابل سکونت و نجات بشر وارد کرم‌چاله‌ای فضایی می‌شوند.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'کوپر: ما همیشه جایگاه خودمان را در ستاره‌ها فراموش کرده‌ایم.',
        'برند: عشق تنها چیزی است که می‌تواند زمان و فضا را درنوردد.',
        'کوپر: هر ثانیه اینجا، سال‌ها در زمین می‌گذرد.',
      ],
    },
    {
      'title': 'Daredevil',
      'category': 'سریال',
      'overview': 'وکیل نابینای روزها و مبارز نقاب‌دار شب‌ها، در محله هلز کیچن با جرم و فساد می‌جنگد.',
      'poster_path': null,
      'video_url': '',
      'dialogues': [
        'مت: من قاضی نیستم، اما در این شهر کسی نباید از قانون فرار کند.',
        'فوگی: تو واقعاً فکر می‌کنی با این ضربه‌ها همه چیز درست می‌شود؟',
        'مت: اگر من نایستم، هیچ‌کس نمی‌ایستد.',
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _setupTts();
    _loadMovies();
  }

  Future<void> _setupTts() async {
    try {
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);

      final langs = await _tts.getLanguages;
      if (langs is List && langs.isNotEmpty) {
        final hasFa = langs.any((l) => l.toString().toLowerCase().startsWith('fa'));
        if (hasFa) {
          _hasPersianVoice = true;
          _activeTtsLang = 'fa-IR';
        } else {
          _hasPersianVoice = false;
          final hasEn = langs.any((l) => l.toString().toLowerCase().startsWith('en'));
          _activeTtsLang = hasEn ? 'en-US' : langs.first.toString();
        }
        await _tts.setLanguage(_activeTtsLang);
      } else {
        _hasPersianVoice = false;
        _activeTtsLang = 'en-US';
        await _tts.setLanguage(_activeTtsLang);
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
              parsed.add({
                'title': title,
                'overview': summary,
                'poster_path': item['poster_path'],
                'category': item['media_type'] == 'tv' ? 'سریال' : 'فیلم',
                'video_url': '',
                'dialogues': [
                  summary,
                  'نسخه دوبله فارسی برای $title آماده شنیدن است.',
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

  String _offlineAiSuggestion(String query) {
    final q = query.toLowerCase();
    if (q.contains('dexter') || q.contains('جنایی') || q.contains('معمایی') || q.contains('قاتل')) {
      return 'پیشنهادهای مشابه Dexter و ژانر جنایی/معمایی:\n'
          '1. Sherlock — معمایی و کارآگاهی با تحلیل دقیق صحنه‌های جرم.\n'
          '2. Breaking Bad — درام جنایی و پرتنش با تحول شخصیت.\n'
          '3. Daredevil — فضای تاریک و مبارزه با جرم.';
    }
    if (q.contains('arrow') || q.contains('اکشن') || q.contains('ابرقهرمان')) {
      return 'پیشنهادهای مشابه Arrow:\n'
          '1. Daredevil — اکشن خیابانی و تاریک با مبارزات نزدیک.\n'
          '2. Interstellar — ماجراجویی پرهیجان و پرکشش.\n'
          '3. Breaking Bad — درام پرتنش و نفس‌گیر.';
    }
    if (q.contains('سریال') || q.contains('درام')) {
      return 'پیشنهاد سریال:\n'
          '1. Dexter — جنایی و روان‌شناختی.\n'
          '2. Sherlock — معمایی و کارآگاهی.\n'
          '3. Breaking Bad — درام و هیجان.';
    }
    return 'پیشنهاد فیلم و سریال:\n'
        '1. Dexter — جنایی و معمایی.\n'
        '2. Inception — علمی‌تخیلی و ذهنی.\n'
        '3. Sherlock — کارآگاهی و هوشمند.';
  }

  Future<void> _speakLine(String rawLine) async {
    final cleanLine = rawLine.contains('：')
        ? rawLine.split('：').sublist(1).join('：').trim()
        : (rawLine.contains(':')
            ? rawLine.split(':').sublist(1).join(':').trim()
            : rawLine.trim());
    final source = cleanLine.isNotEmpty ? cleanLine : rawLine.trim();
    if (source.isEmpty) return;

    String textToSpeak = source;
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
        textToSpeak = txt;
      }
    } catch (_) {}

    try {
      await _tts.stop();
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(0.48);
      await _tts.setLanguage(_activeTtsLang);
      await _tts.speak(textToSpeak);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _hasPersianVoice
                  ? 'در حال پخش دوبله: $textToSpeak'
                  : 'زبان فارسی در گوشی نیست؛ متن دوبله نمایش داده شد.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('متن دوبله در صفحه نمایش داده شده است.')),
        );
      }
    }
  }

  Future<void> _speakMovieDub(Map item) async {
    final dialogues = item['dialogues'];
    if (dialogues is List && dialogues.isNotEmpty) {
      await _speakLine(dialogues.join(' . '));
      return;
    }
    await _speakLine((item['overview'] ?? item['title'] ?? '').toString());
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
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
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
                        child: SelectableText(resultText),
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
    final overview = (movie['overview'] ?? '').toString();
    final videoUrl = (movie['video_url'] ?? '').toString().trim();
    final dialogues = (movie['dialogues'] is List) ? (movie['dialogues'] as List) : [];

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
                  const SizedBox(height: 10),
                  Container(
                    height: 170,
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
                                'ویدیویی برای این اثر ثبت نشده است؛ متن دیالوگ‌های دوبله فارسی در پایین آماده است.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Text(overview, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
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
                        onPressed: () => _speakMovieDub(movie),
                        icon: const Icon(Icons.record_voice_over),
                        label: const Text('پخش کل دوبله'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'متن دیالوگ‌های دوبله فارسی:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 190),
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
                            title: SelectableText(line),
                            trailing: IconButton(
                              icon: const Icon(Icons.volume_up),
                              onPressed: () => _speakLine(line),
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
      final content = 'عنوان: ${movie['title']}\n\nخلاصه: ${movie['overview']}\n\nدیالوگ‌های دوبله فارسی:\n${dialogues.join('\n')}';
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
      final title = (item['title'] ?? '').toString().toLowerCase();
      final cat = (item['category'] ?? 'همه').toString();
      final matchesCategory = _selectedCategory == 'همه' || cat == _selectedCategory;
      final matchesQuery = query.isEmpty || title.contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('سینمای دوبله AI'),
        actions: [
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
              children: ['همه', 'فیلم', 'سریال'].map((cat) {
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
                      childAspectRatio: 0.62,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final movie = filtered[index];
                      final title = movie['title'] ?? 'بدون عنوان';
                      final poster = movie['poster_path'];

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
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.record_voice_over, size: 20),
                                          tooltip: 'دوبله فارسی',
                                          onPressed: () => _speakMovieDub(movie),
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
