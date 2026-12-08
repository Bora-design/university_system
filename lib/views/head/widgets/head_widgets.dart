import 'package:flutter/material.dart';
import 'package:ums_app/core/app_theme.dart';

const headBorderColor = Color(0xFFE3ECE6);

class HeadAvatar extends StatelessWidget {
  final String name;
  final double radius;

  const HeadAvatar(this.name, {super.key, this.radius = 18});

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primaryLight,
      child: Text(
        initial,
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.9,
        ),
      ),
    );
  }
}

class HeadCenteredMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  const HeadCenteredMessage({
    super.key,
    required this.icon,
    required this.text,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.textGrey),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textGrey),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Shared layout of the read-only list pages:
// wide screens = white card with a table, narrow screens = cards.
class HeadListLayout extends StatelessWidget {
  final String searchHint;
  final ValueChanged<String> onSearch;
  final VoidCallback onRefresh;
  final String countLabel;
  final bool isLoading;
  final String? error;
  final int itemCount;
  final String emptyText;
  final IconData emptyIcon;
  final Widget? extra;
  final Widget tableHeader;
  final IndexedWidgetBuilder rowBuilder;
  final IndexedWidgetBuilder cardBuilder;

  const HeadListLayout({
    super.key,
    required this.searchHint,
    required this.onSearch,
    required this.onRefresh,
    required this.countLabel,
    required this.isLoading,
    required this.error,
    required this.itemCount,
    required this.emptyText,
    required this.emptyIcon,
    required this.tableHeader,
    required this.rowBuilder,
    required this.cardBuilder,
    this.extra,
  });

  Widget _toolbar(bool isWide) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: onSearch,
            decoration: InputDecoration(
              hintText: searchHint,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
        ),
        if (isWide) ...[
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              countLabel,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
        const SizedBox(width: 8),
        isLoading
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              )
            : IconButton(
                tooltip: 'Refresh',
                onPressed: onRefresh,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.primary,
                ),
              ),
      ],
    );
  }

  Widget _body(bool isWide) {
    if (isLoading && itemCount == 0) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null && itemCount == 0) {
      return HeadCenteredMessage(
        icon: Icons.cloud_off_rounded,
        text: error!,
        onRetry: onRefresh,
      );
    }
    if (itemCount == 0) {
      return HeadCenteredMessage(icon: emptyIcon, text: emptyText);
    }

    if (!isWide) {
      return ListView.separated(
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: cardBuilder,
      );
    }

    return Column(
      children: [
        tableHeader,
        const Divider(height: 1, color: headBorderColor),
        Expanded(
          child: ListView.separated(
            itemCount: itemCount,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: headBorderColor),
            itemBuilder: rowBuilder,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;

        if (isWide) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: headBorderColor),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _toolbar(true),
                  ),
                  if (extra != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: extra,
                    ),
                  const Divider(height: 1, color: headBorderColor),
                  Expanded(child: _body(true)),
                ],
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              _toolbar(false),
              if (extra != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: extra,
                ),
              const SizedBox(height: 12),
              Expanded(child: _body(false)),
            ],
          ),
        );
      },
    );
  }
}