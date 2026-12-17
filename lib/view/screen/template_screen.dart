import 'package:flutter/material.dart';

abstract class TemplateScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: ColoredBox(
        color: const Color(0xFFF0EDF8),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentWidth),
              child: Material(
                color: Theme.of(context).colorScheme.surface,
                child: SizedBox.expand(child: buildBody(context)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double get maxContentWidth => 640;

  AppBar _buildAppBar(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Widget? leading = getLeading(context);
    return AppBar(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: theme.textTheme.titleLarge?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w700,
      ),
      title: DefaultTextStyle.merge(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: title,
      ),
      leading: leading,
      leadingWidth: leading == null ? null : 56,
      titleSpacing: leading == null ? 20 : 4,
      actions: getAppBarActions(context),
      actionsPadding: const EdgeInsets.only(right: 12),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(7),
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Divider(height: 1, color: colors.outlineVariant),
        ),
      ),
    );
  }

  Widget get title;

  Widget? get leading => Center(
        child: Image.asset('images/my-budget-logo.png', width: 34, height: 34),
      );

  Widget? getLeading(BuildContext context) => leading;

  Widget buildBody(BuildContext context);

  List<Widget> getAppBarActions(BuildContext context) => <Widget>[];

  Widget buildAddAction(
    BuildContext context, {
    required String label,
    required VoidCallback onPressed,
  }) {
    if (MediaQuery.sizeOf(context).width >=
        MediaQuery.textScalerOf(context).scale(560)) {
      return FilledButton.tonalIcon(
        onPressed: onPressed,
        icon: const Icon(Icons.add),
        label: Text(label),
      );
    }
    return IconButton.filledTonal(
      tooltip: label,
      onPressed: onPressed,
      icon: const Icon(Icons.add),
    );
  }
}
