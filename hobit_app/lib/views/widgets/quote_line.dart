import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/screen_fit.dart';
import '../../services/quote_service.dart';
import '../../viewmodels/quote_viewmodel.dart';

/// "Quote of the day", drawn inside the green progress card (light text).
/// It owns its own view model, so it can be dropped into any screen.
class QuoteLine extends StatelessWidget {
  const QuoteLine({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => QuoteViewModel(QuoteService())..load(),
      child: const _QuoteBody(),
    );
  }
}

class _QuoteBody extends StatelessWidget {
  const _QuoteBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<QuoteViewModel>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1, color: Colors.white24),
        SizedBox(height: context.fit(12, 8)),
        if (vm.status == QuoteStatus.loading)
          const Row(
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70),
              ),
              SizedBox(width: 10),
              Text(
                "Loading today's quote...",
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  label: 'Quote of the day: ${vm.quote.text}, ${vm.quote.author}',
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '"${vm.quote.text}"',
                          style: TextStyle(
                            fontSize: context.fit(13, 12),
                            fontStyle: FontStyle.italic,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: context.fit(4, 2)),
                        Text(
                          vm.status == QuoteStatus.offline
                              ? '- ${vm.quote.author} (offline)'
                              : '- ${vm.quote.author}',
                          style: const TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (vm.status == QuoteStatus.offline)
                IconButton(
                  tooltip: 'Try again',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: const Icon(Icons.refresh, size: 18, color: Colors.white70),
                  onPressed: vm.load,
                ),
            ],
          ),
      ],
    );
  }
}
