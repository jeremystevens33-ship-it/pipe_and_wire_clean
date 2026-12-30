import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Only add direct links here once the walkthroughs are published.
const screenWalkthroughVideos = <String, String>{};

class HelpVideoActions extends StatelessWidget {
  final String screen;
  final VoidCallback onClose;
  const HelpVideoActions(
      {super.key, required this.screen, required this.onClose});

  Future<void> _open(BuildContext context, Uri video) async {
    for (final mode in [
      LaunchMode.externalApplication,
      LaunchMode.platformDefault
    ]) {
      try {
        if (await launchUrl(video, mode: mode)) return;
      } catch (_) {
        // The browser can still handle the link if the YouTube app cannot.
      }
    }
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
          content: Text('Could not open YouTube. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = screenWalkthroughVideos[screen];
    final close = TextButton(
      onPressed: onClose,
      child: const Text('OK', style: TextStyle(color: Colors.redAccent)),
    );
    if (video == null) return close;

    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(
        child: TextButton.icon(
          key: ValueKey('help-youtube-$screen'),
          onPressed: () => _open(context, Uri.parse(video)),
          icon: const Icon(Icons.play_circle_fill, color: Colors.redAccent),
          label: const Text('YouTube', style: TextStyle(color: Colors.redAccent)),
        ),
      ),
      close,
    ]);
  }
}
