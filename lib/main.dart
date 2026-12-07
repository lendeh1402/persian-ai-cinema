import 'dart:convert';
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

  final List _fallbackMovies = [
    {
      'title': 'Arrow',
      'overview': 'الیور کوئین پس از پنج سال بقا در جزیره‌ای دورافتاده، به استار سیتی بازمی‌گردد تا با کمان و مهارت‌های رزمی عدالت را اجرا کند.',
      'poster_path': null,
      'category': 'سریال',
      'dub_script': 'دوبله فارسی: پس از پنج سال زنده ماندن در جزیره، من یک هدف دارم؛ نجات شهرم از فساد و تاریکی.',
      'video_url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
    },
    {
      'title': 'Inception',
      'overview': 'دزدی ماهر که با نفوذ به لایه‌های عمیق رویا اسرار را می‌رباید، ماموریتی غیرممکن برای کاشت یک ایده قبول می‌کند.',
      'poster_path': null,
      'category': 'فیلم',
      'dub_script': 'دوبله فارسی: یک ایده مثل ویروس است؛ مقاوم، مسری و بسیار دشوار برای ریشه‌کن شدن در ذهن.',
      'video_url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
    },
    {
      'title': 'Breaking Bad',
      'overview': 'معلم شیمی پس از تشخیص بیماری، برای تامین آینده خانواده‌اش وارد دنیای پرخطر تولید مواد می‌شود.',
      'poster_path': null,
      'category': 'سریال',
      'dub_script': 'دوبله فارسی: من در خطر نیستم اسکایلر؛ من کسی هستم که در را می‌زند.',
      'video_url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
    },
    {
      'title': 'Squid Game',
      'overview': 'صدها فرد بدهکار برای برنده شدن جایزه بزرگ وارد بازی‌های مرگبار و نوستالژیک کودکان می‌شوند.',
      'poster_path': null,
      'category': 'سریال',
      'dub_script': 'دوبله فارسی: بازی اول شروع شد؛ فقط کافی است در لحظه مناسب حرکت نکنید.',
      'video_url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoy.mp4',
    },
  ];

  @override
  void initState() {
    super.initState();
    _setupTts();
    _loadMovies();
  }

  Future<void> _setupTts() async {
    await _tts.setLanguage('fa-IR');
    await _tts.setSpeechRate(0.52);
    await _tts.setPitch(1.0);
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
              final dubText = (ov is String && ov.isNotEmpty)
                  ? 'دوبله فارسی: $ov'
                  : 'دوبله فارسی آماده پخش برای $title';
              parsed.add({
                'title': title,
                'overview': (ov is String && ov.isNotEmpty)
                    ? ov
                    : 'خلاصه داستان این اثر برای دوبله فارسی آماده است.',
                'poster_path': item['poster_path'],
                'category': item['media_type'] == 'tv' ? 'سریال' : 'فیلم',
                'dub_script': dubText,
                'video_url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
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
    if (q.contains('arrow') || q.contains('اکشن') || q.contains('ابرقهرمان')) {
      return 'پیشنهادهای مشابه Arrow (حالت آفلاین/جایگزین):\n'
          '1. Daredevil — اکشن خیابانی و تاریک با صحنه‌های مبارزه نزدیک.\n'
          '2. The Punisher — درام اکشن پرکشش با محوریت انتقام و عدالت.\n'
          '3. The Flash — علمی‌تخیلی و اکشن سریع با موضوع سفر در زمان.';
    }
    if (q.contains('سریال') || q.contains('درام')) {
      return 'پیشنهاد سریال (حالت آفلاین/جایگزین):\n'
          '1. Breaking Bad — تحول شخصیت و تنش روانی بالا.\n'
          '2. Better Call Saul — پیش‌درآمد خوش‌ساخت با دیالوگ‌های قوی.\n'
          '3. Dark — معمایی و علمی‌تخیلی با روایت دقیق.';
    }
    return 'پیشنهاد فیلم و سریال (حالت آفلاین/جایگزین):\n'
        '1. Inception — علمی‌تخیلی و ذهنی.\n'
        '2. Interstellar — ماجراجویی فضایی و احساسی.\n'
        '3. Arrow — اکشن و سریال ماجراجویانه.';
  }

  Future<void> _speakDubbedScript(Map item) async {
    await _tts.stop();
    final rawScript = (item['dub_script'] ?? item['overview'] ?? item['title'] ?? '').toString();
    try {
      final model = GenerativeModel(
        model: 'gemini-2.0-flash',
        apiKey: geminiApiKey,
      );
      final response = await model.generateContent([
        Content.text(
          'متن زیر را به فارسی روان و مناسب دوبله فیلم/سریال بازنویسی کن و فقط متن فارسی بده:\n$rawScript',
        ),
      ]).timeout(const Duration(seconds: 7));

      final txt = response.text?.trim();
      await _tts.speak((txt != null && txt.isNotEmpty) ? txt : rawScript);
    } catch (_) {
      await _tts.speak(rawScript);
    }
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
                ]).timeout(const Duration(seconds: 8));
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
                      hintText: 'مثلاً: Arrow یا سریال اکشن...',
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
    final dubScript = (movie['dub_script'] ?? movie['overview'] ?? '').toString();
    final videoUrl = (movie['video_url'] ?? '').toString();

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
                  const SizedBox(height: 12),
                  Container(
                    height: 200,
                    color: Colors.black,
                    child: isInit
                        ? AspectRatio(
                            aspectRatio: controller!.value.aspectRatio,
                            child: VideoPlayer(controller),
                          )
                        : const Center(
                            child: Text(
                              'پیش‌نمایش ویدیو در این شبکه در دسترس نیست؛ می‌توانید دوبله صوتی را پخش کنید.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF20202B),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(dubScript),
                  ),
                  const SizedBox(height: 12),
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
                        onPressed: () => _speakDubbedScript(movie),
                        icon: const Icon(Icons.record_voice_over),
                        label: const Text('پخش دوبله فارسی'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );

    await _tts.stop();
    await controller?.dispose();
  }

  Future<void> _downloadSampleClip(String fileName) async {
    try {
      final dir = await getExternalStorageDirectory();
      if (dir == null) return;
      final path = '${dir.path}/$fileName.mp4';
      await Dio().download(
        'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
        path,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ذخیره شد: $path')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('امکان دانلود در این شبکه فراهم نشد')),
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
                                          onPressed: () => _speakDubbedScript(movie),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.download, size: 20),
                                          tooltip: 'دانلود',
                                          onPressed: () => _downloadSampleClip(
                                            title.toString().replaceAll(' ', '_'),
                                          ),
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
