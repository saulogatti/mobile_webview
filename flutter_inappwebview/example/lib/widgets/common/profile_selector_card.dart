// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_inappwebview_example/providers/settings_manager.dart';
import 'package:flutter_inappwebview_example/models/settings_profile.dart';
import 'package:flutter_inappwebview_example/utils/responsive_utils.dart';

class ProfileSelectorCard extends StatelessWidget {
  const ProfileSelectorCard({
    super.key,
    required this.onEditSettingsProfile,
    this.compact = false,
  });

  final VoidCallback onEditSettingsProfile;

  /// When true, displays a more compact layout suitable for embedding
  /// in constrained spaces (e.g., below WebView)
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    return Consumer<SettingsManager>(
      builder: (context, settingsManager, _) {
        if (settingsManager.isLoading) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final padding = compact
            ? const EdgeInsets.all(8)
            : isMobile
            ? const EdgeInsets.all(12)
            : const EdgeInsets.all(16);
        final margin = compact
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
            : isMobile
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
            : null;

        return Card(
          margin: margin,
          child: Padding(
            key: const Key('profile-selector-card-padding'),
            padding: padding,
            child: _buildSettingsProfileRow(context, settingsManager),
          ),
        );
      },
    );
  }

  Widget _buildSettingsProfileRow(
    BuildContext context,
    SettingsManager settingsManager,
  ) {
    final current = settingsManager.currentProfile;
    final isMobile = context.isMobile;
    final titleFontSize = compact ? 12.0 : (isMobile ? 13.0 : 14.0);
    final labelFontSize = compact ? 11.0 : (isMobile ? 12.0 : 13.0);
    final iconSize = compact ? 18.0 : (isMobile ? 20.0 : 24.0);
    final iconConstraints = compact
        ? const BoxConstraints(minWidth: 32, minHeight: 32)
        : isMobile
        ? const BoxConstraints(minWidth: 40, minHeight: 40)
        : null;
    final contentPadding = compact
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 8)
        : isMobile
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$InAppWebView Settings',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: titleFontSize,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String?>(
                isExpanded: true,
                value: settingsManager.currentProfileId,
                decoration: InputDecoration(
                  labelText: 'Settings Profile',
                  border: const OutlineInputBorder(),
                  isDense: true,
                  contentPadding: contentPadding,
                  labelStyle: TextStyle(fontSize: labelFontSize),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Default Settings'),
                  ),
                  ...settingsManager.profiles.map(
                    (profile) => DropdownMenuItem(
                      value: profile.id,
                      child: Text(profile.name),
                    ),
                  ),
                ],
                onChanged: (value) async {
                  if (value == null) {
                    await settingsManager.resetToDefaults();
                  } else {
                    await settingsManager.loadProfile(value);
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit settings profile',
              constraints: iconConstraints,
              iconSize: iconSize,
              onPressed: onEditSettingsProfile,
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Delete selected profile',
              constraints: iconConstraints,
              iconSize: iconSize,
              onPressed: current == null
                  ? null
                  : () => _confirmDeleteSettingsProfile(context, current),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _confirmDeleteSettingsProfile(
    BuildContext context,
    SettingsProfile profile,
  ) async {
    final shouldDelete = await _confirmDialog(
      context,
      title: 'Delete Settings Profile',
      message: 'Delete "${profile.name}"?',
    );
    if (shouldDelete) {
      await context.read<SettingsManager>().deleteProfile(profile.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted profile "${profile.name}"')),
        );
      }
    }
  }

  Future<bool> _confirmDialog(
    BuildContext context, {
    required String title,
    required String message,
  }) async {
    return (await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        )) ??
        false;
  }
}
