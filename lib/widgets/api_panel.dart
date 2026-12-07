import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import 'module_state.dart';

class ApiPanel<T> extends StatefulWidget {
  const ApiPanel({
    super.key,
    required this.load,
    required this.builder,
    this.isEmpty,
    this.errorAction,
    this.emptyMessage = 'Belum ada data.',
  }) : assert(load != null),
       future = null,
       onRetry = null;

  const ApiPanel.fromFuture({
    super.key,
    required this.future,
    required this.onRetry,
    required this.builder,
    this.isEmpty,
    this.errorAction,
    this.emptyMessage = 'Belum ada data.',
  }) : assert(future != null && onRetry != null),
       load = null;

  final Future<T> Function()? load;
  final Future<T>? future;
  final VoidCallback? onRetry;
  final Widget Function(T) builder;
  final bool Function(T)? isEmpty;
  final Widget? Function(ApiException)? errorAction;
  final String emptyMessage;

  @override
  State<ApiPanel<T>> createState() => _ApiPanelState<T>();
}

class _ApiPanelState<T> extends State<ApiPanel<T>> {
  late Future<T> _result = widget.load!();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: widget.future ?? _result,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Semantics(
            liveRegion: true,
            child: const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Memuat data…'),
                    SizedBox(height: AppSpacing.md),
                    LinearProgressIndicator(),
                  ],
                ),
              ),
            ),
          );
        }

        final error = snapshot.error;
        if (error != null) {
          return ModuleState(
            icon: Icons.error_outline,
            message: error is ApiException
                ? error.message
                : 'Data dari backend belum bisa dimuat.',
            isError: true,
            action:
                (error is ApiException
                    ? widget.errorAction?.call(error)
                    : null) ??
                OutlinedButton.icon(
                  onPressed:
                      widget.onRetry ??
                      () {
                        final result = widget.load!();
                        setState(() {
                          _result = result;
                        });
                      },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
          );
        }
        final data = snapshot.data as T;
        if (widget.isEmpty?.call(data) ?? false) {
          return ModuleState(
            icon: Icons.inbox_outlined,
            message: widget.emptyMessage,
          );
        }
        return widget.builder(data);
      },
    );
  }
}
