import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_doc_scanner/flutter_doc_scanner.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:share_plus/share_plus.dart';

import '../models/scanned_page.dart';
import '../services/ocr_service.dart';
import '../services/pdf_service.dart';
import 'preview_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OcrService _ocrService = OcrService();
  final PdfService _pdfService = PdfService();

  final List<ScannedPage> _pages = [];
  final Map<int, RecognizedText> _blocksPerPage = {};

  bool _isProcessing = false;

  @override
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }

  /// 第一步：调起系统原生文档扫描相机
  /// (iOS 走 VisionKit，Android 走 ML Kit Document Scanner)
  /// 拍完自动做：边缘检测、透视校正、去阴影、对比度增强
  Future<void> _startScan() async {
    try {
      final List<String>? scannedPaths =
          await FlutterDocScanner().getScannedDocumentAsImages();

      if (scannedPaths == null || scannedPaths.isEmpty) return;

      setState(() => _isProcessing = true);

      for (final path in scannedPaths) {
        final newPage = ScannedPage(imagePath: path, isRecognizing: true);
        setState(() => _pages.add(newPage));

        // 第二步：对每一张扫描后的图片跑OCR
        final blocks = await _ocrService.recognizeTextWithBlocks(path);
        newPage.recognizedText = blocks.text;
        newPage.isRecognizing = false;
        _blocksPerPage[_pages.length - 1] = blocks;

        if (mounted) setState(() {});
      }
    } catch (e) {
      _showError('扫描失败: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  /// 第三步：把所有页面打包生成可搜索PDF，并分享/保存
  Future<void> _exportPdf() async {
    if (_pages.isEmpty) {
      _showError('还没有扫描任何页面');
      return;
    }
    setState(() => _isProcessing = true);
    try {
      final file = await _pdfService.generateSearchablePdf(
        pages: _pages,
        blocksPerPage: _blocksPerPage,
        fileName: 'scan_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      if (mounted) {
        await Share.shareXFiles([XFile(file.path)], text: '扫描文档');
      }
    } catch (e) {
      _showError('生成PDF失败: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('文档扫描 · OCR'),
        actions: [
          if (_pages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: '导出为PDF',
              onPressed: _isProcessing ? null : _exportPdf,
            ),
        ],
      ),
      body: _pages.isEmpty
          ? Center(
              child: Text(
                _isProcessing ? '处理中...' : '点击右下角相机开始扫描文档',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _pages.length,
              itemBuilder: (context, index) {
                final page = _pages[index];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PreviewScreen(page: page),
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(File(page.imagePath), fit: BoxFit.cover),
                      ),
                      if (page.isRecognizing)
                        const Positioned.fill(
                          child: ColoredBox(
                            color: Colors.black38,
                            child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: CircleAvatar(
                          radius: 10,
                          backgroundColor: Colors.black54,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(fontSize: 10, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isProcessing ? null : _startScan,
        icon: const Icon(Icons.document_scanner),
        label: Text(_pages.isEmpty ? '开始扫描' : '继续扫描'),
      ),
    );
  }
}
