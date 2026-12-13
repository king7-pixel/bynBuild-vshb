// ignore_for_file: deprecated_member_use
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const BasharApp());

class BasharApp extends StatelessWidget {
  const BasharApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'BASHAR Downloader',
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff6759e8), brightness: Brightness.dark), useMaterial3: true, scaffoldBackgroundColor: const Color(0xff10111a)),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final controller = TextEditingController();
  bool busy = false;
  double progress = 0;
  String status = 'اختر المنصة ثم ألصق رابط ملف فيديو مباشر تملك حق تنزيله';
  String platform = 'تلقائي';
  final List<File> downloads = [];

  String detect(String value) {
    final s = value.toLowerCase();
    if (s.contains('youtube.com') || s.contains('youtu.be')) return 'YouTube';
    if (s.contains('tiktok.com')) return 'TikTok';
    if (s.contains('instagram.com')) return 'Instagram';
    if (s.contains('facebook.com') || s.contains('fb.watch')) return 'Facebook';
    if (s.contains('x.com') || s.contains('twitter.com')) return 'X';
    if (s.contains('snapchat.com')) return 'Snapchat';
    return 'رابط مباشر / غير معروف';
  }

  bool isDirect(Uri uri) {
    final p = uri.path.toLowerCase();
    return ['.mp4', '.mov', '.m4v', '.webm'].any((e) => p.endsWith(e));
  }

  Future<void> download() async {
    final raw = controller.text.trim();
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme || !['http', 'https'].contains(uri.scheme)) {
      setState(() => status = 'تحقق من الرابط، يجب أن يبدأ بـ https://');
      return;
    }
    if (!isDirect(uri)) {
      setState(() => status = 'هذا رابط صفحة ${detect(raw)} وليس ملف فيديو مباشر. افتح خيار التنزيل الرسمي في المنصة أو استخدم رابط ملف مباشر لمحتوى تملكه أو لديك إذن بتنزيله. التطبيق لا يتجاوز حماية المنصات ولا يزيل العلامات المائية.');
      return;
    }
    setState(() { busy = true; progress = 0; status = 'جارٍ تنزيل الفيديو...'; });
    try {
      final request = http.Request('GET', uri);
      final response = await http.Client().send(request).timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('تعذر التنزيل (HTTP ${response.statusCode})');
      }
      final total = response.contentLength ?? 0;
      final dir = await getApplicationDocumentsDirectory();
      final ext = uri.path.split('.').last;
      final file = File('${dir.path}/BASHAR_${DateTime.now().millisecondsSinceEpoch}.$ext');
      final sink = file.openWrite();
      int received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0 && mounted) setState(() => progress = received / total);
      }
      await sink.close();
      if (!mounted) return;
      setState(() { downloads.insert(0, file); status = 'اكتمل التنزيل بنجاح'; progress = 1; });
      await Share.shareXFiles([XFile(file.path)], text: 'تم التنزيل بواسطة BASHAR');
    } catch (e) {
      if (mounted) setState(() => status = 'حدث خطأ: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(String value) async {
    final uri = Uri.parse(value);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      setState(() => status = 'تعذر فتح التطبيق أو الرابط');
    }
  }

  Widget platformButton(String name, IconData icon) => Expanded(child: Padding(
    padding: const EdgeInsets.all(4),
    child: OutlinedButton(
      onPressed: () { setState(() { platform = name; status = 'المنصة المختارة: $name'; }); },
      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), side: BorderSide(color: platform == name ? const Color(0xffa99cff) : Colors.white24)),
      child: Column(children: [Icon(icon, size: 21), const SizedBox(height: 4), Text(name, style: const TextStyle(fontSize: 11))]),
    ),
  ));

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    appBar: AppBar(title: const Text('BASHAR Downloader', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(18), children: [
      const SizedBox(height: 12),
      Center(child: Container(width: 82, height: 82, decoration: BoxDecoration(color: const Color(0xff6759e8).withValues(alpha: .2), borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.download_rounded, size: 46, color: Color(0xffb7adff)))),
      const SizedBox(height: 14),
      const Center(child: Text('حمّل فيديوهاتك بسهولة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      const SizedBox(height: 6),
      const Center(child: Text('تنزيل ملفات الفيديو المصرّح بها', style: TextStyle(color: Colors.white60))),
      const SizedBox(height: 24),
      const Text('اختر المنصة', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Row(children: [platformButton('تلقائي', Icons.auto_awesome), platformButton('YouTube', Icons.smart_display), platformButton('TikTok', Icons.music_note)]),
      Row(children: [platformButton('Instagram', Icons.camera_alt), platformButton('Facebook', Icons.facebook), platformButton('X', Icons.close)]),
      const SizedBox(height: 18),
      TextField(controller: controller, textDirection: TextDirection.ltr, keyboardType: TextInputType.url, decoration: InputDecoration(hintText: 'https://example.com/video.mp4', hintStyle: const TextStyle(color: Colors.white38), prefixIcon: const Icon(Icons.link), filled: true, fillColor: Colors.white.withValues(alpha: .06), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: busy ? null : download, icon: const Icon(Icons.download), label: Text(busy ? 'جارٍ التنزيل...' : 'تنزيل الفيديو'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52))),
      if (busy) ...[const SizedBox(height: 12), LinearProgressIndicator(value: progress == 0 ? null : progress)],
      const SizedBox(height: 12),
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .05), borderRadius: BorderRadius.circular(14)), child: Text(status, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
      const SizedBox(height: 22),
      const Text('آخر التنزيلات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 8),
      if (downloads.isEmpty) const Text('لا توجد تنزيلات بعد', style: TextStyle(color: Colors.white54))
      else ...downloads.map((f) => Card(color: Colors.white.withValues(alpha: .05), child: ListTile(leading: const Icon(Icons.video_file), title: Text(f.path.split('/').last, maxLines: 1, overflow: TextOverflow.ellipsis), trailing: IconButton(icon: const Icon(Icons.share), onPressed: () => Share.shareXFiles([XFile(f.path)]))))),
      const SizedBox(height: 22),
      const Divider(color: Colors.white24),
      const Center(child: Text('المطور والبرمجة', style: TextStyle(color: Colors.white60))),
      const Center(child: Text('BASHAR', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 3, color: Color(0xffb7adff)))),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: () => open('https://wa.me/967773332124'), icon: const Icon(Icons.chat), label: const Text('واتساب'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: () => open('https://www.instagram.com/sjn5t?gwpx=OTA0N2N1c250dGU3'), icon: const Icon(Icons.camera_alt), label: const Text('إنستغرام'))),
      ]),
      const SizedBox(height: 12),
      const Text('ملاحظة: يدعم التطبيق تنزيل ملفات الفيديو المباشرة التي تملكها أو لديك إذن بتنزيلها. روابط صفحات TikTok وInstagram وFacebook وYouTube وX ليست روابط ملفات مباشرة؛ استخدم أدوات التنزيل الرسمية لكل منصة. لا يتجاوز التطبيق الحماية ولا يزيل العلامات المائية.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white54)),
    ])),
  ));
}
