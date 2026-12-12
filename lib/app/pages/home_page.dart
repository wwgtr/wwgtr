// ignore_for_file: lines_longer_than_80_chars (will refactor soon)

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:my_quran/app/pages/islamic_hub_page.dart';
import 'package:my_quran/app/pages/memorization_page.dart';
import 'package:my_quran/app/pages/notes_screen.dart';
import 'package:my_quran/app/pages/tajweed_guide_page.dart';
import 'package:my_quran/app/widgets/overlay.dart';

import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'package:my_quran/app/pages/bookmarks_screen.dart';
import 'package:my_quran/app/services/bookmark_service.dart';
import 'package:my_quran/app/services/notes_service.dart';
import 'package:my_quran/app/services/hijri_calendar_service.dart';
import 'package:my_quran/app/widgets/auto_scroll_sheet.dart';
import 'package:my_quran/app/widgets/settings/settings_screen.dart';
import 'package:my_quran/app/widgets/tech_castle_dialog.dart';
import 'package:my_quran/app/widgets/whats_new_dialog.dart';
import 'package:my_quran/app/quran_page_text_cache.dart';
import 'package:my_quran/app/settings_controller.dart';
import 'package:my_quran/app/tajweed.dart';
import 'package:my_quran/app/font_size_controller.dart';
import 'package:my_quran/app/services/reading_position_service.dart';
import 'package:my_quran/app/services/reading_position_bookmarks_service.dart';
import 'package:my_quran/app/services/reading_stats_service.dart';
import 'package:my_quran/app/services/reading_session_tracker.dart';
import 'package:my_quran/app/services/recitation_player_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/widgets/navigation_sheet.dart';
import 'package:my_quran/app/widgets/recitation_bar.dart';
import 'package:my_quran/app/widgets/reciter_picker_sheet.dart';
import 'package:my_quran/app/widgets/verse_menu_dialog.dart';
import 'package:my_quran/app/widgets/verse_tafsir_sheet.dart';
import 'package:my_quran/app/widgets/search_sheet.dart';
import 'package:my_quran/app/widgets/pinned_header.dart';
import 'package:my_quran/quran/quran.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

enum _ReaderMenuAction {
  notes,
  hub,
  toggleTheme,
  nightReading,
  savePosition,
  savedPositions,
  themePicker,
  tajweedGuide,
  settings,
}

class HomePage extends StatefulWidget {
  const HomePage({
    required this.settingsController,
    this.initialPosition,
    super.key,
  });

  final ReadingPosition? initialPosition;
  final SettingsController settingsController;

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> with WidgetsBindingObserver {
  late final ValueNotifier<({int surah, int verse})?> _highlightedVerseNotifier;

  final ItemScrollController _itemScrollController = ItemScrollController();
  final ScrollOffsetController _scrollOffsetController =
      ScrollOffsetController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  /// Key attached to an inline sentinel [WidgetSpan] at the highlighted verse.
  /// Used by [Scrollable.ensureVisible] to scroll to the verse's exact pixel
  /// position, which is accurate regardless of font size.
  final GlobalKey _highlightedBlockKey = GlobalKey();

  late final FontSizeController _fontSizeController = FontSizeController();

  late final RecitationPlayerService _recitation =
      RecitationPlayerService.instance;

  double _scaleFactor = 1;
  double _baseScale = 1;

  late final ValueNotifier<ReadingPosition> _currentPositionNotifier;
  late final _pageController = PageController(
    initialPage: (widget.initialPosition?.pageNumber ?? 1) - 1,
  );

  /// Used to keep track of current scroll mode
  late bool _isHorizontalScrolling =
      widget.settingsController.isHorizontalScrolling;

  ReaderTint _lastReaderTint = ReaderTint.theme;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    Quran.instance.data.addListener(_onQuranDataChanged);
    _currentPositionNotifier = ValueNotifier(
      widget.initialPosition ??
          const ReadingPosition(
            pageNumber: 1,
            surahNumber: 1,
            verseNumber: 1,
            juzNumber: 1,
            hizbNumber: 1,
            hizbQuarter: 1,
          ),
    );
    _highlightedVerseNotifier = ValueNotifier(
      widget.initialPosition != null
          ? (
              surah: widget.initialPosition!.surahNumber,
              verse: widget.initialPosition!.verseNumber,
            )
          : null,
    );

    _itemPositionsListener.itemPositions.addListener(_onScrollUpdate);
    _lastReaderTint = widget.settingsController.readerTint;
    widget.settingsController.addListener(_onScrollingModeChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await WhatsNewDialog.showIfNeeded(context);
      if (!mounted) return;
      await TechCastleDialog.showIfNeeded(context);
    });
    unawaited(_loadHijriDate());
    _fontSizeController.addListener(() => setState(() {}));
    _recitation.addListener(_onRecitationChanged);
    _recitation.currentVerse.addListener(_onRecitationVerse);
    unawaited(_recitation.init());
    ReadingSessionTracker.instance.attach();
  }

  late final ValueNotifier<int> bookmarkRevision = ValueNotifier(0);
  bool _isLandscape = false;
  bool _showHeader = true;
  ResolvedHijri? _todayHijri;

  /// Height of the hijri bar pinned under the app bar as a `PreferredSize`.
  static const double _hijriBarHeight = 28;

  /// Height of the pinned reading-info header.
  static const double _infoHeaderHeight = 35;

  double get _effectiveHijriBarHeight =>
      _todayHijri == null ? 0 : _hijriBarHeight;

  Future<void> _loadHijriDate() async {
    try {
      final today = await HijriCalendarService().resolve(DateTime.now());
      if (mounted) setState(() => _todayHijri = today);
    } catch (_) {}
  }

  PreferredSizeWidget? _buildHijriBar(BuildContext context) {
    final today = _todayHijri;
    if (today == null) return null;
    final theme = Theme.of(context);
    return PreferredSize(
      preferredSize: const Size.fromHeight(_hijriBarHeight),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.nightlight_round,
              size: 13,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Text(
              '${getArabicNumber(today.day)} ${today.monthName} '
              '${getArabicNumber(today.year)} هـ',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (today.events.isNotEmpty) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '• ${today.events.first}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Auto-scroll state ──
  // Smooth continuous line-by-line scrolling for vertical (book) mode.
  // Transient in-memory via SettingsController (no persistence).
  bool get _isAutoScrolling => widget.settingsController.autoScrollEnabled;
  bool _isAutoScrollingLoopRunning = false;

  void _startAutoScroll() {
    if (_isAutoScrolling) return;
    if (widget.settingsController.isHorizontalScrolling) return;
    if (!mounted) return;
    widget.settingsController.autoScrollEnabled = true;
    unawaited(widget.settingsController.applyWakelock());
    _runAutoScrollLoop();
  }

  void _stopAutoScroll() {
    if (_isAutoScrolling) {
      widget.settingsController.autoScrollEnabled = false;
    }
    unawaited(widget.settingsController.applyWakelock());
  }

  double _viewportHeight() {
    final mq = MediaQuery.maybeOf(context);
    if (mq == null) return 700;
    final statusBar = mq.padding.top;
    const appBarHeight = kToolbarHeight;
    final top =
        statusBar +
        (_isLandscape ? 0 : appBarHeight + _effectiveHijriBarHeight) +
        ((_showHeader || !_isLandscape) ? _infoHeaderHeight : 0) +
        10;
    final h = mq.size.height - top;
    return h > 200 ? h : 700;
  }

  bool _isAtEnd() {
    final positions = _itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) return false;
    const lastIndex = Quran.totalPagesCount - 1;
    for (final p in positions) {
      if (p.index == lastIndex) {
        final atBottom =
            p.itemTrailingEdge >= 0.98 && p.itemTrailingEdge <= 1.02;
        final atTop = p.itemLeadingEdge <= 0.05;
        return atBottom && atTop;
      }
    }
    return false;
  }

  Future<void> _runAutoScrollLoop() async {
    if (_isAutoScrollingLoopRunning) return;
    _isAutoScrollingLoopRunning = true;

    while (_isAutoScrolling &&
        mounted &&
        !widget.settingsController.isHorizontalScrolling) {
      if (!_itemScrollController.isAttached) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        continue;
      }

      final intervalMs = widget.settingsController.autoScrollIntervalMs;
      const stepDurationMs = 400;
      final viewport = _viewportHeight();
      final stepOffset = (viewport / intervalMs) * stepDurationMs;

      try {
        await _scrollOffsetController.animateScroll(
          offset: stepOffset,
          duration: const Duration(milliseconds: stepDurationMs),
        );
      } catch (_) {
        break;
      }

      if (_isAtEnd()) {
        _stopAutoScroll();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('وصلت إلى نهاية المصحف')),
          );
        }
        break;
      }
    }

    _isAutoScrollingLoopRunning = false;
  }

  void _toggleAutoScroll() {
    if (_isAutoScrolling) {
      _stopAutoScroll();
    } else {
      _startAutoScroll();
    }
  }

  void _showAutoScrollRequiresVerticalDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('التمرير التلقائي'),
        content: const Text(
          'يعمل التمرير التلقائي في وضع القراءة العمودي فقط. '
          'هل تريد التبديل الآن؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.settingsController.isHorizontalScrolling = false;
            },
            child: const Text('التبديل إلى العمودي'),
          ),
        ],
      ),
    );
  }

  /// Pause auto-scroll when the user interacts; resume only via the button.
  void _pauseAutoScrollOnInteraction() {
    ReadingSessionTracker.instance.markActivity();
    if (!_isAutoScrolling) return;
    _stopAutoScroll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('تم إيقاف التمرير التلقائي'),
        action: SnackBarAction(label: 'استئناف', onPressed: _startAutoScroll),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _onScrollingModeChanged() {
    final newIsHorizontalScrolling =
        widget.settingsController.isHorizontalScrolling;
    final newTint = widget.settingsController.readerTint;
    if (newTint != _lastReaderTint) {
      _lastReaderTint = newTint;
      setState(() {});
    }

    if (newIsHorizontalScrolling == _isHorizontalScrolling) return;

    // Leaving vertical mode: stop auto-scroll (it only applies there).
    if (newIsHorizontalScrolling) _stopAutoScroll();

    setState(() {
      _isHorizontalScrolling = newIsHorizontalScrolling;
    });

    unawaited(_syncScrollModePosition(newIsHorizontalScrolling));
  }

  Future<void> _syncScrollModePosition(bool isHorizontal) async {
    final targetIndex = _currentPositionNotifier.value.pageNumber - 1;

    for (int i = 0; i < 3; i++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;

      if (isHorizontal) {
        if (_pageController.hasClients) {
          _pageController.jumpToPage(targetIndex);
          return;
        }
      } else {
        if (_itemScrollController.isAttached) {
          _itemScrollController.jumpTo(index: targetIndex);
          return;
        }
      }
    }
  }

  void _onQuranDataChanged() {
    QuranPageTextCache.instance.invalidateForNewQuranData();
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      ReadingPositionService.savePosition(_currentPositionNotifier.value);
    }
  }

  void _onScrollUpdate() {
    final positions = _itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) return;

    ItemPosition? bestCandidate;

    for (final pos in positions) {
      if (bestCandidate == null || pos.index < bestCandidate.index) {
        if (pos.itemTrailingEdge > 0.15) {
          bestCandidate = pos;
        }
      }
    }

    if (bestCandidate == null) {
      // Fallback: find minimum index
      int minIndex = positions.first.index;
      for (final pos in positions) {
        if (pos.index < minIndex) minIndex = pos.index;
      }
      bestCandidate = positions.firstWhere((p) => p.index == minIndex);
    }

    final newPageNumber = bestCandidate.index + 1;

    // Only update state if changed to prevent rebuilds
    if (_currentPositionNotifier.value.pageNumber != newPageNumber) {
      _updateReadingPosition(newPageNumber);
    }
  }

  void _updateReadingPosition(int pageNumber) {
    ReadingSessionTracker.instance.markActivity();
    final pageData = Quran.instance.getPageData(pageNumber);
    if (pageData.isNotEmpty) {
      final firstSurah = pageData.first;
      final surahNum = firstSurah['surah']!;
      final verseNum = firstSurah['start']!;
      _currentPositionNotifier.value = ReadingPosition(
        pageNumber: pageNumber,
        surahNumber: surahNum,
        verseNumber: verseNum,
        juzNumber: Quran.instance.getJuzNumber(surahNum, verseNum),
        hizbNumber: Quran.instance.getHizbNumber(surahNum, verseNum),
        hizbQuarter: Quran.instance.getHizbQuarter(surahNum, verseNum),
      );
      unawaited(ReadingStatsService.instance.recordPage(pageNumber));
    }
  }

  Future<void> _jumpToPage(
    int pageNumber, {
    int? highlightSurah,
    int? highlightVerse,
  }) async {
    // 1. Set Highlight State
    if (highlightSurah != null && highlightVerse != null) {
      _highlightedVerseNotifier.value = (
        surah: highlightSurah,
        verse: highlightVerse,
      );
    } else {
      _highlightedVerseNotifier.value = null;
    }

    _updateReadingPosition(pageNumber);

    final index = (pageNumber - 1).clamp(0, Quran.totalPagesCount - 1);

    // 2. Jump to the correct page first
    if (widget.settingsController.isHorizontalScrolling) {
      _pageController.jumpToPage(index);
    } else {
      _itemScrollController.jumpTo(index: index);
    }

    // 3. After the page renders, scroll to the highlighted verse block.
    if (highlightSurah != null && highlightVerse != null) {
      unawaited(_scrollToHighlightedVerse(highlightVerse));
    }
  }

  Future<void> _jumpToAyah(int surah, int ayah) async {
    final page = Quran.instance.getPageNumber(surah, ayah);
    await _jumpToPage(page, highlightSurah: surah, highlightVerse: ayah);
  }

  Future<void> _scrollToHighlightedVerse(int highlightVerse) async {
    for (int i = 0; i < 2; i++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;

      final ctx = _highlightedBlockKey.currentContext;
      if (ctx == null || !ctx.mounted) continue;

      final isFirstSurahVerse = highlightVerse == 1;
      final double alignment = isFirstSurahVerse
          ? widget.settingsController.isHorizontalScrolling
                ? 1
                : 0.6
          : 0.25;
      await Scrollable.ensureVisible(
        ctx,
        alignment: alignment,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
      return;
    }
  }

  // Helper to handle manual tap selection
  void _onVerseTapped(int surah, int verse) {
    final curr = _highlightedVerseNotifier.value;
    if (curr?.surah == surah && curr?.verse == verse) {
      _highlightedVerseNotifier.value = null;
    } else {
      _highlightedVerseNotifier.value = (surah: surah, verse: verse);
    }
  }

  // ── Recitation ──

  void _onRecitationChanged() {
    if (mounted) setState(() {});
  }

  void _onRecitationVerse() {
    final value = _recitation.currentVerse.value;
    if (value == null || !mounted) return;

    final page = Quran.instance.getPageNumber(value.surah, value.verse);
    final current = _highlightedVerseNotifier.value;
    final sameHighlight =
        current?.surah == value.surah && current?.verse == value.verse;
    final samePage = _currentPositionNotifier.value.pageNumber == page;

    if (!_recitation.autoScroll || samePage) {
      if (!sameHighlight) _highlightedVerseNotifier.value = value;
      return;
    }

    unawaited(
      _jumpToPage(
        page,
        highlightSurah: value.surah,
        highlightVerse: value.verse,
      ),
    );
  }

  void _toggleRecitation() {
    if (_recitation.isActive) {
      unawaited(_recitation.stop());
      return;
    }
    final position = _currentPositionNotifier.value;
    unawaited(_recitation.playFrom(position.surahNumber, position.verseNumber));
  }

  void _goToRecitedVerse() {
    final value = _recitation.currentVerse.value;
    if (value == null) return;
    final page = Quran.instance.getPageNumber(value.surah, value.verse);
    unawaited(
      _jumpToPage(
        page,
        highlightSurah: value.surah,
        highlightVerse: value.verse,
      ),
    );
  }

  Future<void> _saveCurrentPosition() async {
    final position = _currentPositionNotifier.value;
    final surahName = Quran.instance.getSurahNameArabic(position.surahNumber);
    final label =
        'سورة $surahName — صفحة ${getArabicNumber(position.pageNumber)}';
    await ReadingPositionBookmarksService.add(position, label);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم حفظ موضع القراءة')));
  }

  Future<void> _showSavedPositions() async {
    final selected = await showModalBottomSheet<ReadingPosition>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxHeight: 560),
      builder: (_) => const _SavedPositionsSheet(),
    );
    if (selected != null) {
      await _jumpToPage(
        selected.pageNumber,
        highlightSurah: selected.surahNumber,
        highlightVerse: selected.verseNumber,
      );
    }
  }

  Future<void> _onReaderMenuAction(_ReaderMenuAction action) async {
    switch (action) {
      case _ReaderMenuAction.notes:
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const NotesScreen()),
        );
        return;
      case _ReaderMenuAction.hub:
        final page = await Navigator.push<int>(
          context,
          MaterialPageRoute<int>(builder: (_) => const IslamicHubPage()),
        );
        if (page != null) {
          await _jumpToPage(page);
        }
        return;
      case _ReaderMenuAction.toggleTheme:
        widget.settingsController.toggleThemeMode();
        return;
      case _ReaderMenuAction.nightReading:
        widget.settingsController.toggleNightReading();
        return;
      case _ReaderMenuAction.savePosition:
        await _saveCurrentPosition();
        return;
      case _ReaderMenuAction.savedPositions:
        await _showSavedPositions();
        return;
      case _ReaderMenuAction.themePicker:
        _showThemePicker(context);
        return;
      case _ReaderMenuAction.tajweedGuide:
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                TajweedGuidePage(settingsController: widget.settingsController),
          ),
        );
        return;
      case _ReaderMenuAction.settings:
        _openSettings(context);
        return;
    }
  }

  void _openSettings(BuildContext context) {
    final settings = SettingsScreen(
      fontController: _fontSizeController,
      settingsController: widget.settingsController,
    );
    if (isCompactWidth(context)) {
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => settings),
      );
      return;
    }
    final height = MediaQuery.sizeOf(context).height;
    showOverlay(
      context,
      widget: SettingsScreen(
        fontController: _fontSizeController,
        settingsController: widget.settingsController,
        embedded: true,
      ),
      desktopConfig: DesktopOverlayConfig(
        constraints: BoxConstraints(maxWidth: 780, maxHeight: height * .82),
        barrierColor: Colors.black38,
      ),
    );
  }

  void _showThemePicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'المظهر',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: widget.settingsController,
                  builder: (context, _) {
                    return ThemeTilesPicker(
                      selected: widget.settingsController.appTheme,
                      onChanged: (theme) {
                        widget.settingsController.appTheme = theme;
                        Navigator.pop(ctx);
                      },
                      supportsDynamic:
                          widget.settingsController.supportsDynamicColor,
                      deviceLightScheme:
                          widget.settingsController.deviceLightScheme,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateSystemUI();
  }

  void _updateSystemUI() {
    if (_isLandscape) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void showSearch() {
    final searchWidget = QuranSearchBottomSheet(
      verseFontFamily: widget.settingsController.fontFamily,
      onNavigateToPage: (page, {surah, verse}) {
        _jumpToPage(page, highlightSurah: surah, highlightVerse: verse);
      },
    );
    showOverlay(
      context,
      widget: searchWidget,
      desktopConfig: const DesktopOverlayConfig(
        constraints: BoxConstraints(maxWidth: 600),
      ),
      mobileConfig: const MobileOverlayConfig(
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
      ),
    );
  }

  @override
  void dispose() {
    // Restore system UI when leaving the screen
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _stopAutoScroll();
    _highlightedVerseNotifier.dispose();
    _pageController.dispose();
    ReadingPositionService.savePosition(_currentPositionNotifier.value);
    _itemPositionsListener.itemPositions.removeListener(_onScrollUpdate);
    WidgetsBinding.instance.removeObserver(this);
    _currentPositionNotifier.dispose();
    Quran.instance.data.removeListener(_onQuranDataChanged);
    widget.settingsController.removeListener(_onScrollingModeChanged);
    _fontSizeController.dispose();
    _recitation.removeListener(_onRecitationChanged);
    _recitation.currentVerse.removeListener(_onRecitationVerse);
    ReadingSessionTracker.instance.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1. Calculate Heights
    final double statusBarHeight = MediaQuery.of(context).padding.top;
    const double appBarHeight = kToolbarHeight;
    final newIsLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape &&
        (!kIsWeb && (Platform.isAndroid || Platform.isIOS));
    if (newIsLandscape != _isLandscape) {
      _isLandscape = newIsLandscape;
      _updateSystemUI();
    }
    double totalTopHeaderHeight = statusBarHeight;
    if (!_isLandscape) {
      totalTopHeaderHeight += appBarHeight + _effectiveHijriBarHeight;
    }
    if (_showHeader || !_isLandscape) {
      totalTopHeaderHeight += _infoHeaderHeight;
    }

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final readerTint = widget.settingsController.readerTint;
    final tintBackground = readerTint.background;
    final useTint = tintBackground != null;
    final pageBackground = useTint
        ? tintBackground
        : (isDarkMode && widget.settingsController.useTrueBlackBgColor
              ? Colors.black
              : null);
    final appBarDecoration = BoxDecoration(
      color: isDarkMode && widget.settingsController.useTrueBlackBgColor
          ? Colors.black
          : Theme.of(context).colorScheme.surfaceContainerLow,
      border: Border(
        bottom: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant.applyOpacity(0.3),
        ),
      ),
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: pageBackground,
      floatingActionButton: !isCompactWidth(context)
          ? null
          : FloatingActionButton(
              backgroundColor: context.colorScheme.surfaceContainer,
              foregroundColor: context.colorScheme.primary,
              elevation: 4,
              heroTag: 'navFab',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                constraints: const BoxConstraints(maxHeight: 600),
                builder: (_) => QuranNavigationBottomSheet(
                  initialPage: _currentPositionNotifier.value.pageNumber,
                  onNavigate:
                      ({required page, required surah, required verse}) =>
                          _jumpToPage(
                            page,
                            highlightSurah: surah,
                            highlightVerse: verse,
                          ),
                ),
              ),
              child: const Icon(Icons.menu_book_outlined),
            ),

      // --- 1. The Glass App Bar ---
      appBar: _isLandscape
          ? null
          : GlassAppBar(
              systemOverlayStyle: isDarkMode
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              titleSpacing: 8,
              title: Row(
                children: [
                  IconButton(
                    tooltip: 'بدء التلاوة من موضع القراءة',
                    icon: Icon(
                      _recitation.isActive
                          ? Icons.stop_circle_outlined
                          : Icons.play_circle_outline,
                    ),
                    color: _recitation.isActive
                        ? Theme.of(context).colorScheme.primary
                        : null,
                    onPressed: _toggleRecitation,
                  ),
                  IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: showSearch,
                  ),
                  IconButton(
                    icon: const Icon(Icons.bookmark_border),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => BookmarksScreen(
                            onBookmarkChanged: () => bookmarkRevision.value++,
                            settingsController: widget.settingsController,
                            onNavigateToPage:
                                ({
                                  required page,
                                  required surah,
                                  required verse,
                                }) => _jumpToPage(
                                  page,
                                  highlightSurah: surah,
                                  highlightVerse: verse,
                                ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              flexibleSpace: const GlassSurface(
                borderRadius: BorderRadius.zero,
                border: false,
                blur: 22,
              ),
              actions: [
                ListenableBuilder(
                  listenable: widget.settingsController,
                  builder: (context, _) {
                    final isHorizontal =
                        widget.settingsController.isHorizontalScrolling;
                    final isScrolling =
                        widget.settingsController.autoScrollEnabled;
                    void openSpeedSheet() {
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => ListenableBuilder(
                          listenable: widget.settingsController,
                          builder: (context, _) => AutoScrollSheet(
                            settingsController: widget.settingsController,
                            isAutoScrolling:
                                widget.settingsController.autoScrollEnabled,
                            onToggleAutoScroll: _toggleAutoScroll,
                          ),
                        ),
                      );
                    }

                    return IconButton(
                      tooltip: isHorizontal
                          ? 'التمرير التلقائي (يتطلب الوضع العمودي)'
                          : isScrolling
                          ? 'إيقاف — اضغط مطولاً لتغيير السرعة'
                          : 'بدء التمرير التلقائي — اضغط مطولاً لتغيير السرعة',
                      onLongPress: isHorizontal
                          ? () => _showAutoScrollRequiresVerticalDialog(context)
                          : openSpeedSheet,
                      icon: Icon(
                        isScrolling
                            ? Icons.pause_circle_filled_outlined
                            : Icons.keyboard_double_arrow_down_outlined,
                        color: isScrolling
                            ? Theme.of(context).colorScheme.primary
                            : isHorizontal
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.4)
                            : null,
                      ),
                      onPressed: () {
                        if (isHorizontal) {
                          _showAutoScrollRequiresVerticalDialog(context);
                          return;
                        }
                        _toggleAutoScroll();
                      },
                    );
                  },
                ),
                PopupMenuButton<_ReaderMenuAction>(
                  tooltip: 'المزيد',
                  icon: const Icon(Icons.more_vert),
                  onSelected: _onReaderMenuAction,
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: _ReaderMenuAction.notes,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.note_alt_outlined),
                        title: Text('الملاحظات'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _ReaderMenuAction.hub,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.mosque_outlined),
                        title: Text('المناسبات والأوقات'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _ReaderMenuAction.toggleTheme,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.brightness_6_outlined),
                        title: Text('تبديل المظهر'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _ReaderMenuAction.savePosition,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.bookmark_add_outlined),
                        title: Text('حفظ موضع القراءة'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _ReaderMenuAction.savedPositions,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.bookmarks_outlined),
                        title: Text('مواضع القراءة المحفوظة'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _ReaderMenuAction.themePicker,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.palette_outlined),
                        title: Text('اختيار السمة'),
                      ),
                    ),
                    PopupMenuItem(
                      value: _ReaderMenuAction.nightReading,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          widget.settingsController.isNightReading
                              ? Icons.dark_mode
                              : Icons.dark_mode_outlined,
                        ),
                        title: Text(
                          widget.settingsController.isNightReading
                              ? 'إيقاف القراءة الليلية'
                              : 'القراءة الليلية',
                        ),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _ReaderMenuAction.tajweedGuide,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.menu_book_outlined),
                        title: Text('أحكام التجويد'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _ReaderMenuAction.settings,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.settings_outlined),
                        title: Text('الإعدادات'),
                      ),
                    ),
                  ],
                ),
              ],
              bottom: _buildHijriBar(context),
            ),

      body: Theme(
        data: useTint
            ? Theme.of(context).copyWith(
                colorScheme: Theme.of(context).colorScheme.copyWith(
                  surface: tintBackground,
                  onSurface: readerTint.onBackground,
                ),
              )
            : Theme.of(context),
        child: SafeArea(
          top: _isLandscape,
          child: GestureDetector(
            onDoubleTap: _toggleHeader,
            onScaleStart: (_) {
              _baseScale = _scaleFactor;
              _pauseAutoScrollOnInteraction();
            },
            onScaleUpdate: (d) => setState(
              () => _scaleFactor = (_baseScale * d.scale).clamp(0.8, 2.5),
            ),
            onScaleEnd: (_) {
              final newSize = _fontSizeController.fontSize * _scaleFactor;
              _fontSizeController.setFontSize(newSize);
              setState(() => _scaleFactor = 1.0);
            },
            onTapDown: (_) => _pauseAutoScrollOnInteraction(),
            excludeFromSemantics: true,
            child: Stack(
              children: [
                // --- The List (Bottom Layer) ---
                if (widget.settingsController.isHorizontalScrolling)
                  Positioned.fill(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: Quran.totalPagesCount,
                      onPageChanged: (page) => _updateReadingPosition(page + 1),
                      itemBuilder: (context, index) {
                        return SingleChildScrollView(
                          padding: EdgeInsets.only(
                            top: totalTopHeaderHeight + 10,
                            bottom: 20,
                          ),
                          child: QuranPageWidget(
                            fontSizeController: _fontSizeController,
                            scaleFactor: _scaleFactor,
                            pageNumber: index + 1,
                            highlightedVerseListenable:
                                _highlightedVerseNotifier,
                            highlightedBlockKey: _highlightedBlockKey,
                            settingsController: widget.settingsController,
                            onVerseTap: _onVerseTapped,
                            onJumpToAyah: _jumpToAyah,
                            bookmarkRevision: bookmarkRevision,
                            onBookmarkChanged: () => bookmarkRevision.value++,
                          ),
                        );
                      },
                    ),
                  )
                else
                  Positioned.fill(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification is ScrollStartNotification &&
                            notification.dragDetails != null) {
                          _pauseAutoScrollOnInteraction();
                        }
                        return false;
                      },
                      child: ScrollablePositionedList.builder(
                        itemCount: Quran.totalPagesCount,
                        itemScrollController: _itemScrollController,
                        itemPositionsListener: _itemPositionsListener,
                        scrollOffsetController: _scrollOffsetController,
                        initialScrollIndex:
                            (widget.initialPosition?.pageNumber ?? 1) - 1,
                        padding: EdgeInsets.only(
                          top: totalTopHeaderHeight + 10,
                        ),
                        itemBuilder: (context, index) => RepaintBoundary(
                          child: QuranPageWidget(
                            pageNumber: index + 1,
                            fontSizeController: _fontSizeController,
                            scaleFactor: _scaleFactor,
                            highlightedVerseListenable:
                                _highlightedVerseNotifier,
                            highlightedBlockKey: _highlightedBlockKey,
                            settingsController: widget.settingsController,
                            onVerseTap: _onVerseTapped,
                            onJumpToAyah: _jumpToAyah,
                            bookmarkRevision: bookmarkRevision,
                            onBookmarkChanged: () => bookmarkRevision.value++,
                          ),
                        ),
                      ),
                    ),
                  ),

                // --- Pinned Info Header (animates in/out in landscape) ---
                if (_isLandscape)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    top: _showHeader ? 0 : -_infoHeaderHeight,
                    left: 0,
                    right: 0,
                    height: _infoHeaderHeight,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _showHeader ? 1 : 0,
                      child: PinnedHeader(
                        settingsController: widget.settingsController,
                        decoration: appBarDecoration,
                        currentPositionNotifier: _currentPositionNotifier,
                        goToPage: _jumpToPage,
                      ),
                    ),
                  )
                else
                  Positioned(
                    top:
                        statusBarHeight +
                        appBarHeight +
                        _effectiveHijriBarHeight,
                    left: 0,
                    right: 0,
                    height: _infoHeaderHeight,
                    child: PinnedHeader(
                      decoration: appBarDecoration,
                      settingsController: widget.settingsController,
                      currentPositionNotifier: _currentPositionNotifier,
                      goToPage: _jumpToPage,
                    ),
                  ),

                // --- Recitation mini player (bottom) ---
                if (_recitation.isActive)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: RecitationBar(
                        service: _recitation,
                        onOpenReciterSheet: () =>
                            showReciterSheet(context, service: _recitation),
                        onGoToVerse: _goToRecitedVerse,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _toggleHeader() {
    setState(() => _showHeader = !_showHeader);
  }
}

class QuranPageWidget extends StatefulWidget {
  const QuranPageWidget({
    required this.scaleFactor,
    required this.fontSizeController,
    required this.pageNumber,
    required this.settingsController,
    required this.highlightedVerseListenable,
    required this.highlightedBlockKey,
    required this.bookmarkRevision,
    this.onVerseTap,
    this.onJumpToAyah,
    this.onBookmarkChanged,
    super.key,
  });

  final int pageNumber;
  final ValueListenable<({int surah, int verse})?> highlightedVerseListenable;
  final GlobalKey highlightedBlockKey;
  final ValueListenable<int> bookmarkRevision;
  final void Function(int surah, int verse)? onVerseTap;
  final void Function(int surah, int ayah)? onJumpToAyah;
  final VoidCallback? onBookmarkChanged;
  final FontSizeController fontSizeController;
  final SettingsController settingsController;
  final double scaleFactor;

  @override
  State<QuranPageWidget> createState() => _QuranPageWidgetState();
}

class _QuranPageWidgetState extends State<QuranPageWidget> {
  // Track to detect actual font changes
  late FontFamily _lastFontFamily;
  late FontWeight _lastFontWeight;
  late bool _lastTajweed;

  @override
  void initState() {
    super.initState();
    _lastFontFamily = widget.settingsController.fontFamily;
    _lastFontWeight = widget.settingsController.fontWeight;
    _lastTajweed = widget.settingsController.tajweedColors;
    widget.settingsController.addListener(_onSettingsChanged);
  }

  @override
  void didUpdateWidget(covariant QuranPageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settingsController != widget.settingsController) {
      oldWidget.settingsController.removeListener(_onSettingsChanged);
      widget.settingsController.addListener(_onSettingsChanged);
    }
  }

  @override
  void dispose() {
    widget.settingsController.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    final newFamily = widget.settingsController.fontFamily;
    final newWeight = widget.settingsController.fontWeight;
    final newTajweed = widget.settingsController.tajweedColors;

    if (newFamily != _lastFontFamily ||
        newWeight != _lastFontWeight ||
        newTajweed != _lastTajweed) {
      _lastFontFamily = newFamily;
      _lastFontWeight = newWeight;
      _lastTajweed = newTajweed;
      _rebuild();
    }
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _onVerseInteraction(
    int surah,
    int verseNumber, {
    required bool showVerseOptions,
  }) {
    widget.onVerseTap?.call(surah, verseNumber);

    if (!showVerseOptions &&
        widget.settingsController.instantTafsirOnTap &&
        context.mounted) {
      unawaited(
        showVerseTafsirSheet(
          context,
          surah: surah,
          ayah: verseNumber,
          onJumpToAyah: widget.onJumpToAyah,
        ),
      );
      return;
    }

    if (showVerseOptions && context.mounted) {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          child: VerseMenuDialog(
            surah: surah,
            fontSize: widget.fontSizeController.fontSize,
            fontFamily: widget.settingsController.fontFamily,
            verse: (
              number: verseNumber,
              text: Quran.instance.getVerse(surah, verseNumber),
            ),
            onPlayRecitation: () => unawaited(
              RecitationPlayerService.instance.playFrom(surah, verseNumber),
            ),
            onShowTafsir: () => unawaited(
              showVerseTafsirSheet(
                context,
                surah: surah,
                ayah: verseNumber,
                onJumpToAyah: widget.onJumpToAyah,
              ),
            ),
            onShowIrab: () => unawaited(
              showVerseTafsirSheet(
                context,
                surah: surah,
                ayah: verseNumber,
                initialSourceId: 'irab',
                onJumpToAyah: widget.onJumpToAyah,
              ),
            ),
            onShowMeaning: () => unawaited(
              showVerseTafsirSheet(
                context,
                surah: surah,
                ayah: verseNumber,
                initialSourceId: 'meaning',
                onJumpToAyah: widget.onJumpToAyah,
              ),
            ),
            onShowSarf: () => unawaited(
              showVerseTafsirSheet(
                context,
                surah: surah,
                ayah: verseNumber,
                initialSourceId: 'sarf',
                onJumpToAyah: widget.onJumpToAyah,
              ),
            ),
            onShowLexicon: () => unawaited(
              showVerseTafsirSheet(
                context,
                surah: surah,
                ayah: verseNumber,
                initialSourceId: 'lexicon',
                onJumpToAyah: widget.onJumpToAyah,
              ),
            ),
            onShowAsbab: () => unawaited(
              showVerseTafsirSheet(
                context,
                surah: surah,
                ayah: verseNumber,
                initialSourceId: 'asbab',
                onJumpToAyah: widget.onJumpToAyah,
              ),
            ),
            onShowBalagha: () => unawaited(
              showVerseTafsirSheet(
                context,
                surah: surah,
                ayah: verseNumber,
                initialSourceId: 'balagha',
                onJumpToAyah: widget.onJumpToAyah,
              ),
            ),
            onShowFawaid: () => unawaited(
              showVerseTafsirSheet(
                context,
                surah: surah,
                ayah: verseNumber,
                initialSourceId: 'fawaid',
                onJumpToAyah: widget.onJumpToAyah,
              ),
            ),
            onMemorize: () {
              Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MemorizationPage(
                    initialSurah: surah,
                    initialVerse: verseNumber,
                  ),
                ),
              );
            },
          ),
        ),
      ).then((_) {
        widget.onBookmarkChanged?.call();
      });
    }
  }

  double _pageHorizontalPadding(double fontSize, double screenWidth) {
    // Base padding from font size
    double base;
    if (fontSize >= 40) {
      base = 10;
    } else if (fontSize >= 34) {
      base = 8;
    } else if (fontSize >= 27) {
      base = screenWidth > 600 ? 12 : 20;
    } else {
      base = 14;
    }

    // In landscape, add extra padding proportional to screen width
    // to keep line length comfortable for reading
    if (screenWidth > 600) {
      // Landscape or tablet
      final extra = (screenWidth - 600) * 0.1;
      return base + extra.clamp(26, 40);
    }

    return base;
  }

  @override
  Widget build(BuildContext context) {
    final pageModel = QuranPageTextCache.instance.get(widget.pageNumber);
    final baseFontSize =
        widget.fontSizeController.verseFontSize * widget.scaleFactor;
    final symbolFontSize =
        widget.fontSizeController.verseSymbolFontSize * widget.scaleFactor;
    final headerFontSize =
        widget.fontSizeController.surahHeaderFontSize * widget.scaleFactor;
    final fontFamily = widget.settingsController.fontFamily;

    return GestureDetector(
      child: Container(
        color: Colors.transparent,
        padding: EdgeInsets.symmetric(
          horizontal: _pageHorizontalPadding(
            baseFontSize,
            MediaQuery.of(context).size.width,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < pageModel.surahs.length; i++) ...[
              if (pageModel.surahs[i].verses.any((v) => v.number == 1)) ...[
                _SurahHeader(
                  surah: pageModel.surahs[i],
                  fontSize: headerFontSize,
                  fontFamily: fontFamily,
                ),
                if (pageModel.surahs[i].hasBasmala || fontFamily.isWarsh)
                  _Basmala(
                    fontSize: headerFontSize + 2,
                    fontFamily: fontFamily,
                  ),
              ],
              _SurahTextBlock(
                surahNumber: pageModel.surahs[i].surahNumber,
                block: pageModel.blocks[i],
                fontSize: baseFontSize,
                symbolFontSize: symbolFontSize,
                highlightedVerseListenable: widget.highlightedVerseListenable,
                highlightedBlockKey: widget.highlightedBlockKey,
                bookmarkRevision: widget.bookmarkRevision,
                onInteraction: _onVerseInteraction,
                settingsController: widget.settingsController,
                lineHeight: widget.fontSizeController.lineHeight,
              ),
            ],
            if (!widget.settingsController.isHorizontalScrolling)
              const Divider(height: 32, thickness: 2),
          ],
        ),
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────
// Surah Header
// ─────────────────────────────────────────────────────────

class _SurahHeader extends StatelessWidget {
  const _SurahHeader({
    required this.surah,
    required this.fontSize,
    required this.fontFamily,
  });

  final SurahInPage surah;
  final double fontSize;
  final FontFamily fontFamily;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24, top: 4),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: context.colorScheme.primary),
        ),
      ),
      child: DefaultTextStyle(
        style: TextStyle(
          color: context.colorScheme.onSurface,
          fontWeight: FontWeight.w600,
          fontFamily: FontFamily.arabicNumbersFontFamily.name,
          letterSpacing: 0,
          fontSize: fontSize - 6,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Flexible(
              child: Wrap(
                spacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('ترتيبها'),
                  Text('(${getArabicNumber(surah.surahNumber)})'),
                ],
              ),
            ),
            Text(
              'سورة ${Quran.instance.getSurahNameArabic(surah.surahNumber)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                height: 1.2,
                fontFamily: fontFamily.name,
                color: context.colorScheme.primary,
              ),
            ),
            Flexible(
              child: Wrap(
                spacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('آياتها'),
                  Text(
                    '(${getArabicNumber(Quran.instance.getVerseCount(surah.surahNumber))})',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Extracted: Basmala
// ─────────────────────────────────────────────────────────

class _Basmala extends StatelessWidget {
  const _Basmala({required this.fontSize, required this.fontFamily});

  final double fontSize;
  final FontFamily fontFamily;

  @override
  Widget build(BuildContext context) {
    final text = switch (fontFamily) {
      FontFamily.hafs => Quran.uthmanicHafsBasmala,
      FontFamily.rustam => Quran.madinaHafsBasmala,
      FontFamily.warsh => Quran.warshBasmala,
      FontFamily.scheherazade => Quran.madinaHafsBasmala,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: context.colorScheme.onSurface,
          fontSize: fontSize,
          fontFamily: fontFamily.name,
          letterSpacing: 0,
          fontWeight: FontWeight.w300,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Surah Text Block
// ─────────────────────────────────────────────────────────

class _SurahTextBlock extends StatefulWidget {
  const _SurahTextBlock({
    required this.lineHeight,
    required this.surahNumber,
    required this.block,
    required this.fontSize,
    required this.symbolFontSize,
    required this.highlightedVerseListenable,
    required this.highlightedBlockKey,
    required this.bookmarkRevision,
    required this.onInteraction,
    required this.settingsController,
  });

  final int surahNumber;
  final SurahBlockText block;
  final double fontSize;
  final double symbolFontSize;
  final ValueListenable<({int surah, int verse})?> highlightedVerseListenable;
  final GlobalKey highlightedBlockKey;
  final ValueListenable<int> bookmarkRevision;
  final void Function(int s, int v, {required bool showVerseOptions})
  onInteraction;
  final SettingsController settingsController;
  final double? lineHeight;

  @override
  State<_SurahTextBlock> createState() => _SurahTextBlockState();
}

class _SurahTextBlockState extends State<_SurahTextBlock> {
  final GlobalKey _textKey = GlobalKey();

  ({int surah, int verse})? _highlight;
  Map<int, _VerseIndicatorInfo> _verseIndicators = const {};

  @override
  void initState() {
    super.initState();
    _highlight = widget.highlightedVerseListenable.value;
    widget.highlightedVerseListenable.addListener(_onHighlightChanged);
    widget.bookmarkRevision.addListener(_onBookmarkRevisionChanged);
    unawaited(_refreshIndicators());
  }

  @override
  void didUpdateWidget(covariant _SurahTextBlock oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.highlightedVerseListenable !=
        widget.highlightedVerseListenable) {
      oldWidget.highlightedVerseListenable.removeListener(_onHighlightChanged);
      _highlight = widget.highlightedVerseListenable.value;
      widget.highlightedVerseListenable.addListener(_onHighlightChanged);
    }

    if (oldWidget.bookmarkRevision != widget.bookmarkRevision) {
      oldWidget.bookmarkRevision.removeListener(_onBookmarkRevisionChanged);
      widget.bookmarkRevision.addListener(_onBookmarkRevisionChanged);
    }
  }

  @override
  void dispose() {
    widget.highlightedVerseListenable.removeListener(_onHighlightChanged);
    widget.bookmarkRevision.removeListener(_onBookmarkRevisionChanged);
    super.dispose();
  }

  void _onHighlightChanged() {
    final newH = widget.highlightedVerseListenable.value;
    final oldH = _highlight;
    _highlight = newH;

    final affected =
        (oldH?.surah == widget.surahNumber) ||
        (newH?.surah == widget.surahNumber);

    if (affected && mounted) setState(() {});
  }

  void _onBookmarkRevisionChanged() {
    unawaited(_refreshIndicators());
  }

  Future<void> _refreshIndicators() async {
    final bookmarkService = BookmarkService();
    final bookmarks = bookmarkService.getBookmarksSync();

    // Quick filter: any bookmarks for this surah?
    final surahBookmarks = <int, VerseBookmark>{};
    for (final bm in bookmarks) {
      if (bm.surah == widget.surahNumber) {
        surahBookmarks[bm.verse] = bm;
      }
    }

    // Notes are stored in NotesService now (the legacy bookmark.note field is
    // cleared during migration), so a verse can have a note without being
    // bookmarked. Load them separately to keep the underline indicator.
    final notes = await NotesService().getNotesForSurah(widget.surahNumber);
    if (!mounted) return;
    final noteVerses = {for (final n in notes) n.verse};

    if (surahBookmarks.isEmpty && noteVerses.isEmpty) {
      _verseIndicators = const {};
      if (mounted) setState(() {});
      return;
    }

    final categories = bookmarkService.getCategoriesSync();
    final categoryColors = <String, Color>{
      for (final cat in categories) cat.id: cat.color,
    };

    final indicators = <int, _VerseIndicatorInfo>{};
    final verses = {...surahBookmarks.keys, ...noteVerses};
    for (final verse in verses) {
      final bm = surahBookmarks[verse];
      indicators[verse] = _VerseIndicatorInfo(
        hasBookmark: bm != null,
        hasNote: noteVerses.contains(verse),
        categoryColor: bm?.categoryId != null
            ? categoryColors[bm!.categoryId!]
            : null,
      );
    }

    _verseIndicators = indicators;
    if (mounted) setState(() {});
  }

  void _handleTap(Offset localPos, bool showVerseOptions) {
    final renderObj = _textKey.currentContext?.findRenderObject();
    if (renderObj is! RenderParagraph) return;

    final index = renderObj.getPositionForOffset(localPos).offset;
    final verse = _findVerseAt(index);
    if (verse != null) {
      widget.onInteraction(
        widget.surahNumber,
        verse,
        showVerseOptions: showVerseOptions,
      );
    }
  }

  int? _findVerseAt(int index) {
    final segs = widget.block.segments;
    int lo = 0;
    int hi = segs.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final s = segs[mid];
      if (index < s.start) {
        hi = mid - 1;
      } else if (index >= s.end) {
        lo = mid + 1;
      } else {
        return s.verse;
      }
    }
    return null;
  }

  TextAlign _calculateAlignment() {
    final verseCount = Quran.instance.getVerseCount(widget.surahNumber);

    // Short surahs: center
    if (verseCount <= 20) return TextAlign.center;
    if (MediaQuery.of(context).orientation == Orientation.landscape) {
      return TextAlign.justify;
    }

    // Large font: center (few words per line)
    if (widget.fontSize > 34) return TextAlign.center;

    return switch (widget.settingsController.textAlign) {
      TextAlignOption.center => TextAlign.center,
      TextAlignOption.start => TextAlign.start,
      TextAlignOption.justify => TextAlign.justify,
    };
  }

  TextStyle? _verseSpanStyle({
    required TajweedRule? rule,
    required bool selected,
    required TextStyle highlight,
    required Brightness brightness,
  }) {
    final color = rule?.colorFor(brightness);
    if (color == null) return selected ? highlight : null;
    final colorStyle = TextStyle(color: color);
    return selected ? highlight.merge(colorStyle) : colorStyle;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isWarsh = widget.settingsController.fontFamily == FontFamily.warsh;

    final highlightBg = context.isDarkMode
        ? colorScheme.surfaceContainerHigh
        : colorScheme.surfaceContainerHighest;
    final highlightStyle = TextStyle(
      background: Paint()
        ..style = PaintingStyle.fill
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 24.0
        ..color = highlightBg,
    );

    final symbolFontFamily = isWarsh
        ? FontFamily.warsh.name
        : FontFamily.arabicNumbersFontFamily.name;

    final baseSymbolStyle = TextStyle(
      fontFamily: symbolFontFamily,
      fontSize: widget.symbolFontSize,
      fontWeight: FontWeight.w500,
      color: context.colorScheme.primary,
    );

    final selectedVerse = (_highlight?.surah == widget.surahNumber)
        ? _highlight?.verse
        : null;

    final children = <InlineSpan>[];

    for (final seg in widget.block.segments) {
      final isSelected = selectedVerse == seg.verse;
      final fullText = seg.text;

      String displayText;
      String displaySymbol;

      if (isWarsh && fullText.isNotEmpty) {
        displayText = fullText.substring(0, fullText.length - 1).trimRight();
        displaySymbol = fullText.substring(fullText.length - 1);
      } else {
        displayText = fullText;
        displaySymbol = seg.symbolText;
      }

      // Insert a zero-size keyed sentinel inline with the highlighted verse
      // so Scrollable.ensureVisible targets this exact position.
      if (isSelected) {
        children.add(
          WidgetSpan(
            child: KeyedSubtree(
              key: widget.highlightedBlockKey,
              child: const SizedBox.shrink(),
            ),
          ),
        );
      }

      // 1. Verse text — optionally colour-coded by tajweed rule.
      final verseText = displayText.trim();
      if (widget.settingsController.tajweedColors && verseText.isNotEmpty) {
        final spans = tajweedSpansForVerse(
          verseText,
          referenceText: Quran.instance.getVerseInPlainText(
            widget.surahNumber,
            seg.verse,
          ),
        );
        for (final span in spans) {
          children.add(
            TextSpan(
              text: verseText.substring(span.start, span.end),
              style: _verseSpanStyle(
                rule: span.rule,
                selected: isSelected,
                highlight: highlightStyle,
                brightness: colorScheme.brightness,
              ),
            ),
          );
        }
      } else {
        children.add(
          TextSpan(text: verseText, style: isSelected ? highlightStyle : null),
        );
      }

      // 2. Spacer
      if (isWarsh) {
        children.add(const TextSpan(text: ' '));
      }

      // 3. Symbol with indicator styling
      TextStyle symbolStyle = baseSymbolStyle;

      final isSajdah = Quran.instance.isSajdahVerse(
        widget.surahNumber,
        seg.verse,
      );
      if (isSajdah) {
        symbolStyle = symbolStyle.copyWith(
          color: colorScheme.tertiary,
          fontWeight: FontWeight.w800,
        );
      }

      final indicator = _verseIndicators[seg.verse];
      if (indicator != null) {
        final catColor =
            indicator.categoryColor ??
            (isSajdah ? colorScheme.tertiary : colorScheme.primary);
        symbolStyle = baseSymbolStyle.copyWith(
          fontFamily: symbolFontFamily,
          color: catColor,
          decoration: indicator.hasNote ? TextDecoration.underline : null,
        );
      }

      children.add(TextSpan(text: displaySymbol.trim(), style: symbolStyle));

      // 4. Spacer
      children.add(const TextSpan(text: ' '));
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapUp: (d) => _handleTap(d.localPosition, false),
      onLongPressStart: isMobile
          ? (d) => _handleTap(d.localPosition, true)
          : null,
      onSecondaryTapDown: (isDesktop || kIsWeb)
          ? (d) => _handleTap(d.localPosition, true)
          : null,
      child: RichText(
        key: _textKey,
        textAlign: _calculateAlignment(),
        textDirection: TextDirection.rtl,
        text: TextSpan(
          style: TextStyle(
            fontSize: widget.fontSize,
            height: widget.lineHeight,
            color: context.colorScheme.onSurface,
            fontFamily: widget.settingsController.fontFamily.name,
            fontWeight: widget.settingsController.fontWeight,
          ),
          children: children,
        ),
      ),
    );
  }
}

class _VerseIndicatorInfo {
  const _VerseIndicatorInfo({
    required this.hasBookmark,
    required this.hasNote,
    this.categoryColor,
  });

  final bool hasBookmark;
  final bool hasNote;
  final Color? categoryColor;
}

/// Lists the user's saved reading positions with the option to return to one
/// or delete it.
class _SavedPositionsSheet extends StatefulWidget {
  const _SavedPositionsSheet();

  @override
  State<_SavedPositionsSheet> createState() => _SavedPositionsSheetState();
}

class _SavedPositionsSheetState extends State<_SavedPositionsSheet> {
  List<SavedReadingPosition>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await ReadingPositionBookmarksService.load();
    if (mounted) setState(() => _items = items);
  }

  Future<void> _remove(SavedReadingPosition item) async {
    await ReadingPositionBookmarksService.remove(item.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _items;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Icon(Icons.bookmarks_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'مواضع القراءة المحفوظة',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (items == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(28),
            child: Text(
              'لا توجد مواضع محفوظة بعد. اضغط مطولاً على الآية أو اختر '
              '"حفظ موضع القراءة" من قائمة المزيد.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  leading: const Icon(Icons.bookmark_outline),
                  title: Text(item.label),
                  subtitle: Text(
                    'سورة '
                    '${Quran.instance.getSurahNameArabic(item.position.surahNumber)}'
                    ' — الآية ${getArabicNumber(item.position.verseNumber)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'حذف',
                    onPressed: () => _remove(item),
                    icon: const Icon(Icons.delete_outline),
                  ),
                  onTap: () => Navigator.of(context).pop(item.position),
                );
              },
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}
