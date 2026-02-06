import 'dart:io';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/lead_model.dart';

class ExportService {
  // ==================== EXCEL EXPORT ====================
  Future<Map<String, dynamic>> exportToExcel(List<LeadModel> leads) async {
    try {
      print('📊 Starting Excel export for ${leads.length} leads...');

      var excel = Excel.createExcel();
      Sheet sheet = excel['Leads'];

      // Set column widths
      sheet.setColumnWidth(0, 20); // Name
      sheet.setColumnWidth(1, 20); // Company
      sheet.setColumnWidth(2, 15); // Phone
      sheet.setColumnWidth(3, 25); // Email
      sheet.setColumnWidth(4, 15); // City
      sheet.setColumnWidth(5, 30); // Products
      sheet.setColumnWidth(6, 12); // Business Type
      sheet.setColumnWidth(7, 15); // Interest Level
      sheet.setColumnWidth(8, 15); // Follow-up
      sheet.setColumnWidth(9, 30); // Notes
      sheet.setColumnWidth(10, 15); // Added By
      sheet.setColumnWidth(11, 18); // Date Added

      // Header Row
      List<String> headers = [
        'Name',
        'Company',
        'Phone',
        'Email',
        'City',
        'Product Interests',
        'Business Type',
        'Interest Level',
        'Follow-up Date',
        'Notes',
        'Added By',
        'Date Added',
      ];

      // Style for header
      CellStyle headerStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#E65100'), // Orange
        fontColorHex: ExcelColor.white,
        horizontalAlign: HorizontalAlign.Center,
      );

      for (int i = 0; i < headers.length; i++) {
        var cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        );
        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      // Data Rows
      for (int i = 0; i < leads.length; i++) {
        LeadModel lead = leads[i];
        int rowIndex = i + 1;

        _writeCell(sheet, 0, rowIndex, lead.name);
        _writeCell(sheet, 1, rowIndex, lead.company);
        _writeCell(sheet, 2, rowIndex, lead.phone);
        _writeCell(sheet, 3, rowIndex, lead.email ?? '-');
        _writeCell(sheet, 4, rowIndex, lead.city);
        _writeCell(
          sheet,
          5,
          rowIndex,
          lead.interests.isNotEmpty ? lead.interests.join(', ') : '-',
        );
        _writeCell(sheet, 6, rowIndex, lead.priority); // Business Type
        _writeCell(
          sheet,
          7,
          rowIndex,
          lead.interestLevel ?? '-',
        ); // Interest Level
        _writeCell(
          sheet,
          8,
          rowIndex,
          lead.followUpDate != null
              ? DateFormat('dd/MM/yyyy').format(lead.followUpDate!)
              : '-',
        );
        _writeCell(
          sheet,
          9,
          rowIndex,
          lead.notes.isNotEmpty ? lead.notes : '-',
        );
        _writeCell(sheet, 10, rowIndex, lead.addedByName);
        _writeCell(
          sheet,
          11,
          rowIndex,
          DateFormat('dd/MM/yyyy HH:mm').format(lead.createdAt),
        );
      }

      // Save file
      String fileName =
          'LeadBook_Export_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';
      String outputPath = await _getOutputPath(fileName);

      File file = File(outputPath);
      var bytes = excel.encode();
      if (bytes != null) {
        await file.writeAsBytes(bytes);
        print('✅ Excel file saved: $outputPath');

        return {
          'success': true,
          'filePath': outputPath,
          'fileName': fileName,
          'message': 'Excel file created successfully',
        };
      } else {
        return {'success': false, 'message': 'Failed to encode Excel file'};
      }
    } catch (e) {
      print('❌ Error exporting to Excel: $e');
      return {'success': false, 'message': 'Error creating Excel file: $e'};
    }
  }

  void _writeCell(Sheet sheet, int col, int row, String value) {
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
        .value = TextCellValue(value);
  }

  // ==================== TRACKING DATA EXPORT ====================
  Future<Map<String, dynamic>> exportTrackingStatsToExcel(
    List<Map<String, dynamic>> stats,
    DateTime start,
    DateTime end,
  ) async {
    try {
      print('📊 Starting Tracking export for ${stats.length} records...');

      var excel = Excel.createExcel();
      Sheet sheet = excel['Performance'];

      // Set column widths
      sheet.setColumnWidth(0, 10); // Rank
      sheet.setColumnWidth(1, 25); // Employee
      sheet.setColumnWidth(2, 15); // Sessions
      sheet.setColumnWidth(3, 15); // Leads
      sheet.setColumnWidth(4, 15); // Distance
      sheet.setColumnWidth(5, 15); // Avg Leads/Session

      // Header Row
      List<String> headers = [
        'Rank',
        'Employee',
        'Sessions',
        'Total Leads',
        'Distance (km)',
        'Avg Leads/Session',
      ];

      // Style for header
      CellStyle headerStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#2196F3'), // Blue
        fontColorHex: ExcelColor.white,
        horizontalAlign: HorizontalAlign.Center,
      );

      for (int i = 0; i < headers.length; i++) {
        var cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        );
        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      // Data Rows
      for (int i = 0; i < stats.length; i++) {
        final stat = stats[i];
        int rowIndex = i + 1;
        int sessions = stat['sessionCount'] ?? 0;
        int leads = stat['totalLeads'] ?? 0;
        double distance = (stat['totalDistance'] as num?)?.toDouble() ?? 0.0;
        double avg = sessions > 0 ? leads / sessions : 0.0;

        _writeCell(sheet, 0, rowIndex, '#${i + 1}');
        _writeCell(sheet, 1, rowIndex, stat['userName'] ?? 'Unknown');
        _writeCell(sheet, 2, rowIndex, '$sessions');
        _writeCell(sheet, 3, rowIndex, '$leads');
        _writeCell(sheet, 4, rowIndex, distance.toStringAsFixed(2));
        _writeCell(sheet, 5, rowIndex, avg.toStringAsFixed(1));
      }

      // Save file
      String dateRange =
          '${DateFormat('MMM_d').format(start)}_to_${DateFormat('MMM_d').format(end)}';
      String fileName = 'Tracking_Report_$dateRange.xlsx';
      String outputPath = await _getOutputPath(fileName);

      File file = File(outputPath);
      var bytes = excel.encode();
      if (bytes != null) {
        await file.writeAsBytes(bytes);
        print('✅ Tracking Excel file saved: $outputPath');

        return {
          'success': true,
          'filePath': outputPath,
          'fileName': fileName,
          'message': 'Report created successfully',
        };
      } else {
        return {'success': false, 'message': 'Failed to encode Excel file'};
      }
    } catch (e) {
      print('❌ Error exporting tracking data: $e');
      return {'success': false, 'message': 'Error creating Excel file: $e'};
    }
  }

  // ==================== PDF EXPORT ====================
  Future<Map<String, dynamic>> exportToPDF(List<LeadModel> leads) async {
    try {
      print('📄 Starting PDF export for ${leads.length} leads...');

      final pdf = pw.Document();

      // Split leads into chunks of 9 per page (optimized for A4 layout)
      int itemsPerPage = 9;
      int totalPages = (leads.length / itemsPerPage).ceil();

      for (int pageIndex = 0; pageIndex < totalPages; pageIndex++) {
        int startIndex = pageIndex * itemsPerPage;
        int endIndex = (startIndex + itemsPerPage).clamp(0, leads.length);
        List<LeadModel> pageLeads = leads.sublist(startIndex, endIndex);

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(20), // Optimized margins
            build: (pw.Context context) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Header - Only show on first page
                  if (pageIndex == 0) ...[
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.orange800, // Matched Orange Theme
                        borderRadius: pw.BorderRadius.all(
                          pw.Radius.circular(4),
                        ),
                      ),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Leadbook',
                            style: const pw.TextStyle(
                              fontSize: 20,
                              color: PdfColors.white,
                            ),
                          ),
                          pw.Text(
                            'Page ${pageIndex + 1}/$totalPages',
                            style: const pw.TextStyle(
                              fontSize: 12,
                              color: PdfColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(height: 12),

                    // Metadata
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Generated on: ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())}',
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.Text(
                          'Total Record(s): ${leads.length}',
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),

                    pw.Divider(color: PdfColors.grey300),
                    pw.SizedBox(height: 8),
                  ],

                  // Leads List
                  ...pageLeads.map((lead) => _buildPDFLeadItem(lead)),

                  // Footer for current page (minimized bottom spacing)
                  pw.SizedBox(height: 8),
                  pw.Divider(color: PdfColors.grey300),
                  pw.SizedBox(height: 2),
                  pw.Center(
                    child: pw.Text(
                      'Confidential - Internal Use Only',
                      style: const pw.TextStyle(
                        color: PdfColors.grey500,
                        fontSize: 8,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      }

      // Save PDF
      String fileName =
          'LeadBook_Export_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf';
      String outputPath = await _getOutputPath(fileName);

      File file = File(outputPath);
      await file.writeAsBytes(await pdf.save());
      print('✅ PDF file saved: $outputPath');

      return {
        'success': true,
        'filePath': outputPath,
        'fileName': fileName,
        'message': 'PDF file created successfully',
      };
    } catch (e) {
      print('❌ Error exporting to PDF: $e');
      return {'success': false, 'message': 'Error creating PDF file: $e'};
    }
  }

  // Build single lead item for PDF
  pw.Widget _buildPDFLeadItem(LeadModel lead) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(6),
        color: PdfColors.grey50,
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Status Indicator
          pw.Container(
            width: 4,
            height: 25,
            decoration: pw.BoxDecoration(
              color: _getPriorityPDFColor(lead.priority),
              borderRadius: pw.BorderRadius.circular(2),
            ),
          ),
          pw.SizedBox(width: 8),

          // Content
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(lead.name, style: const pw.TextStyle(fontSize: 12)),
                    pw.Text(
                      lead.priority,
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: _getPriorityPDFColor(lead.priority),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '${lead.company} | ${lead.phone}',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey800,
                  ),
                ),
                if (lead.email != null && lead.email!.isNotEmpty)
                  pw.Text(
                    lead.email!,
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey600,
                    ),
                  ),
                if (lead.interests.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 4),
                    child: pw.Text(
                      'Interests: ${lead.interests.join(", ")}',
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper for PDF Colors
  PdfColor _getPriorityPDFColor(String priority) {
    switch (priority) {
      case 'Dealer':
        return PdfColors.green700;
      case 'Retailer':
        return PdfColors.blue700;
      case 'Manufacturer': // Fixed spelling match
        return PdfColors.purple700;
      case 'Distributor':
        return PdfColors.orange700;
      default:
        return PdfColors.grey600;
    }
  }

  // Get output path for file
  Future<String> _getOutputPath(String fileName) async {
    Directory? directory;

    if (Platform.isAndroid) {
      // Use external storage for visibility
      directory = await getExternalStorageDirectory();
      // Fallback if external is null (rare)
      if (directory == null) {
        directory = await getApplicationDocumentsDirectory();
      }
    } else if (Platform.isIOS) {
      directory = await getApplicationDocumentsDirectory();
    } else {
      directory = await getDownloadsDirectory();
    }

    // Fallback logic
    if (directory == null) {
      directory = await getApplicationDocumentsDirectory();
    }

    return '${directory.path}/$fileName';
  }

  // Share file
  Future<void> shareFile(String filePath, String fileName) async {
    try {
      final file = XFile(filePath);
      await Share.shareXFiles(
        [file],
        text: 'Attached is the exported lead data from LeadBook.',
        subject: 'LeadBook Export - $fileName',
      );
      print('✅ File shared successfully');
    } catch (e) {
      print('❌ Error sharing file: $e');
    }
  }
}
