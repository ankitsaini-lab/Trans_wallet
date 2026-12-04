import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:transwallet/products/Recharge%20and%20Bills/theme.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:transwallet/widgets/app_bar_back_button.dart';
import 'package:transwallet/widgets/constsize.dart';

class PdfViewerScreen extends StatefulWidget {
  final String? pdfUrl;
  final String? filePath;
  final String title;

  const PdfViewerScreen({
    super.key,
    this.pdfUrl,
    this.filePath,
    required this.title,
  }) : assert(pdfUrl != null || filePath != null);

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final PdfViewerController _pdfViewerController = PdfViewerController();
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    developer.log(
      "PdfViewerScreen Opened => url: ${widget.pdfUrl}, file: ${widget.filePath}",
    );
  }

  Future<void> _shareFile() async {
    final path = widget.filePath;
    if (path == null || path.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path)],
        subject: widget.title,
      ),
    );
  }

  @override
  void dispose() {
    _pdfViewerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: appBarGradient),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: context.responsive(60),
        leading: const AppBarBackButton(),
        centerTitle: true,
        title: Text(
          widget.title,
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: context.responsive(18),
            letterSpacing: 0,
          ),
        ),
        actions: [
          if (widget.filePath != null && widget.filePath!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.share_rounded, color: Colors.black),
              tooltip: 'Share / Save',
              onPressed: _shareFile,
            ),
        ],
      ),
      body: Stack(
        children: [
          if (_errorMessage == null)
            (widget.filePath != null && widget.filePath!.isNotEmpty)
                ? SfPdfViewer.file(
                    File(widget.filePath!),
                    controller: _pdfViewerController,
                    onDocumentLoaded: (PdfDocumentLoadedDetails details) {
                      developer.log("PDF File Loaded Successfully");
                      setState(() {
                        _isLoading = false;
                      });
                    },
                    onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
                      developer.log("PDF File Load Failed: ${details.description}");
                      setState(() {
                        _isLoading = false;
                        _errorMessage = details.description;
                      });
                    },
                  )
                : SfPdfViewer.network(
                    widget.pdfUrl!,
                    controller: _pdfViewerController,
                    onDocumentLoaded: (PdfDocumentLoadedDetails details) {
                      developer.log("PDF Document Loaded Successfully");
                      setState(() {
                        _isLoading = false;
                      });
                    },
                    onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
                      developer.log("PDF Document Load Failed: ${details.description}");
                      setState(() {
                        _isLoading = false;
                        _errorMessage = details.description;
                      });
                    },
                  ),
          if (_isLoading && _errorMessage == null)
            const Center(
              child: CircularProgressIndicator(
                color: primaryRed,
              ),
            ),
          if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Failed to Load PDF Document",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _isLoading = true;
                          _errorMessage = null;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text("Retry"),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
