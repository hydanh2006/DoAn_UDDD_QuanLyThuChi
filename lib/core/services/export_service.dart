import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';

class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  String _getCategoryName(CategoryType type) {
    switch (type) {
      case CategoryType.Food:
        return 'Ăn uống';
      case CategoryType.Rent:
        return 'Tiền nhà';
      case CategoryType.Shopping:
        return 'Mua sắm';
      case CategoryType.Salary:
        return 'Lương';
      case CategoryType.Entertainment:
        return 'Giải trí';
      case CategoryType.Other:
        return 'Khác';
    }
  }

  /// Xuất danh sách giao dịch ra file CSV (tương thích mở bằng Excel)
  Future<void> exportToCSV(List<TransactionModel> transactions) async {
    final StringBuffer csvContent = StringBuffer();

    // Tiêu đề cột (BOM utf-8 để Excel hiển thị đúng tiếng Việt có dấu)
    csvContent.write('\uFEFF');
    csvContent.writeln('STT,Khoản mục,Loại,Danh mục,Số tiền (VNĐ),Ngày');

    for (int i = 0; i < transactions.length; i++) {
      final tx = transactions[i];
      final dateStr = DateFormat('dd/MM/yyyy').format(tx.date);
      final typeStr = tx.isIncome ? 'Thu nhập' : 'Chi phí';
      final categoryStr = _getCategoryName(tx.category);
      final cleanTitle = tx.title.replaceAll('"', '""');

      csvContent.writeln(
        '${i + 1},"$cleanTitle","$typeStr","$categoryStr",${tx.amount.toStringAsFixed(0)},"$dateStr"',
      );
    }

    // Lưu vào thư mục tạm và mở bảng chia sẻ
    final tempDir = await getTemporaryDirectory();
    final fileName =
        'BaoCao_ThuChi_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsString(csvContent.toString());

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Báo cáo Thu Chi Moni (định dạng Excel/CSV)',
      ),
    );
  }

  /// Xuất báo cáo tài chính chuyên nghiệp ra file PDF
  Future<void> exportToPDF(
    List<TransactionModel> transactions, {
    required double totalIncome,
    required double totalExpense,
  }) async {
    final pdf = pw.Document();
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final formattedDate =
        DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Tiêu đề báo cáo
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'BAO CAO THU CHI TAI CHINH',
                        style: pw.TextStyle(
                          fontSize: 22,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Ung dung Quan Ly Chi Tieu Moni',
                        style: const pw.TextStyle(color: PdfColors.grey700),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Ngay xuat: $formattedDate',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Thẻ tóm tắt tài chính
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _buildPdfSummaryItem(
                    'Tong Thu',
                    formatCurrency.format(totalIncome),
                    PdfColors.green700,
                  ),
                  _buildPdfSummaryItem(
                    'Tong Chi',
                    formatCurrency.format(totalExpense),
                    PdfColors.red700,
                  ),
                  _buildPdfSummaryItem(
                    'So Du Thuc Te',
                    formatCurrency.format(totalIncome - totalExpense),
                    PdfColors.blue700,
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Tiêu đề bảng chi tiết
            pw.Text(
              'Danh sach giao dich chi tiet (${transactions.length} muc):',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),

            // Bảng dữ liệu giao dịch
            pw.TableHelper.fromTextArray(
              headers: ['STT', 'Khoan muc', 'Loai', 'Danh muc', 'So tien', 'Ngay'],
              data: List<List<dynamic>>.generate(transactions.length, (index) {
                final tx = transactions[index];
                return [
                  (index + 1).toString(),
                  tx.title,
                  tx.isIncome ? 'Thu' : 'Chi',
                  _getCategoryName(tx.category),
                  formatCurrency.format(tx.amount),
                  DateFormat('dd/MM/yyyy').format(tx.date),
                ];
              }),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue700),
              rowDecoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.5),
                ),
              ),
              cellAlignment: pw.Alignment.centerLeft,
            ),
          ];
        },
      ),
    );

    // Lưu vào thư mục tạm và mở chia sẻ
    final tempDir = await getTemporaryDirectory();
    final fileName =
        'BaoCao_TaiChinh_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Báo cáo Thu Chi Tài Chính PDF',
      ),
    );
  }

  pw.Widget _buildPdfSummaryItem(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
        pw.SizedBox(height: 4),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: color),
        ),
      ],
    );
  }
}

