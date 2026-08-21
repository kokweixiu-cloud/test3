import 'dart:io';
import 'package:flutter/material.dart';
import '../models/scanned_page.dart';

/// 展示扫描后的增强图 + 识别出的文字，方便用户核对/手动修正OCR结果
class PreviewScreen extends StatefulWidget {
  final ScannedPage page;
  const PreviewScreen({super.key, required this.page});

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.page.recognizedText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('核对识别结果'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () {
              widget.page.recognizedText = _controller.text;
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: InteractiveViewer(
              child: Image.file(File(widget.page.imagePath), fit: BoxFit.contain),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _controller,
                maxLines: null,
                expands: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: '识别出的文字（可手动修正）',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
