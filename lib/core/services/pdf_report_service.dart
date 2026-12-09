import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../features/assets/domain/entities/asset_entity.dart';
import '../../features/assets/domain/entities/category_entity.dart';
import '../../features/dashboard/domain/usecases/get_expense_analytics_usecase.dart';
import '../../features/maintenance/domain/entities/maintenance_entity.dart';
import '../../features/warranties/domain/entities/warranty_entity.dart';
import '../utils/helpers/currency_formatter.dart';
import '../utils/helpers/date_formatter.dart';
import '../utils/helpers/warranty_calculator.dart';

enum ReportType {
  completeAssets,
  singleAsset,
  warranty,
  maintenance,
  expenses,
  monthlyExpenses,
  yearlyExpenses,
}

/// Generates offline Arabic (RTL) and English (LTR) PDF reports with Hafez branding.
class PdfReportService {
  static final PdfColor _primary = PdfColor.fromHex('#087F5B');
  static final PdfColor _lightBg = PdfColor.fromHex('#F5F8F6');
  static final PdfColor _border = PdfColor.fromHex('#D9E4DF');

  Future<pw.Font?> _loadArabicCapableFont() async {
    const assetCandidates = <String>[
      'assets/fonts/NotoSansArabic-Regular.ttf',
      'assets/fonts/Cairo-Regular.ttf',
    ];
    for (final path in assetCandidates) {
      try {
        final data = await rootBundle.load(path);
        return pw.Font.ttf(data);
      } catch (_) {}
    }

    const systemCandidates = <String>[
      '/system/fonts/NotoNaskhArabic-Regular.ttf',
      '/system/fonts/NotoSansArabic-Regular.ttf',
      '/system/fonts/DroidSansArabic.ttf',
      r'C:\Windows\Fonts\tahoma.ttf',
      r'C:\Windows\Fonts\arial.ttf',
    ];
    for (final path in systemCandidates) {
      try {
        final file = File(path);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          return pw.Font.ttf(ByteData.sublistView(bytes));
        }
      } catch (_) {}
    }
    return null;
  }

  Future<Uint8List> generateCompleteAssetsReport({
    required List<AssetEntity> assets,
    required Map<String, CategoryEntity> categoriesById,
    required Map<String, WarrantyEntity> warrantiesByAssetId,
    required String currencyCode,
    required String localeCode,
  }) async {
    final isAr = localeCode == 'ar';
    final title = isAr ? 'تقرير الأصول الكامل' : 'Complete Assets Report';
    final totalValue = assets.fold<double>(0, (s, a) => s + a.purchasePrice);

    final headers = isAr
        ? <String>['الأصل', 'التصنيف', 'تاريخ الشراء', 'السعر', 'الضمان']
        : <String>['Asset', 'Category', 'Purchase Date', 'Price', 'Warranty'];

    final rows = assets.map((asset) {
      final catName = categoriesById[asset.categoryId]?.localizedName(localeCode) ??
          '-';
      final warranty = warrantiesByAssetId[asset.id];
      final warrantyText = warranty == null
          ? (isAr ? 'لا يوجد' : 'None')
          : _warrantyLabel(warranty.status, isAr);
      return <String>[
        asset.name,
        catName,
        DateFormatter.formatShortDate(asset.purchaseDate, localeCode),
        CurrencyFormatter.format(
          asset.purchasePrice,
          currencyCode: currencyCode,
          localeCode: localeCode,
        ),
        warrantyText,
      ];
    }).toList();

    return _buildDocument(
      title: title,
      localeCode: localeCode,
      bodyBuilder: (isAr) => <pw.Widget>[
        _summaryBanner(
          items: <(String, String)>[
            (isAr ? 'عدد الأصول' : 'Total Assets', '${assets.length}'),
            (
              isAr ? 'إجمالي القيمة' : 'Total Purchase Value',
              CurrencyFormatter.format(
                totalValue,
                currencyCode: currencyCode,
                localeCode: localeCode,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        _styledTable(headers: headers, rows: rows),
      ],
    );
  }

  Future<Uint8List> generateSingleAssetReport({
    required AssetEntity asset,
    required CategoryEntity? category,
    required WarrantyEntity? warranty,
    required List<MaintenanceEntity> maintenanceList,
    required String currencyCode,
    required String localeCode,
  }) async {
    final isAr = localeCode == 'ar';
    final mntTotal = maintenanceList.fold<double>(0, (s, m) => s + m.cost);
    final ownershipTotal = asset.purchasePrice + mntTotal;

    final headers = isAr
        ? <String>['التاريخ', 'الخدمة', 'مركز الصيانة', 'التكلفة']
        : <String>['Date', 'Service', 'Service Center', 'Cost'];

    final rows = maintenanceList
        .map(
          (m) => <String>[
            DateFormatter.formatShortDate(m.maintenanceDate, localeCode),
            m.title,
            m.serviceCenter ?? '-',
            CurrencyFormatter.format(
              m.cost,
              currencyCode: currencyCode,
              localeCode: localeCode,
            ),
          ],
        )
        .toList();

    return _buildDocument(
      title: isAr ? 'تقرير الأصل: ${asset.name}' : 'Asset Report: ${asset.name}',
      localeCode: localeCode,
      bodyBuilder: (isAr) => <pw.Widget>[
        _summaryBanner(
          items: <(String, String)>[
            (
              isAr ? 'التصنيف' : 'Category',
              category?.localizedName(localeCode) ?? '-',
            ),
            (
              isAr ? 'سعر الشراء' : 'Purchase Price',
              CurrencyFormatter.format(
                asset.purchasePrice,
                currencyCode: currencyCode,
                localeCode: localeCode,
              ),
            ),
            (
              isAr ? 'إجمالي الصيانة' : 'Maintenance',
              CurrencyFormatter.format(
                mntTotal,
                currencyCode: currencyCode,
                localeCode: localeCode,
              ),
            ),
            (
              isAr ? 'تكلفة الملكية' : 'Ownership Cost',
              CurrencyFormatter.format(
                ownershipTotal,
                currencyCode: currencyCode,
                localeCode: localeCode,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.Text(
          isAr
              ? 'الماركة: ${asset.brand ?? '-'} | الموديل: ${asset.model ?? '-'} | التسلسلي: ${asset.serialNumber ?? '-'}'
              : 'Brand: ${asset.brand ?? '-'} | Model: ${asset.model ?? '-'} | Serial: ${asset.serialNumber ?? '-'}',
          style: const pw.TextStyle(fontSize: 10),
        ),
        if (warranty != null) ...<pw.Widget>[
          pw.SizedBox(height: 8),
          pw.Text(
            isAr
                ? 'الضمان: ${warranty.provider ?? '-'} (${DateFormatter.formatShortDate(warranty.startDate, localeCode)} - ${DateFormatter.formatShortDate(warranty.endDate, localeCode)}) • ${_warrantyLabel(warranty.status, isAr)}'
                : 'Warranty: ${warranty.provider ?? '-'} (${DateFormatter.formatShortDate(warranty.startDate, localeCode)} - ${DateFormatter.formatShortDate(warranty.endDate, localeCode)}) • ${_warrantyLabel(warranty.status, isAr)}',
            style: const pw.TextStyle(fontSize: 10),
          ),
        ],
        pw.SizedBox(height: 16),
        pw.Text(
          isAr ? 'سجل الصيانة' : 'Maintenance History',
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        if (rows.isEmpty)
          pw.Text(
            isAr ? 'لا توجد سجلات صيانة مسجلة.' : 'No maintenance records.',
            style: const pw.TextStyle(fontSize: 10),
          )
        else
          _styledTable(headers: headers, rows: rows),
      ],
    );
  }

  Future<Uint8List> generateWarrantyReport({
    required List<WarrantyEntity> warranties,
    required Map<String, AssetEntity> assetsById,
    required String localeCode,
  }) async {
    final isAr = localeCode == 'ar';
    final headers = isAr
        ? <String>['الأصل', 'المزود', 'البداية', 'الانتهاء', 'الحالة']
        : <String>['Asset', 'Provider', 'Start', 'End', 'Status'];

    final rows = warranties
        .map(
          (w) => <String>[
            assetsById[w.assetId]?.name ?? '-',
            w.provider ?? '-',
            DateFormatter.formatShortDate(w.startDate, localeCode),
            DateFormatter.formatShortDate(w.endDate, localeCode),
            _warrantyLabel(w.status, isAr),
          ],
        )
        .toList();

    return _buildDocument(
      title: isAr ? 'تقرير الضمانات' : 'Warranty Report',
      localeCode: localeCode,
      bodyBuilder: (_) => <pw.Widget>[
        _styledTable(headers: headers, rows: rows),
      ],
    );
  }

  Future<Uint8List> generateMaintenanceReport({
    required List<MaintenanceEntity> records,
    required Map<String, AssetEntity> assetsById,
    required String currencyCode,
    required String localeCode,
  }) async {
    final isAr = localeCode == 'ar';
    final total = records.fold<double>(0, (s, r) => s + r.cost);
    final headers = isAr
        ? <String>['الأصل', 'الخدمة', 'التاريخ', 'مركز الصيانة', 'التكلفة']
        : <String>['Asset', 'Service', 'Date', 'Center', 'Cost'];

    final rows = records
        .map(
          (m) => <String>[
            assetsById[m.assetId]?.name ?? '-',
            m.title,
            DateFormatter.formatShortDate(m.maintenanceDate, localeCode),
            m.serviceCenter ?? '-',
            CurrencyFormatter.format(
              m.cost,
              currencyCode: currencyCode,
              localeCode: localeCode,
            ),
          ],
        )
        .toList();

    return _buildDocument(
      title: isAr ? 'تقرير سجل الصيانة' : 'Maintenance History Report',
      localeCode: localeCode,
      bodyBuilder: (_) => <pw.Widget>[
        _summaryBanner(
          items: <(String, String)>[
            (isAr ? 'عدد السجلات' : 'Records', '${records.length}'),
            (
              isAr ? 'إجمالي التكلفة' : 'Total Cost',
              CurrencyFormatter.format(
                total,
                currencyCode: currencyCode,
                localeCode: localeCode,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        _styledTable(headers: headers, rows: rows),
      ],
    );
  }

  Future<Uint8List> generateExpenseReport({
    required ExpenseAnalyticsData analytics,
    required ReportType reportType,
    required String currencyCode,
    required String localeCode,
  }) async {
    final isAr = localeCode == 'ar';

    final title = switch (reportType) {
      ReportType.monthlyExpenses =>
        isAr ? 'تقرير المصاريف الشهري' : 'Monthly Expense Report',
      ReportType.yearlyExpenses =>
        isAr ? 'تقرير المصاريف السنوي' : 'Yearly Expense Report',
      _ => isAr ? 'التقرير المالي للمصاريف' : 'Financial Expense Report',
    };

    return _buildDocument(
      title: title,
      localeCode: localeCode,
      bodyBuilder: (_) {
        if (reportType == ReportType.monthlyExpenses) {
          return <pw.Widget>[
            _styledTable(
              headers: isAr
                  ? <String>['الشهر', 'إجمالي الصيانة']
                  : <String>['Month', 'Maintenance Spending'],
              rows: analytics.monthlyMaintenance
                  .map(
                    (p) => <String>[
                      p.label,
                      CurrencyFormatter.format(
                        p.amount,
                        currencyCode: currencyCode,
                        localeCode: localeCode,
                      ),
                    ],
                  )
                  .toList(),
            ),
          ];
        }

        if (reportType == ReportType.yearlyExpenses) {
          return <pw.Widget>[
            _styledTable(
              headers: isAr
                  ? <String>['السنة', 'إجمالي الصيانة']
                  : <String>['Year', 'Maintenance Spending'],
              rows: analytics.yearlyMaintenance
                  .map(
                    (p) => <String>[
                      p.label,
                      CurrencyFormatter.format(
                        p.amount,
                        currencyCode: currencyCode,
                        localeCode: localeCode,
                      ),
                    ],
                  )
                  .toList(),
            ),
          ];
        }

        return <pw.Widget>[
          _summaryBanner(
            items: <(String, String)>[
              (
                isAr ? 'إجمالي الشراء' : 'Purchase Total',
                CurrencyFormatter.format(
                  analytics.totalPurchaseCost,
                  currencyCode: currencyCode,
                  localeCode: localeCode,
                ),
              ),
              (
                isAr ? 'إجمالي الصيانة' : 'Maintenance Total',
                CurrencyFormatter.format(
                  analytics.totalMaintenanceCost,
                  currencyCode: currencyCode,
                  localeCode: localeCode,
                ),
              ),
              (
                isAr ? 'تكلفة الملكية' : 'Total Ownership',
                CurrencyFormatter.format(
                  analytics.totalOwnershipCost,
                  currencyCode: currencyCode,
                  localeCode: localeCode,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          _styledTable(
            headers: isAr
                ? <String>['الأصل', 'سعر الشراء', 'الصيانة', 'الملكية']
                : <String>['Asset', 'Purchase', 'Maintenance', 'Ownership'],
            rows: analytics.byAsset
                .map(
                  (a) => <String>[
                    a.asset.name,
                    CurrencyFormatter.format(
                      a.asset.purchasePrice,
                      currencyCode: currencyCode,
                      localeCode: localeCode,
                    ),
                    CurrencyFormatter.format(
                      a.maintenanceCost,
                      currencyCode: currencyCode,
                      localeCode: localeCode,
                    ),
                    CurrencyFormatter.format(
                      a.ownershipCost,
                      currencyCode: currencyCode,
                      localeCode: localeCode,
                    ),
                  ],
                )
                .toList(),
          ),
        ];
      },
    );
  }

  Future<Uint8List> _buildDocument({
    required String title,
    required String localeCode,
    required List<pw.Widget> Function(bool isAr) bodyBuilder,
  }) async {
    final isAr = localeCode == 'ar';
    final arabicFont = await _loadArabicCapableFont();
    final theme = arabicFont != null
        ? pw.ThemeData.withFont(base: arabicFont, bold: arabicFont)
        : pw.ThemeData.base();

    final pdf = pw.Document(theme: theme);
    final generatedOn =
        DateFormatter.formatDateTime(DateTime.now(), localeCode);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection:
            isAr ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        header: (context) => pw.Directionality(
          textDirection: isAr ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          child: pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 10),
            margin: const pw.EdgeInsets.only(bottom: 14),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: _primary, width: 1.5),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: <pw.Widget>[
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: <pw.Widget>[
                    pw.Text(
                      isAr ? 'حافظ — Hafez' : 'Hafez — حافظ',
                      style: pw.TextStyle(
                        color: _primary,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      title,
                      style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  generatedOn,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
            ),
          ),
        ),
        footer: (context) => pw.Directionality(
          textDirection: isAr ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          child: pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(
              isAr
                  ? 'صفحة ${context.pageNumber} من ${context.pagesCount}'
                  : 'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        ),
        build: (context) => bodyBuilder(isAr),
      ),
    );

    return pdf.save();
  }

  pw.Widget _summaryBanner({required List<(String, String)> items}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _lightBg,
        border: pw.Border.all(color: _border),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: items
            .map(
              (item) => pw.Column(
                children: <pw.Widget>[
                  pw.Text(item.$1, style: const pw.TextStyle(fontSize: 9)),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    item.$2,
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: _primary,
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }

  pw.Widget _styledTable({
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
        fontSize: 10,
      ),
      headerDecoration: pw.BoxDecoration(color: _primary),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      border: pw.TableBorder.all(color: _border, width: 0.5),
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      oddRowDecoration: pw.BoxDecoration(color: _lightBg),
    );
  }

  String _warrantyLabel(WarrantyStatus status, bool isAr) {
    return switch (status) {
      WarrantyStatus.active => isAr ? 'ساري' : 'Active',
      WarrantyStatus.expiringSoon => isAr ? 'ينتهي قريباً' : 'Expiring Soon',
      WarrantyStatus.expired => isAr ? 'منتهي' : 'Expired',
    };
  }
}
