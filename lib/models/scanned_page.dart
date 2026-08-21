/// 每一页扫描结果：增强后的图片路径 + OCR识别出的文字
class ScannedPage {
  final String imagePath;
  String recognizedText;
  bool isRecognizing;

  ScannedPage({
    required this.imagePath,
    this.recognizedText = '',
    this.isRecognizing = false,
  });
}
