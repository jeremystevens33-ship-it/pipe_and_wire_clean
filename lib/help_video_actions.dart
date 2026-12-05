import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Add screen-specific watch URLs here as the walkthroughs are published.
/// Until then every help link intentionally opens the channel.
const screenWalkthroughVideos = <String, String>{};
const pipeAndWireYouTubeChannel = 'https://www.youtube.com/@pipeandwire';

Uri walkthroughDestination(String screen) =>
    Uri.parse(screenWalkthroughVideos[screen] ?? pipeAndWireYouTubeChannel);

class HelpVideoActions extends StatelessWidget {
  final String screen;
  final VoidCallback onClose;
  const HelpVideoActions(
      {super.key, required this.screen, required this.onClose});

  Future<void> _open(BuildContext context) async {
    for (final mode in [
      LaunchMode.externalApplication,
      LaunchMode.platformDefault
    ]) {
      try {
        if (await launchUrl(walkthroughDestination(screen), mode: mode)) return;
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
  Widget build(BuildContext context) =>
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(
            child: Tooltip(
                message: '$screen walkthrough · opens our channel for now',
                child: TextButton.icon(
                    key: ValueKey('help-youtube-$screen'),
                    onPressed: () => _open(context),
                    icon: const Icon(Icons.play_circle_fill,
                        color: Colors.redAccent),
                    label: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('YouTube',
                              style: TextStyle(color: Colors.redAccent)),
                          if (!screenWalkthroughVideos.containsKey(screen))
                            const Text('Walkthrough coming soon',
                                style: TextStyle(
                                    color: Colors.white60, fontSize: 10)),
                        ])))),
        TextButton(
            onPressed: onClose,
            child: const Text('OK', style: TextStyle(color: Colors.redAccent))),
      ]);
}
