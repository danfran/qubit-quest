import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:quantumquiz/theme/qubit_quest_visuals.dart';
import 'package:quantumquiz/widgets/qubit_quest_primitives.dart';

class MasteryActivityHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const MasteryActivityHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isCompleted,
    required this.actions,
  });

  final String title;
  final String subtitle;
  final bool isCompleted;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(88);

  @override
  Widget build(BuildContext context) {
    final pagePadding = MediaQuery.sizeOf(context).width <
            QubitQuestLayout.activityCompactBreakpoint
        ? QubitQuestSpacing.component
        : QubitQuestSpacing.section;
    return AppBar(
      key: const ValueKey('canonical-mastery-header'),
      toolbarHeight: preferredSize.height,
      backgroundColor: QubitQuestColors.background,
      foregroundColor: QubitQuestColors.textPrimary,
      elevation: 0,
      shadowColor: Colors.transparent,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      title: CanonicalMasteryHeaderActionScope(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: QubitQuestLayout.activityMaxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pagePadding),
              child: Row(
                children: [
                  const _CanonicalMasteryBackButton(),
                  const SizedBox(width: QubitQuestSpacing.compact),
                  const _CanonicalMasteryIdentity(),
                  const SizedBox(width: QubitQuestSpacing.regular),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: _MasteryHeaderTitles(
                        title: title,
                        subtitle: subtitle,
                        isCompleted: isCompleted,
                      ),
                    ),
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(width: QubitQuestSpacing.compact),
                    ...actions,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CanonicalMasteryHeaderActionScope extends InheritedWidget {
  const CanonicalMasteryHeaderActionScope({
    super.key,
    required super.child,
  });

  static bool isActive(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<
          CanonicalMasteryHeaderActionScope>() !=
      null;

  @override
  bool updateShouldNotify(CanonicalMasteryHeaderActionScope oldWidget) => false;
}

class _CanonicalMasteryIdentity extends StatelessWidget {
  const _CanonicalMasteryIdentity();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
        child: SizedBox.square(
          key: ValueKey('canonical-mastery-identity'),
          dimension: 28,
          child: Icon(
            Icons.workspace_premium_outlined,
            color: QubitQuestColors.success,
            size: 24,
          ),
        ),
      );
}

class _CanonicalMasteryBackButton extends StatelessWidget {
  const _CanonicalMasteryBackButton();

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return QubitQuestIconAction(
      icon: Icons.arrow_back_rounded,
      tooltip: 'Back',
      onPressed: canPop ? () => Navigator.of(context).maybePop() : null,
    );
  }
}

class ComposerHeader extends StatelessWidget implements PreferredSizeWidget {
  const ComposerHeader({
    super.key,
    required this.compact,
    required this.title,
    required this.subtitle,
    required this.isMastery,
    required this.isCompleted,
    required this.actions,
  });

  final bool compact;
  final String title;
  final String subtitle;
  final bool isMastery;
  final bool isCompleted;
  final List<Widget> actions;

  @override
  Size get preferredSize => Size.fromHeight(compact ? 60 : 56);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: preferredSize.height,
      backgroundColor: LevelHeaderTokens.black,
      leadingWidth: compact ? 42 : 50,
      leading: _LevelHeaderBackButton(compact: compact),
      flexibleSpace: const ColoredBox(color: LevelHeaderTokens.black),
      elevation: 0,
      shadowColor: Colors.transparent,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      titleSpacing: compact ? 0 : 8,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          isMastery
              ? _LevelHeaderMasteryIcon(compact: compact)
              : _LevelHeaderAtomLogo(compact: compact),
          SizedBox(width: compact ? 11 : 12),
          Flexible(
            child: _LevelHeaderTitleBlock(
              compact: compact,
              title: title,
              subtitle: subtitle,
              isCompleted: isCompleted,
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}

class ConceptCheckHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const ConceptCheckHeader({
    super.key,
    required this.compact,
    required this.displayLabel,
    required this.title,
    required this.isMastery,
    required this.isCompleted,
    required this.actions,
  });

  final bool compact;
  final String displayLabel;
  final String title;
  final bool isMastery;
  final bool isCompleted;
  final List<Widget> actions;

  @override
  Size get preferredSize => Size.fromHeight(compact ? 60 : 56);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: preferredSize.height,
      backgroundColor: LevelHeaderTokens.black,
      leadingWidth: compact ? 42 : 50,
      leading: _LevelHeaderBackButton(compact: compact),
      flexibleSpace: const ColoredBox(color: LevelHeaderTokens.black),
      elevation: 0,
      shadowColor: Colors.transparent,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      titleSpacing: compact ? 0 : 8,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          isMastery
              ? _LevelHeaderMasteryIcon(compact: compact)
              : _LevelHeaderAtomLogo(compact: compact),
          SizedBox(width: compact ? 11 : 12),
          Flexible(
            child: _LevelHeaderTitleBlock(
              compact: compact,
              title: displayLabel,
              subtitle: title,
              isCompleted: isCompleted,
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}

class FillGateHeader extends StatelessWidget implements PreferredSizeWidget {
  const FillGateHeader({
    super.key,
    required this.displayLabel,
    required this.title,
    required this.isMastery,
    required this.isCompleted,
  });

  final String displayLabel;
  final String title;
  final bool isMastery;
  final bool isCompleted;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return _CompactLearningHeader(
      displayLabel: displayLabel,
      title: title,
      icon: isMastery
          ? Icons.workspace_premium_outlined
          : Icons.extension_outlined,
      isMastery: isMastery,
      isCompleted: isCompleted,
    );
  }
}

class ReadingHeader extends StatelessWidget implements PreferredSizeWidget {
  const ReadingHeader({
    super.key,
    required this.displayLabel,
    required this.title,
    required this.isMastery,
    required this.isCompleted,
  });

  final String displayLabel;
  final String title;
  final bool isMastery;
  final bool isCompleted;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return _CompactLearningHeader(
      displayLabel: displayLabel,
      title: title,
      icon: isMastery
          ? Icons.workspace_premium_outlined
          : Icons.visibility_outlined,
      isMastery: isMastery,
      isCompleted: isCompleted,
    );
  }
}

class ExperimentHeader extends StatelessWidget implements PreferredSizeWidget {
  const ExperimentHeader({
    super.key,
    required this.displayLabel,
    required this.title,
    required this.isMastery,
    required this.isCompleted,
  });

  final String displayLabel;
  final String title;
  final bool isMastery;
  final bool isCompleted;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return _CompactLearningHeader(
      displayLabel: displayLabel,
      title: title,
      icon:
          isMastery ? Icons.workspace_premium_outlined : Icons.science_outlined,
      isMastery: isMastery,
      isCompleted: isCompleted,
    );
  }
}

class LevelHeaderActionShell extends StatelessWidget {
  const LevelHeaderActionShell({
    super.key,
    required this.child,
    this.size = 44,
    this.subdued = false,
  });

  final Widget child;
  final double size;
  final bool subdued;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: subdued
            ? LevelHeaderTokens.inner.withValues(alpha: 0.54)
            : LevelHeaderTokens.card,
        borderRadius: QubitQuestRadii.control,
        border: Border.all(
          color:
              subdued ? LevelHeaderTokens.borderSoft : LevelHeaderTokens.border,
        ),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

class LevelHeaderAttentionBadge extends StatelessWidget {
  const LevelHeaderAttentionBadge({
    super.key,
    required this.visible,
    required this.child,
  });

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (visible)
          Positioned(
            top: -1,
            right: -1,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: LevelHeaderTokens.yellow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: LevelHeaderTokens.black,
                  width: 1.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class LevelHeaderTokens {
  const LevelHeaderTokens._();

  // Compatibility aliases. QubitQuestColors is the canonical authority.
  static const Color black = QubitQuestColors.background;
  static const Color card = QubitQuestColors.surfaceRaised;
  static const Color inner = QubitQuestColors.surfaceInsetRaised;
  static const Color border = QubitQuestColors.border;
  static const Color borderSoft = QubitQuestColors.borderSoft;
  static const Color cyan = QubitQuestColors.accentInteractive;
  static const Color purple = QubitQuestColors.accentStrong;
  static const Color green = QubitQuestColors.success;
  static const Color yellow = QubitQuestColors.warning;
}

class _CompactLearningHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const _CompactLearningHeader({
    required this.displayLabel,
    required this.title,
    required this.icon,
    required this.isMastery,
    required this.isCompleted,
  });

  final String displayLabel;
  final String title;
  final IconData icon;
  final bool isMastery;
  final bool isCompleted;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF1E1E2C),
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color:
                isMastery ? LevelHeaderTokens.green : const Color(0xFF5D5FE6),
            size: 26,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isCompleted) const _CompletedHeaderLabel(),
                Text(
                  displayLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    height: 1.08,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelHeaderTitleBlock extends StatelessWidget {
  const _LevelHeaderTitleBlock({
    required this.compact,
    required this.title,
    required this.subtitle,
    required this.isCompleted,
  });

  final bool compact;
  final String title;
  final String subtitle;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isCompleted) const _CompletedHeaderLabel(),
        ActivityIdentityTitle(
          title,
          style: TextStyle(
            fontSize: compact ? 16 : 19,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.08,
          ),
        ),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 11 : 12.5,
              fontWeight: FontWeight.w700,
              color: LevelHeaderTokens.purple,
              height: 1.18,
            ),
          ),
      ],
    );
  }
}

class _CompletedHeaderLabel extends StatelessWidget {
  const _CompletedHeaderLabel();

  @override
  Widget build(BuildContext context) {
    return const Text(
      '✓ Completed',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: LevelHeaderTokens.green,
        fontSize: 10,
        fontWeight: FontWeight.w900,
        height: 1.05,
      ),
    );
  }
}

class _LevelHeaderAtomLogo extends StatelessWidget {
  const _LevelHeaderAtomLogo({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 34.0 : 38.0;

    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.asset(
        'assets/images/qubit_quest_atom_logo.svg',
        fit: BoxFit.contain,
        colorFilter: const ColorFilter.mode(
          LevelHeaderTokens.cyan,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}

class _LevelHeaderMasteryIcon extends StatelessWidget {
  const _LevelHeaderMasteryIcon({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 34.0 : 38.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: LevelHeaderTokens.green.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(
          color: LevelHeaderTokens.green.withValues(alpha: 0.44),
        ),
      ),
      child: Icon(
        Icons.workspace_premium_outlined,
        color: LevelHeaderTokens.green,
        size: compact ? 19 : 21,
      ),
    );
  }
}

class _LevelHeaderBackButton extends StatelessWidget {
  const _LevelHeaderBackButton({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!(ModalRoute.of(context)?.canPop ?? false)) {
      return const SizedBox.shrink();
    }

    return IconButton(
      onPressed: () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.arrow_back_rounded),
      iconSize: compact ? 21 : 22,
      color: Colors.white.withValues(alpha: 0.90),
      padding: EdgeInsets.only(left: compact ? 2 : 4),
      splashRadius: 22,
      tooltip: 'Back',
    );
  }
}

/// An activity's identity on one line (v2.6 M12B, M12A-D11): when
/// "Mastery Challenge 12" does not fit at the learner's text size, the
/// shorter "Challenge 12" (or, on the narrowest headers, "#12" beside the
/// Mastery icon) keeps the number visible instead of truncating to
/// "Mastery Ch…". The text scale is never reduced, and the semantics
/// label keeps the full title.
class ActivityIdentityTitle extends StatelessWidget {
  const ActivityIdentityTitle(this.title,
      {super.key, this.textKey, required this.style});

  final String title;
  final TextStyle style;

  /// Key of the rendered [Text].
  final Key? textKey;

  static String shortened(String title) =>
      title.replaceFirst(RegExp(r'^Mastery Challenge '), 'Challenge ');

  /// The shortest form keeps only the number ("#12").
  static String numberOnly(String title) =>
      title.replaceFirst(RegExp(r'^(?:Mastery )?Challenge '), '#');

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      var shown = title;
      if (constraints.hasBoundedWidth) {
        bool fits(String candidate) {
          final painter = TextPainter(
            text: TextSpan(text: candidate, style: style),
            maxLines: 1,
            textScaler: scaler,
            textDirection: direction,
          )..layout();
          final result = painter.width <= constraints.maxWidth;
          painter.dispose();
          return result;
        }

        for (final candidate in [
          title,
          shortened(title),
          numberOnly(title),
        ]) {
          shown = candidate;
          if (fits(candidate)) break;
        }
      }
      return Text(
        shown,
        key: textKey,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        semanticsLabel: title,
        style: style,
      );
    });
  }
}

/// Title and subtitle of the canonical Mastery header within its fixed
/// height (v2.6 M12B, M12A-D11). At large text sizes the full title wraps
/// (up to three lines) rather than truncating to "Mastery Ch…", and the
/// subtitle gives up lines first. Only if the wrapped title cannot fit does
/// it fall back to "Challenge N" or "#N".
class _MasteryHeaderTitles extends StatelessWidget {
  const _MasteryHeaderTitles({
    required this.title,
    required this.subtitle,
    required this.isCompleted,
  });

  final String title;
  final String subtitle;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      const titleStyle = QubitQuestTypography.heading;
      const subtitleStyle = QubitQuestTypography.supporting;
      TextPainter paint(String text, TextStyle style, int? lines) =>
          TextPainter(
            text: TextSpan(text: text, style: style),
            maxLines: lines,
            textScaler: scaler,
            textDirection: direction,
          )..layout(maxWidth: constraints.maxWidth);
      // Height left for text (the completed label takes one line).
      var budget = constraints.hasBoundedHeight
          ? constraints.maxHeight - (isCompleted ? 18 : 0)
          : double.infinity;
      var shown = title;
      var titleLines = 1;
      final oneLine = paint(title, titleStyle, 1);
      if (oneLine.didExceedMaxLines) {
        var wrapped = false;
        for (final lines in const [2, 3]) {
          final painter = paint(title, titleStyle, lines);
          final fits =
              !painter.didExceedMaxLines && painter.height <= budget;
          painter.dispose();
          if (fits) {
            titleLines = lines;
            wrapped = true;
            break;
          }
        }
        if (!wrapped) {
          shown = ActivityIdentityTitle.shortened(title);
          if (paint(shown, titleStyle, 1).didExceedMaxLines) {
            shown = ActivityIdentityTitle.numberOnly(title);
          }
        }
      }
      oneLine.dispose();
      final titlePainter = paint(shown, titleStyle, titleLines);
      budget -= titlePainter.height;
      titlePainter.dispose();
      final subtitleLine = paint('A', subtitleStyle, 1);
      final subtitleLines = subtitle.isEmpty
          ? 0
          : budget.isInfinite
              ? 2
              : (budget / subtitleLine.height).floor().clamp(0, 2);
      subtitleLine.dispose();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isCompleted) const _CompletedHeaderLabel(),
          Text(
            shown,
            key: const ValueKey('canonical-mastery-title'),
            maxLines: titleLines,
            overflow: TextOverflow.ellipsis,
            semanticsLabel: shown == title ? null : title,
            style: titleStyle,
          ),
          if (subtitleLines > 0)
            Text(
              subtitle,
              key: const ValueKey('canonical-mastery-subtitle'),
              maxLines: subtitleLines,
              overflow: TextOverflow.ellipsis,
              style: subtitleStyle,
            ),
        ],
      );
    });
  }
}
