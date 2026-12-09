import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../cubit/assets_cubit.dart';

class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('assets.scan_qr'.tr()),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.flash_on_outlined),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.secondary,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.trim().isEmpty) return;

    final assetId = _extractAssetId(raw.trim());
    final assets = context.read<AssetsCubit>().state.assets;
    final exists = assets.any((a) => a.id == assetId);

    _handled = true;
    if (exists) {
      context.pushReplacement(
        RouteConstants.assetDetail.replaceFirst(':id', assetId),
      );
    } else {
      context.showErrorSnackBar('assets.qr_not_found'.tr());
      Future<void>.delayed(const Duration(seconds: 2), () {
        if (mounted) _handled = false;
      });
    }
  }

  String _extractAssetId(String raw) {
    if (raw.startsWith(AppConstants.qrPrefix)) {
      return raw.substring(AppConstants.qrPrefix.length);
    }
    return raw;
  }
}
