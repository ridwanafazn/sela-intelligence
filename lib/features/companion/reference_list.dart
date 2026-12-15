import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import 'companion_models.dart';
import 'open_reference.dart';

/// Published material behind a reply or an insight.
class ReferenceList extends ConsumerWidget {
  const ReferenceList({super.key, required this.references});

  final List<CompanionReference> references;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.labelSmall?.copyWith(color: AppColors.muted);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 300),
      margin: const EdgeInsets.only(top: 2, bottom: 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outlineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bacaan terkait, ketuk untuk membuka', style: muted),
          for (final item in references)
            InkWell(
              onTap: () => ref.read(openReferenceProvider)(item.url),
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.primaryDeep,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item.byline.isNotEmpty) Text(item.byline, style: muted),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
