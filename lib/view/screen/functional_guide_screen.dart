import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'template_screen.dart';

const String _guidePath = 'docs/functional-guide.md';
final Uri _repositoryGuide = Uri.parse(
  'https://github.com/Jifflis/myBudget-flutter-app/blob/develop/$_guidePath',
);

class FunctionalGuideScreen extends TemplateScreen {
  @override
  Widget get title => const Text('My Budgeter guide');

  @override
  Widget getLeading(BuildContext context) => const BackButton();

  @override
  Widget buildBody(BuildContext context) => const _GuideContents();
}

class _GuideContents extends StatefulWidget {
  const _GuideContents();

  @override
  State<_GuideContents> createState() => _GuideContentsState();
}

class _GuideContentsState extends State<_GuideContents> {
  late Future<String> _guide = rootBundle.loadString(_guidePath);
  final Map<String, GlobalKey> _anchors = <String, GlobalKey>{};

  Future<void> _openLink(String? href) async {
    if (href == null) {
      return;
    }
    final Uri? link = Uri.tryParse(href);
    if (link == null) {
      return;
    }
    if (href.startsWith('#')) {
      final BuildContext? section = _anchors[link.fragment]?.currentContext;
      if (section != null) {
        await Scrollable.ensureVisible(
          section,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    final Uri destination = _repositoryGuide.resolveUri(link);
    if (destination.scheme != 'https') {
      return;
    }
    try {
      if (await launchUrl(destination, mode: LaunchMode.externalApplication)) {
        return;
      }
    } on PlatformException catch (_) {
      // Report browser launch failures on the guide screen.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        future: _guide,
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () {
                  setState(() => _guide = rootBundle.loadString(_guidePath));
                },
                child: const Text('Could not load the guide. Retry'),
              ),
            );
          }

          final String? guide = snapshot.data;
          if (guide == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final List<String> sections = guide.split(RegExp(r'\n(?=## )'));
          final MarkdownStyleSheet style =
              MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
            blockSpacing: 12,
          );
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final String section in sections)
                  Padding(
                    key: _sectionKey(section),
                    padding: const EdgeInsets.only(bottom: 20),
                    child: MarkdownBody(
                      data: section,
                      styleSheet: style,
                      onTapLink: (_, String? href, __) => _openLink(href),
                    ),
                  ),
              ],
            ),
          );
        },
      );

  Key? _sectionKey(String section) {
    if (!section.startsWith('## ')) {
      return null;
    }
    final String heading = section.substring(3, section.indexOf('\n'));
    final String anchor = heading
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 -]'), '')
        .replaceAll(' ', '-');
    return _anchors.putIfAbsent(anchor, GlobalKey.new);
  }
}
