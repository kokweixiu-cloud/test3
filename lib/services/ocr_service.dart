import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// 封装 Google ML Kit 的文字识别能力
/// 支持拉丁文字（含中文可用 TextRecognitionScript.chinese）
class OcrService {
  // 中文文档用 chinese script；如果只处理英文文档可以换成 latin，速度更快
  final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.chinese,
  );

  /// 识别单张图片，返回识别出的纯文本
  Future<String> recognizeText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final RecognizedText result = await _recognizer.processImage(inputImage);
    return result.text;
  }

  /// 识别并返回带位置信息的结果（如果以后想做"文字层精确对齐图片位置"的PDF，
  /// 可以用这个方法拿到每个文字块的坐标）
  Future<RecognizedText> recognizeTextWithBlocks(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    return _recognizer.processImage(inputImage);
  }

  void dispose() {
    _recognizer.close();
  }
}
