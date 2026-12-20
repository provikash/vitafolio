import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/features/home/widgets/greeting_section.dart';

class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({
    super.key,
    this.profileButtonKey,
  });

  final Key? profileButtonKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GreetingSection(profileButtonKey: profileButtonKey),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
