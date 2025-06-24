import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/providers/user_provider.dart';
import 'package:expense_tracker_aapp/utils/image_utils.dart';
import 'dart:ui';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final double? elevation;

  const CustomAppBar({
    Key? key,
    required this.title,
    this.showBack = false,
    this.onBack,
    this.actions,
    this.backgroundColor,
    this.elevation,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AppBar(
          leading: showBack
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios),
                  onPressed: onBack ?? () => Navigator.of(context).pop(),
                )
              : null,
          title: Text(
            title,
            style: Theme.of(context).appBarTheme.titleTextStyle ?? const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          backgroundColor: (backgroundColor ?? Theme.of(context).appBarTheme.backgroundColor)?.withOpacity(0.4),
          foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
          elevation: elevation ?? 0,
          actions: [
            ...?actions,
            Consumer<UserProvider>(
              builder: (context, userProvider, _) => Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                  backgroundImage: ImageUtils.getImageProvider(userProvider.avatarUrl),
                  child: userProvider.avatarUrl == null
                      ? Icon(
                          Icons.person,
                          color: Theme.of(context).colorScheme.onSecondaryContainer,
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
} 