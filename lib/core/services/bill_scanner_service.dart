import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';

class ScannedBillResult {
  final String title;
  final double amount;
  final DateTime date;
  final CategoryType category;
  final String rawText;
  final String? imagePath;

  ScannedBillResult({
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    required this.rawText,
    this.imagePath,
  });
}

class BillScannerService {
  static final BillScannerService _instance = BillScannerService._internal();
  factory BillScannerService() => _instance;
  BillScannerService._internal();

  final ImagePicker _picker = ImagePicker();

  /// Chụp ảnh từ camera hoặc chọn từ thư viện và bóc tách dữ liệu
  Future<ScannedBillResult?> scanBill(ImageSource source) async {
    try {
      XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      // Xử lý trường hợp Android Activity bị thu hồi bộ nhớ tạm thời khi mở Camera
      if (image == null && source == ImageSource.camera) {
        final LostDataResponse lostData = await _picker.retrieveLostData();
        if (!lostData.isEmpty && lostData.file != null) {
          image = lostData.file;
        }
      }

      if (image == null) return null;

      // Lưu ảnh hóa đơn vào bộ nhớ ứng dụng để đính kèm luôn vào giao dịch
      String? savedImagePath;
      try {
        final appDir = await getApplicationDocumentsDirectory();
        final imgDir = Directory('${appDir.path}/transaction_images');
        if (!await imgDir.exists()) {
          await imgDir.create(recursive: true);
        }
        final fileName =
            'bill_${DateTime.now().millisecondsSinceEpoch}${p.extension(image.path)}';
        final savedFile =
            await File(image.path).copy('${imgDir.path}/$fileName');
        savedImagePath = savedFile.path;
      } catch (e) {
        savedImagePath = image.path;
      }

      final inputImage = InputImage.fromFilePath(image.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final RecognizedText recognizedText =
            await textRecognizer.processImage(inputImage);
        return _parseBillText(recognizedText.text, imagePath: savedImagePath);
      } finally {
        await textRecognizer.close();
      }
    } catch (e) {
      debugPrint('Error scanning bill: $e');
      return null;
    }
  }

  /// Thuật toán bóc tách thông tin từ text thô của hóa đơn
  ScannedBillResult _parseBillText(String fullText, {String? imagePath}) {
    final lines = fullText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String title = 'Hóa đơn';
    double amount = 0.0;
    DateTime date = DateTime.now();
    CategoryType category = CategoryType.Shopping;

    // 1. Tìm tiêu đề (Thường là tên cửa hàng ở 3 dòng đầu tiên)
    for (int i = 0; i < lines.length && i < 4; i++) {
      final line = lines[i];
      if (line.length >= 3 &&
          !line.toLowerCase().contains('hóa đơn') &&
          !line.toLowerCase().contains('receipt') &&
          !line.toLowerCase().contains('phiếu')) {
        title = line;
        break;
      }
    }

    // 2. Tìm ngày tháng (Định dạng dd/MM/yyyy hoặc dd-MM-yyyy)
    final dateRegex = RegExp(r'(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})');
    for (final line in lines) {
      final match = dateRegex.firstMatch(line);
      if (match != null) {
        try {
          int day = int.parse(match.group(1)!);
          int month = int.parse(match.group(2)!);
          int year = int.parse(match.group(3)!);
          if (year < 100) year += 2000;
          if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
            date = DateTime(year, month, day);
            break;
          }
        } catch (_) {}
      }
    }

    // 3. Tìm số tiền tổng cộng
    // Ưu tiên dòng có từ khóa: "tổng", "thanh toán", "total", "amount", "tiền mặt", "cộng"
    final amountKeywordRegex = RegExp(
      r'(tổng|tong|total|thanh toán|thanh toan|cộng tiền|cong tien|amount|phải trả|phai tra|net amount)',
      caseSensitive: false,
    );

    double candidateAmount = 0.0;
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (amountKeywordRegex.hasMatch(line)) {
        // Tìm số trong dòng này hoặc dòng kế tiếp
        double? extracted = _extractNumberFromLine(line);
        if (extracted == null && i + 1 < lines.length) {
          extracted = _extractNumberFromLine(lines[i + 1]);
        }
        if (extracted != null && extracted > candidateAmount) {
          candidateAmount = extracted;
        }
      }
    }

    // Nếu không tìm thấy theo từ khóa, lấy số lớn nhất hợp lý trong toàn bộ hóa đơn
    if (candidateAmount <= 0) {
      double maxNum = 0.0;
      for (final line in lines) {
        final numVal = _extractNumberFromLine(line);
        if (numVal != null && numVal > maxNum && numVal < 100000000) {
          maxNum = numVal;
        }
      }
      amount = maxNum;
    } else {
      amount = candidateAmount;
    }

    // 4. Phân loại danh mục theo từ khóa
    final lowerText = fullText.toLowerCase();
    if (lowerText.contains('cafe') ||
        lowerText.contains('cà phê') ||
        lowerText.contains('coffee') ||
        lowerText.contains('trà sữa') ||
        lowerText.contains('nhà hàng') ||
        lowerText.contains('quán ăn') ||
        lowerText.contains('cơm') ||
        lowerText.contains('bún') ||
        lowerText.contains('phở') ||
        lowerText.contains('lẩu') ||
        lowerText.contains('food') ||
        lowerText.contains('drink') ||
        lowerText.contains('bánh')) {
      category = CategoryType.Food;
    } else if (lowerText.contains('phòng') ||
        lowerText.contains('tiền nhà') ||
        lowerText.contains('thuê nhà') ||
        lowerText.contains('tiền điện') ||
        lowerText.contains('tiền nước')) {
      category = CategoryType.Rent;
    } else if (lowerText.contains('cinema') ||
        lowerText.contains('phim') ||
        lowerText.contains('cgv') ||
        lowerText.contains('karaoke') ||
        lowerText.contains('game') ||
        lowerText.contains('giải trí')) {
      category = CategoryType.Entertainment;
    } else if (lowerText.contains('lương') ||
        lowerText.contains('salary') ||
        lowerText.contains('thưởng')) {
      category = CategoryType.Salary;
    } else {
      category = CategoryType.Shopping;
    }

    return ScannedBillResult(
      title: title.isEmpty ? 'Hóa đơn mua sắm' : title,
      amount: amount,
      date: date,
      category: category,
      rawText: fullText,
      imagePath: imagePath,
    );
  }

  double? _extractNumberFromLine(String text) {
    // Chuẩn hóa: loại bỏ ký tự tiền tệ, giữ lại số và dấu chấm/phẩy
    String cleaned = text.replaceAll(RegExp(r'[^\d,.]'), '');
    if (cleaned.isEmpty) return null;

    // Chuẩn hóa định dạng tiền tệ VN (ví dụ: 120.000 hoặc 120,000)
    // Nếu có dạng 120.000 hoặc 120,000, bỏ dấu chấm/phẩy ngăn cách hàng nghìn
    if (RegExp(r'\d+[.,]\d{3}').hasMatch(cleaned)) {
      cleaned = cleaned.replaceAll(RegExp(r'[.,]'), '');
    } else if (cleaned.contains(',')) {
      cleaned = cleaned.replaceAll(',', '.');
    }

    final doubleVal = double.tryParse(cleaned);
    // Lọc các số quá nhỏ (như số lượng 1, 2) hoặc ngày tháng
    if (doubleVal != null && doubleVal >= 1000) {
      return doubleVal;
    }
    return null;
  }
}
