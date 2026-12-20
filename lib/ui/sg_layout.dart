/// Layouts that adapt to the device (Tier 1).
///
/// * Tablet (shortest side 600 or more): the map on the left and the sheet as
///   a 440 panel on the right when the window is 900 wide or more; narrower
///   (portrait) the map is full-bleed with the sheet centred at 560
///   ([SgMapSplit]).
/// * Phone: the sheet over or under the map, and it scrolls when it is taller
///   than the room it has (landscape, a 1.3x text size) ([SgScrollingSheet]).
/// * Screens without a map keep a readable width on a tablet
///   ([SgReadableWidth]).
library;

import 'package:flutter/material.dart';

import 'sg_text.dart';
import 'sg_tokens.dart';

/// The width of the sheet panel on a tablet.
const double kSgTabletPanel = 440;

/// The map (with whatever floats over it) beside a 440 panel holding the
/// sheet. The panel scrolls.
class SgMapSplit extends StatelessWidget {
  const SgMapSplit({super.key, required this.map, required this.sheet});

  final Widget map;
  final Widget sheet;

  /// Below this width (a portrait tablet) a 440 panel would leave the map a
  /// sliver, so the map stays full-bleed and the sheet is centred over it.
  static const double sideBySideFrom = 900;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth < sideBySideFrom) {
        return Stack(
          children: [
            Positioned.fill(child: map),
            Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: SgLayout.current.maxContentWidth,
                  maxHeight: box.maxHeight * 0.7,
                ),
                child: SingleChildScrollView(child: sheet),
              ),
            ),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: map),
          SizedBox(
            width: kSgTabletPanel,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: SgColors.bg100,
                border: Border(left: BorderSide(color: SgColors.line)),
              ),
              child: SafeArea(
                left: false,
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: sheet,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// A bottom sheet that never overflows: at most [maxFraction] of the height
/// it is given (the rest stays map), scrolling inside when its content is
/// taller.
class SgScrollingSheet extends StatelessWidget {
  const SgScrollingSheet({
    super.key,
    required this.child,
    this.maxFraction = 0.88,
  });

  final Widget child;
  final double maxFraction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: box.maxHeight * maxFraction),
      child: SingleChildScrollView(child: child),
    ),
  );
}

/// Centres a list-style screen at a readable width on a tablet; a phone uses
/// its full width. Only the width is centred: the height is the child's, so a
/// sheet placed at the bottom stays at the bottom.
class SgReadableWidth extends StatelessWidget {
  const SgReadableWidth({super.key, required this.child, this.maxWidth});

  final Widget child;

  /// Defaults to the size class's content width (560 on a tablet).
  final double? maxWidth;

  @override
  Widget build(BuildContext context) => sgIsTablet(context)
      ? Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth ?? SgLayout.of(context).maxContentWidth,
            ),
            child: child,
          ),
        )
      : child;
}

/// A scrolling list that fades out at the bottom edge while more of it is
/// below, so a clipped next card reads as "scroll for more". Used inside a
/// sheet whose footer stays pinned.
class SgFadingList extends StatefulWidget {
  const SgFadingList({super.key, required this.children, this.revealKey});

  final List<Widget> children;

  /// A descendant's key to scroll into view when the list first shows (the
  /// selected card), so it is never the one hidden below the fold.
  final Key? revealKey;

  @override
  State<SgFadingList> createState() => _SgFadingListState();
}

class _SgFadingListState extends State<SgFadingList> {
  final _controller = ScrollController();
  bool _more = false;

  void _measure() {
    if (!_controller.hasClients) return;
    final more = _controller.position.extentAfter > 1;
    if (more != _more) setState(() => _more = more);
  }

  Element? _find(Element root, Key key) {
    Element? hit;
    void visit(Element e) {
      if (hit != null) return;
      if (e.widget.key == key) {
        hit = e;
        return;
      }
      e.visitChildren(visit);
    }

    root.visitChildren(visit);
    return hit;
  }

  void _reveal() {
    final key = widget.revealKey;
    if (key == null || !mounted) return;
    final e = _find(context as Element, key);
    final box = e?.renderObject;
    if (e == null || box is! RenderBox || !_controller.hasClients) return;
    // Only move when the card is not already fully on screen.
    final view = context.findRenderObject();
    if (view is RenderBox) {
      final item = box.localToGlobal(Offset.zero) & box.size;
      final area = view.localToGlobal(Offset.zero) & view.size;
      if (item.top >= area.top && item.bottom <= area.bottom) return;
    }
    Scrollable.ensureVisible(e, alignment: 0.15, duration: Duration.zero);
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_measure);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void didUpdateWidget(SgFadingList old) {
    super.didUpdateWidget(old);
    if (old.revealKey != widget.revealKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [SgColors.ink, SgColors.ink, SgColors.ink.withValues(alpha: 0)],
        stops: [0, _more ? (1 - 40 / rect.height).clamp(0.0, 1.0) : 1, 1],
      ).createShader(rect),
      child: ListView(
        controller: _controller,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: widget.children,
      ),
    );
  }
}
