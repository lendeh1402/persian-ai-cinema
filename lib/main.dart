import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const PersianAICinemaApp());
}

class PersianAICinemaApp extends StatelessWidget {
  const PersianAICinemaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'سینمای هوشمند فارسی',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.deepPurple,
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // کلیدهای API شما
  final String tmdbApiKey = '73b6e792b12c9e8d83a7305843821eb9';
  final String geminiApiKey = 'AQ.Ab8RN6JMmv_6F7ue5hAVlks7c9irWB3MXCA0TJBsCXxQ5bf3EQ';

  List movies = [];
  bool isLoading = true;
  final FlutterTts flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    initTts();
    fetchTrendingMovies();
  }

  Future<void> initTts() async {
    await flutterTts.setLanguage('fa-IR');
    await flutterTts.setSpeechRate(0.55);
  }

  Future<void> fetchTrendingMovies() async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://api.themoviedb.org/3/trending/movie/week?api_key=$tmdbApiKey&language=fa-IR',
        ),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          movies = data['results'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> openAiAssistantDialog() async {
    final TextEditingController promptController = TextEditingController();
    String aiResponse = '';
    bool isSending = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> askGemini() async {
              final prompt = promptController.text.trim();
              if (prompt.isEmpty) return;
              setModalState(() {
                isSending = true;
                aiResponse = '';
              });
              try {
                final model = GenerativeModel(
                  model: 'gemini-2.0-flash',
                  apiKey: geminiApiKey,
                );
                final res = await model.generateContent([
                  Content.text(
                    'به عنوان دستیار فیلم و سریال به زبان فارسی پاسخ بده: $prompt',
                  ),
                ]);
                setModalState(() {
                  aiResponse = res.text ?? 'پاسخی دریافت نشد.';
                  isSending = false;
                });
              } catch (e) {
                setModalState(() {
                  aiResponse = 'خطا در ارتباط با هوش مصنوعی: $e';
                  isSending = false;
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'پیشنهاد هوشمند فیلم با Gemini',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: promptController,
                    decoration: const InputDecoration(
                      hintText: 'مثلاً یک فیلم رازآلود یا کمدی پیشنهاد بده...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: isSending ? null : askGemini,
                    child: Text(isSending ? 'در حال دریافت پاسخ...' : 'دریافت پیشنهاد'),
                  ),
                  const SizedBox(height: 12),
                  if (aiResponse.isNotEmpty)
                    Flexible(
                      child: SingleChildScrollView(
                        child: Text(aiResponse),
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

  // خواندن دوبله صوتی متن زیرنویس به فارسی
  Future<void> speakPersianDub(String text) async {
    await flutterTts.speak(text);
  }

  // دانلود فایل ویدیویی در حافظه گوشی
  Future<void> downloadMovie(String url, String fileName) async {
    try {
      final dir = await getExternalStorageDirectory();
      if (dir == null) return;
      final savePath = '${dir.path}/$fileName.mp4';
      await Dio().download(url, savePath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فایل در مسیر $savePath ذخیره شد')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خطا در دانلود فایل')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سینمای هوشمند'),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: openAiAssistantDialog,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : movies.isEmpty
              ? const Center(
                  child: Text('لیستی دریافت نشد؛ اتصال اینترنت یا VPN را بررسی کنید'),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(10),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: movies.length,
                  itemBuilder: (context, index) {
                    final movie = movies[index];
                    final title = movie['title'] ?? movie['name'] ?? 'بدون عنوان';
                    final posterPath = movie['poster_path'];
                    final overview = movie['overview'] ?? '';

                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: posterPath != null
                                ? Image.network(
                                    'https://image.tmdb.org/t/p/w500$posterPath',
                                    fit: BoxFit.cover,
                                  )
                                : const Center(child: Icon(Icons.movie, size: 48)),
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
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.volume_up, size: 20),
                                      onPressed: () => speakPersianDub(
                                        overview.isNotEmpty ? overview : title,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
