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
  // کلیدهای API رایگان خود را اینجا قرار دهید
  
    final String tmdbApiKey = "73b6e792b12c9e8d83a7305843821eb9";
    final String geminiApiKey = "AQ.Ab8RN6JMmv_6F7ue5hAVlks7c9irWB3MXCA0TJBsCXxQ5bf3EQ";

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
    await flutterTts.setLanguage("fa-IR");
    await flutterTts.setSpeechRate(0.55);
  }

  Future<void> fetchTrendingMovies() async {
    try {
      final response = await http.get(Uri.parse(
          'https://api.themoviedb.org/3/trending/movie/week?api_key=$tmdbApiKey&language=fa-IR'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          movies = data['results'];
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  // قابلیت دوبله صوتی متن/زیرنویس به فارسی
  Future<void> speakPersianDub(String text) async {
    await flutterTts.speak(text);
  }

  // دانلود فایل ویدیویی در حافظه گوشی
  Future<void> downloadMovie(String url, String fileName) async {
    try {
      final dir = await getExternalStorageDirectory();
      final savePath = '${dir!.path}/$fileName.mp4';
      await Dio().download(url, savePath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('دانلود کامل شد: $savePath')),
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

  // دستیار هوش مصنوعی پیشنهاد فیلم
  void openAIAssistant() {
    TextEditingController promptController = TextEditingController();
    String aiResponse = "سلام! چه ژانر یا حال‌و‌هوایی دوست داری تا فیلم پیشنهاد بدم؟";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16, right: 16, top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("دستیار سینمایی هوش مصنوعی", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(aiResponse, textDirection: TextDirection.rtl),
              const SizedBox(height: 12),
              TextField(
                controller: promptController,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(
                  hintText: "مثلاً: یک فیلم علمی تخیلی شبیه اینتراستلار...",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () async {
                  setModalState(() => aiResponse = "در حال فکر کردن...");
                  final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: geminiApiKey);
                  final response = await model.generateContent([
                    Content.text("به فارسی چند فیلم پیشنهاد بده بر اساس این درخواست: ${promptController.text}")
                  ]);
                  setModalState(() => aiResponse = response.text ?? "پاسخی دریافت نشد.");
                },
                child: const Text("پیشنهاد بده"),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('سینمای هوشمند'),
          actions: [
            IconButton(
              icon: const Icon(Icons.auto_awesome),
              tooltip: 'دستیار هوش مصنوعی',
              onPressed: openAIAssistant,
            )
          ],
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : movies.isEmpty
                ? const Center(child: Text('لطفاً کلید API را در کد وارد کنید'))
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
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            // تست دوبله صوتی خلاصه داستان به فارسی
                            speakPersianDub(movie['overview'] ?? 'توضیحی موجود نیست');
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: movie['poster_path'] != null
                                    ? Image.network(
                                        'https://image.tmdb.org/t/p/w500${movie['poster_path']}',
                                        fit: BoxFit.cover,
                                      )
                                    : const Icon(Icons.movie, size: 50),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  movie['title'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
