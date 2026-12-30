import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const RafiApp());

class RafiApp extends StatelessWidget {
  const RafiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'رفّي',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF0F6E6A)),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const ShelfScreen(),
    );
  }
}

class ShelfScreen extends StatefulWidget {
  const ShelfScreen({super.key});

  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen> {
  List<Map<String, dynamic>> books = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = jsonDecode(prefs.getString('books') ?? '[]') as List;
    if (!mounted) return;
    setState(() => books = list.cast<Map<String, dynamic>>());
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('books', jsonEncode(books));
  }

  Future<void> addBook() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (file == null || file.path == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final id = DateTime.now().millisecondsSinceEpoch;
    await File(file.path!).copy('${dir.path}/$id.pdf');
    setState(() {
      books.add({'file': '$id.pdf', 'name': file.name, 'page': 1});
    });
    await save();
  }

  Future<void> openBook(Map<String, dynamic> book) async {
    final dir = await getApplicationDocumentsDirectory();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          path: '${dir.path}/${book['file']}',
          name: book['name'],
          page: book['page'],
          onPage: (p) {
            book['page'] = p;
            save();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مكتبتي')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addBook,
        icon: const Icon(Icons.add),
        label: const Text('إضافة ملف'),
      ),
      body: books.isEmpty
          ? const Center(child: Text('الرف فارغ، ضيف أول ملزمة'))
          : GridView.count(
              crossAxisCount: 3,
              childAspectRatio: 0.65,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                for (final book in books)
                  InkWell(
                    onTap: () => openBook(book),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.menu_book, size: 48),
                            const SizedBox(height: 8),
                            Text(
                              book['name'],
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.path,
    required this.name,
    required this.page,
    required this.onPage,
  });

  final String path;
  final String name;
  final int page;
  final void Function(int) onPage;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final PdfController controller;
  late int page;
  int total = 0;

  @override
  void initState() {
    super.initState();
    page = widget.page;
    controller = PdfController(
      document: PdfDocument.openFile(widget.path),
      initialPage: widget.page,
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: PdfView(
        controller: controller,
        onDocumentLoaded: (doc) => setState(() => total = doc.pagesCount),
        onPageChanged: (p) {
          setState(() => page = p);
          widget.onPage(p);
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text('$page / $total', textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
