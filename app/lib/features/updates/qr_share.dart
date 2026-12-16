import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// Shows one or more QR codes full screen. With several, they take turns so
/// another phone can scan them all; each code stands alone, in any order.
Future<void> showQr(BuildContext context, {required List<String> frames, required String title, String? warning}) => Navigator.push(
  context,
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => QrSharePage(frames: frames, title: title, warning: warning),
  ),
);

class QrSharePage extends StatefulWidget {
  final List<String> frames;
  final String title;

  /// A red line under the code, for codes that must stay private.
  final String? warning;
  const QrSharePage({super.key, required this.frames, required this.title, this.warning});

  @override
  State<QrSharePage> createState() => _QrSharePageState();
}

class _QrSharePageState extends State<QrSharePage> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.frames.length > 1) {
      _timer = Timer.periodic(const Duration(milliseconds: 1600), (_) => setState(() => _i = (_i + 1) % widget.frames.length));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.frames.length;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(tooltip: t('Close'), icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        title: Text(t('Share by QR')),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(widget.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleLarge),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, c) {
                    final size = c.maxWidth.clamp(200.0, 360.0);
                    return Semantics(
                      label: t('QR code'),
                      child: QrImageView(
                        data: widget.frames[_i],
                        size: size,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF111418)),
                        dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF111418)),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                if (n > 1) ...[Text('${_i + 1} / $n', style: metaStyle(color: K.onSurfaceVariant, size: 13)), const SizedBox(height: 8)],
                Text(
                  n > 1 ? t('Keep scanning until all {n} are in.', {'n': n}) : t('Scan with Sanad on another phone. No signal needed.'),
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: K.onSurfaceVariant),
                ),
                if (widget.warning != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: K.red.withValues(alpha: 0.08), borderRadius: K.r16),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_rounded, color: K.red),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.warning!,
                            style: const TextStyle(fontFamily: K.font, fontWeight: FontWeight.w600, color: K.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
