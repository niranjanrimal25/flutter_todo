import 'package:flutter/material.dart';
import '../utils/constants.dart';

class EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const EmptyState({
    super.key,
    this.message = 'No tasks yet.\nTap New task to add your first one.',
    this.icon = Icons.checklist_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedInkOf(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.hairlineOf(context)),
              ),
              child: Icon(
                icon,
                size: 26,
                color: AppColors.faintInkOf(context),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
