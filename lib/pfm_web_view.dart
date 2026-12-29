import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:pfm_sdk_flutter/model/pfm_sdk_params.dart';
import 'package:pfm_sdk_flutter/view/pfm_in_app_web_view_helper.dart';
import 'package:flutter/material.dart';

import 'pfm_sdk_manager.dart';

class PFMSDKLauncher extends StatefulWidget {
  const PFMSDKLauncher(
      {super.key,
      required this.equalSDKConfig,
      required this.onClosed,
      required this.onError});

  final PFMSDKConfig equalSDKConfig;
  final Function(dynamic) onClosed;
  final Function(dynamic) onError;

  @override
  State<PFMSDKLauncher> createState() => _PFMSDKLauncherState();
}

class _PFMSDKLauncherState extends State<PFMSDKLauncher> {
  // Created ONCE in initState. Previously the future was built inline inside
  // build(), so every rebuild (keyboard close after OTP autofill, notification
  // shade pull-down, app resume) re-ran getGatewayURL and recreated the WebView
  // from scratch — bouncing the user out of an in-progress consent back to the
  // PFM dashboard. Memoizing it keeps the WebView mounted across rebuilds.
  late final Future<String?> _gatewayUrlFuture;

  @override
  void initState() {
    super.initState();
    _enableWebContentsDebugging();
    _gatewayUrlFuture = PFMSDKManager().getGatewayURL(
      widget.equalSDKConfig,
      (v) {
        widget.onError(v.toJson());
        if (mounted) Navigator.pop(context);
      },
    );
  }

  void _enableWebContentsDebugging() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      InAppWebViewController.setWebContentsDebuggingEnabled(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<String?>(
        future: _gatewayUrlFuture,
        builder: (_, snapShot) {
          switch (snapShot.connectionState) {
            case ConnectionState.none:
            case ConnectionState.waiting:
            case ConnectionState.active:
              return const Center(
                child: CircularProgressIndicator(),
              );
            case ConnectionState.done:
              return PFMInAppWebViewWidget(
                key: const ValueKey('pfm_webview'),
                initialUrl: snapShot.data ?? '',
                onClosed: widget.onClosed,
                onError: widget.onError,
              );
          }
        },
      ),
    );
  }
}
