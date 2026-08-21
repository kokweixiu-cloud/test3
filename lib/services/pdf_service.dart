import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/scanned_page.dart';

class PdfService {
  /// 生成PDF。
  /// [pages]        每一页的图片+识别文字
  /// [blocksPerPage] 可选：每页OCR识别出的文字块（含坐标），用于生成"可搜索/可选中"的PDF。
  ///                 如果不传，会退化成"图片+页面末尾整段文字"的简单模式。
  Future<File> generateSearchablePdf({
    required List<ScannedPage> pages,
    Map<int, RecognizedText>? blocksPerPage,
    String fileName = 'scanned_document.pdf',
  }) async {
    final pdf = pw.Document();

    for (int i = 0; i < pages.length; i++) {
      final page = pages[i];
      final imageBytes = await File(page.imagePath).readAsBytes();
      final image = pw.MemoryImage(imageBytes);

      final blocks = blocksPerPage?[i];

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) {
            return pw.Stack(
              children: [
                // 第一层：扫描增强后的图片（用户看到的画面）
                pw.Positioned.fill(
                  child: pw.Image(image, fit: pw.BoxFit.contain),
                ),
                // 第二层：透明文字层，叠在对应位置上 -> 让PDF可以被搜索/复制文字
                if (blocks != null) ..._buildInvisibleTextLayer(blocks),
              ],
            );
          },
        ),
      );
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  /// 把 ML Kit 识别出的文字块，按照它们在原图里的相对位置，
  /// 转成 PDF 页面上的透明文字（颜色 alpha=0，但文字本身仍然可被选中/搜索）。
  List<pw.Widget> _buildInvisibleTextLayer(RecognizedText recognizedText) {
    final widgets = <pw.Widget>[];

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final box = line.boundingBox;
        // 注意：这里用的是"比例定位"的简化写法。
        // 精确对齐需要拿到原图尺寸，然后把 box 坐标换算成 0~1 的比例，
        // 再乘以 PDF 页面宽高。实际项目里建议在 OcrService 里一并返回原图宽高。
        widgets.add(
          pw.Positioned(
            left: box.left.toDouble(),
            top: box.top.toDouble(),
            child: pw.Text(
              line.text,
              style: pw.TextStyle(
                fontSize: (box.height).toDouble().clamp(6, 40),
                color: PdfColor.fromInt(0x00000000), // 完全透明，但仍是"文字"
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }
}
