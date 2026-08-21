# 文档扫描 OCR App

拍照 → 自动扫描增强（去斜、去阴影、提亮） → OCR文字识别 → 生成可搜索PDF 的完整 Flutter 项目骨架。

## 流程说明

1. **扫描**：点击"开始扫描"，调起系统原生扫描相机
   - iOS 用 VisionKit（`VNDocumentCameraViewController`）
   - Android 用 Google ML Kit Document Scanner
   - 这两个都会自动做边缘检测、透视校正（把歪的纸拉正）、对比度增强，效果接近专业扫描App，不需要自己写图像处理算法
2. **OCR**：每张扫描完的图片自动跑 Google ML Kit 文字识别（离线、支持中文）
3. **核对**：点击缩略图可以看大图 + 手动修正识别文字
4. **导出**：点击右上角PDF图标，把所有页打包成PDF（图片+透明文字层，文字层可以被搜索/复制/选中），然后调起系统分享面板保存或发送

## 如何运行（需要你自己电脑上装好 Flutter 环境）

```bash
# 1. 安装依赖
cd doc_scanner_app
flutter pub get

# 2. 连接手机（USB调试）或用模拟器
flutter devices

# 3. 运行
flutter run
```

首次运行前**必须**配置好下面两步的权限声明，否则相机/相册权限会崩溃闪退。

## 必须配置：Android 权限

编辑 `android/app/src/main/AndroidManifest.xml`，在 `<manifest>` 标签内加入：

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
```

`minSdkVersion` 建议改成 `21` 以上（在 `android/app/build.gradle` 里的 `defaultConfig` 下）。

## 必须配置：iOS 权限

编辑 `ios/Runner/Info.plist`，加入：

```xml
<key>NSCameraUsageDescription</key>
<string>需要使用相机来扫描文档</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>需要访问相册来保存扫描的文档</string>
```

## 目录结构

```
lib/
  main.dart                     # App入口
  models/
    scanned_page.dart           # 每页数据模型（图片路径+识别文字）
  services/
    ocr_service.dart            # ML Kit OCR封装
    pdf_service.dart            # 生成可搜索PDF（图片+透明文字层叠加）
  screens/
    home_screen.dart            # 主界面：扫描列表 + 导出入口
    preview_screen.dart         # 单页预览 + 手动核对/修正文字
```

## 已知的简化点（后续可以优化的方向）

1. **文字层坐标对齐**：目前 `pdf_service.dart` 里用的是识别框的像素坐标直接定位，
   没有按图片实际尺寸换算成PDF页面的比例坐标，文字选中区域可能跟视觉上的文字位置有偏差。
   精确做法：在 `OcrService` 里同时拿到原图的宽高（`InputImage`的`metadata`），
   在生成PDF时按比例换算 `left/top/fontSize`。

2. **图像增强的可控性**：目前完全依赖系统扫描器（VisionKit / ML Kit Document Scanner）
   的默认增强效果。如果想要"手动调节亮度/对比度/锐化"等更细粒度控制，
   需要换成自己接入 OpenCV（`opencv_dart`）做二值化、自适应阈值等处理，
   开发量会明显增加，但效果可控性更强。

3. **多语言OCR**：`OcrService` 里目前固定用 `TextRecognitionScript.chinese`（同时能识别英文/数字），
   如果要支持日文、韩文等，需要按语言切换不同的 `script` 或者做语言检测+動態切换识别器。

4. **权限处理**：当前代码没有做"用户拒绝相机权限"时的引导提示，
   实际上线前建议加上 `permission_handler` 包，友好地处理权限被拒绝的情况。
