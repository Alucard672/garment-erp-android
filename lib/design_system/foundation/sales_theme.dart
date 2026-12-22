import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

const brandName = '简上服饰';

// TDesign semantic tokens shared by the Material shell and TDesign controls.
const salesPrimary = Color(0xff245344);
const salesPrimaryPressed = Color(0xff1d4438);
const salesPrimaryLight = Color(0xffe4eee6);
const salesEditHeader = Color(0xff86532a);
const salesEditTint = Color(0xfffaf0e4);
const salesCanvas = Color(0xfff1f4f2);
const salesPaper = Color(0xffffffff);
const salesSidebar = salesPaper;
const salesRail = Color(0xff203f36);
const salesRailForeground = Color(0xffe1ece5);
const salesRailText = Color(0xff4b6254);
const salesRailSelection = Color(0xffd9eee1);
const salesInk = Color(0xff202923);
const salesMuted = Color(0xff566259);
const salesPlaceholder = Color(0xff65746b);
const salesInputOutline = Color(0xff87998d);
const salesErrorInk = Color(0xffa1332b);
const salesLine = Color(0xffdbe2d9);
const salesLineStrong = Color(0xffc4d0c6);
const salesTint = salesPrimaryLight;
const salesTableHeader = Color(0xffedf3ef);
const salesSummarySurface = Color(0xffeef2ec);
const salesIncomingInk = Color(0xff12644e);
const salesIncomingSurface = Color(0xffe5f4ed);
const salesInfoInk = Color(0xff214e8c);
const salesInfoSurface = Color(0xffd7e8ff);
const salesOutgoingInk = Color(0xff99451b);
const salesOutgoingSurface = Color(0xffffefdf);
const salesDisabledRow = Color(0xffffecad);
const salesTableAlternate = Color(0xfffafbf8);
const salesSuccess = Color(0xff00a870);
const salesSuccessLight = Color(0xffe8f8f2);
const salesOrange = Color(0xffed7b2f);
const salesOrangeLight = Color(0xfffff1e9);
const salesWarningSurface = Color(0xfffbefd9);
const salesWarning = Color(0xff775016);
const salesPanelRadius = 8.0;
const salesControlRadius = 5.0;

abstract final class DispatchDueColors {
  static const regularInk = salesErrorInk;
  static const regularSurface = Color(0xfffce8e6);
  static const overdue = Color(0xff68726e);
  static const withinThreeDays = salesInk;
  static const fourToSixDays = Color(0xff245ca3);
  static const sevenToNineDays = Color(0xff805900);
  static const tenDaysOrMore = salesErrorInk;
}

/// Logical pixels for the landscape workspace. Text keeps Android's text scale.
abstract final class TabletUi {
  static const caption = 11.0;
  static const tableText = 12.0;
  static const body = 13.0;
  static const title = 15.0;
  static const workbenchTitle = 18.0;
  static const metric = 28.0;
  static const fieldHeight = 32.0;
  static const actionMinWidth = 52.0;
  static const documentSaveMinWidth = 88.0;
  static const documentSaveHeight = 40.0;
  static const actionPaddingX = 10.0;
  static const filterHeight = 34.0;
  static const rowHeight = 36.0;

  static double railWidth(BuildContext context) {
    final base = MediaQuery.sizeOf(context).width < 1100 ? 104.0 : 116.0;
    final text = MediaQuery.textScalerOf(context).scale(body);
    return base + (text - body).clamp(0.0, 32.0) * 5;
  }
}

const tabletButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(
    Size(TabletUi.actionMinWidth, TabletUi.fieldHeight),
  ),
  padding: WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: TabletUi.actionPaddingX, vertical: 3),
  ),
  textStyle: WidgetStatePropertyAll(
    TextStyle(
      fontFamily: _fontFamily,
      fontSize: TabletUi.body,
      height: 1.3,
      letterSpacing: 0,
      fontWeight: FontWeight.w500,
    ),
  ),
  iconSize: WidgetStatePropertyAll(16),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  visualDensity: VisualDensity.standard,
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(salesControlRadius)),
    ),
  ),
);

const salesTableCellStyle = TextStyle(
  fontSize: TabletUi.tableText,
  height: 1.3,
  color: salesInk,
  fontFeatures: [FontFeature.tabularFigures()],
);
const salesTableHeadingStyle = TextStyle(
  fontSize: TabletUi.tableText,
  height: 1.3,
  fontWeight: FontWeight.w600,
  color: salesRailText,
);
const salesWorkbenchTitleStyle = TextStyle(
  fontSize: TabletUi.workbenchTitle,
  height: 1.3,
  color: salesInk,
  fontWeight: FontWeight.w600,
);

final salesQuerySegmentStyle = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, TabletUi.fieldHeight)),
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 9)),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  shape: const WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(salesControlRadius)),
    ),
  ),
  side: const WidgetStatePropertyAll(BorderSide(color: salesInputOutline)),
  foregroundColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return salesMuted;
    return states.contains(WidgetState.selected) ? salesPaper : salesPrimary;
  }),
  backgroundColor: WidgetStateProperty.resolveWith((states) {
    if (!states.contains(WidgetState.selected)) return salesPaper;
    return states.contains(WidgetState.disabled)
        ? salesPrimaryLight
        : salesPrimary;
  }),
  textStyle: WidgetStateProperty.resolveWith(
    (states) => TextStyle(
      fontFamily: _fontFamily,
      fontSize: TabletUi.body,
      height: 1.3,
      letterSpacing: 0,
      fontWeight: states.contains(WidgetState.selected)
          ? FontWeight.w700
          : FontWeight.w500,
    ),
  ),
);

const _fontFamily = 'Noto Sans SC';
const _fontFallback = ['Roboto'];
final _tabletFont = td.FontFamily(
  fontFamily: _fontFamily,
  fallback: _fontFallback,
);
final _baseTheme = td.TThemeBuilder.light(
  td.TThemeData.defaultData().copyWith(
    colorMap: const {
      'brandColor1': salesPrimaryLight,
      'brandColor2': Color(0xffd3e5d9),
      'brandColor3': Color(0xffbbd5c5),
      'brandColor4': Color(0xff93b9a4),
      'brandColor5': Color(0xff65977c),
      'brandColor6': Color(0xff477762),
      'brandColor7': salesPrimary,
      'brandColor8': salesPrimaryPressed,
      'brandColor9': Color(0xff192d27),
      'brandColor10': Color(0xff10241d),
      'textColorPrimary': salesInk,
      'textColorSecondary': salesMuted,
      'textColorPlaceholder': salesPlaceholder,
      'componentBorder': salesLine,
      'bgColorPage': salesCanvas,
    },
    fontFamilyMap: {'fontFamily': _tabletFont, 'fontFamilyMedium': _tabletFont},
  ),
);
final _tabletText = _baseTheme.textTheme.apply(
  fontFamily: _fontFamily,
  fontFamilyFallback: _fontFallback,
  bodyColor: salesInk,
  displayColor: salesInk,
);
const _inputBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(salesControlRadius)),
  borderSide: BorderSide(color: salesInputOutline),
);

final salesTabletTheme = _baseTheme.copyWith(
  extensions: [
    ..._baseTheme.extensions.values.where(
      (ext) => ext is! td.TTabsBarThemeData,
    ),
    (_baseTheme.extension<td.TTabsBarThemeData>() ??
            const td.TTabsBarThemeData())
        .copyWith(
          labelStyle: const TextStyle(
            fontFamily: _fontFamily,
            fontSize: TabletUi.body,
            height: 1.3,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(
            fontFamily: _fontFamily,
            fontSize: TabletUi.body,
            height: 1.3,
            fontWeight: FontWeight.w400,
          ),
          labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        ),
  ],
  textTheme: _tabletText.copyWith(
    labelLarge: tabletButtonStyle.textStyle!.resolve({}),
    bodyLarge: _tabletText.bodyLarge?.copyWith(
      fontSize: TabletUi.body,
      height: 1.35,
      letterSpacing: 0,
    ),
    titleSmall: _tabletText.titleSmall?.copyWith(
      fontSize: TabletUi.body,
      height: 1.35,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: _tabletText.titleMedium?.copyWith(
      fontSize: TabletUi.title,
      height: 1.4,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
    ),
    bodyMedium: _tabletText.bodyMedium?.copyWith(
      fontSize: TabletUi.body,
      height: 1.35,
      letterSpacing: 0,
      fontWeight: FontWeight.w400,
    ),
    bodySmall: _tabletText.bodySmall?.copyWith(
      fontSize: TabletUi.tableText,
      height: 1.35,
      letterSpacing: 0,
      fontWeight: FontWeight.w400,
    ),
  ),
  primaryTextTheme: _baseTheme.primaryTextTheme.apply(
    fontFamily: _fontFamily,
    fontFamilyFallback: _fontFallback,
  ),
  scaffoldBackgroundColor: salesCanvas,
  chipTheme: _baseTheme.chipTheme.copyWith(
    backgroundColor: salesPaper,
    selectedColor: salesPrimaryLight,
    checkmarkColor: salesPrimary,
    side: const BorderSide(color: salesLineStrong),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(salesControlRadius),
    ),
    labelStyle: _tabletText.labelMedium?.copyWith(
      color: salesPrimary,
      fontSize: TabletUi.body,
      height: 1.3,
    ),
  ),
  colorScheme: _baseTheme.colorScheme.copyWith(
    primary: salesPrimary,
    primaryContainer: salesPrimaryLight,
    onPrimary: salesPaper,
    onPrimaryContainer: salesPrimary,
    outline: salesLineStrong,
    error: salesErrorInk,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: salesPrimary,
    selectionColor: Color(0xffc8ddce),
    selectionHandleColor: salesPrimary,
  ),
  dividerTheme: const DividerThemeData(
    color: salesLine,
    thickness: 1,
    space: 1,
  ),
  iconTheme: const IconThemeData(color: salesRailText, size: 20),
  appBarTheme: const AppBarTheme(
    toolbarHeight: kMinInteractiveDimension,
    centerTitle: false,
    backgroundColor: salesPaper,
    foregroundColor: salesInk,
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: TextStyle(
      fontFamily: _fontFamily,
      color: salesInk,
      fontSize: TabletUi.title,
      fontWeight: FontWeight.w600,
    ),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: salesPaper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    ),
    titleTextStyle: TextStyle(
      fontFamily: _fontFamily,
      color: salesInk,
      fontSize: TabletUi.title,
      fontWeight: FontWeight.w600,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: WidgetStateColor.resolveWith(
      (states) =>
          states.contains(WidgetState.disabled) ? salesCanvas : salesPaper,
    ),
    border: _inputBorder,
    enabledBorder: _inputBorder,
    focusedBorder: _inputBorder.copyWith(
      borderSide: const BorderSide(color: salesPrimary, width: 2),
    ),
    errorBorder: _inputBorder.copyWith(
      borderSide: const BorderSide(color: salesErrorInk),
    ),
    focusedErrorBorder: _inputBorder.copyWith(
      borderSide: const BorderSide(color: salesErrorInk, width: 2),
    ),
    disabledBorder: _inputBorder.copyWith(
      borderSide: const BorderSide(color: salesLine),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
    isDense: true,
    hintStyle: const TextStyle(
      color: salesPlaceholder,
      fontSize: TabletUi.body,
    ),
    errorStyle: _tabletText.bodySmall?.copyWith(
      color: salesErrorInk,
      height: 1.3,
    ),
  ),
  filledButtonTheme: const FilledButtonThemeData(style: tabletButtonStyle),
  textButtonTheme: const TextButtonThemeData(style: tabletButtonStyle),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: tabletButtonStyle.merge(
      OutlinedButton.styleFrom(
        foregroundColor: salesPrimary,
        backgroundColor: salesPaper,
        side: const BorderSide(color: salesLineStrong),
      ),
    ),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      minimumSize: const Size.square(TabletUi.fieldHeight),
      padding: const EdgeInsets.all(6),
      iconSize: 17,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  ),
  dataTableTheme: const DataTableThemeData(
    dataTextStyle: salesTableCellStyle,
    headingTextStyle: salesTableHeadingStyle,
    dataRowMinHeight: TabletUi.rowHeight,
    headingRowHeight: TabletUi.fieldHeight,
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: salesPrimary,
    linearTrackColor: salesPrimaryLight,
  ),
  snackBarTheme: const SnackBarThemeData(
    backgroundColor: salesInk,
    contentTextStyle: TextStyle(
      fontFamily: _fontFamily,
      color: salesPaper,
      fontSize: TabletUi.body,
      height: 1.4,
    ),
    behavior: SnackBarBehavior.floating,
  ),
  popupMenuTheme: const PopupMenuThemeData(
    color: salesPaper,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(salesPanelRadius)),
      side: BorderSide(color: salesLine),
    ),
  ),
);

enum SalesDocumentStatus {
  waiting('待发货', Color(0xffffdfc4), Color(0xff803e10)),
  partial('部分发货', salesInfoSurface, salesInfoInk),
  fulfilled('已发齐', Color(0xffcdeedc), Color(0xff19573e)),
  voided('已停用', salesDisabledRow, salesWarning),
  posted('已保存', salesIncomingSurface, salesIncomingInk);

  const SalesDocumentStatus(this.label, this.surface, this.ink);

  final String label;
  final Color surface;
  final Color ink;
}

/// Leading navigation for a full page or an in-workspace detail.
class TabletBackButton extends StatelessWidget {
  const TabletBackButton({
    super.key,
    required this.onPressed,
    this.tooltip = '返回',
  });

  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) => IconButton(
    constraints: const BoxConstraints.tightFor(
      width: kMinInteractiveDimension,
      height: kMinInteractiveDimension,
    ),
    onPressed: onPressed,
    tooltip: tooltip,
    icon: const Icon(Icons.arrow_back),
  );
}

/// Trailing dismissal for a dialog, drawer or image preview.
class TabletCloseButton extends StatelessWidget {
  const TabletCloseButton({
    super.key,
    required this.onPressed,
    this.tooltip = '关闭',
  });

  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) => IconButton(
    constraints: const BoxConstraints.tightFor(
      width: kMinInteractiveDimension,
      height: kMinInteractiveDimension,
    ),
    onPressed: onPressed,
    tooltip: tooltip,
    icon: const Icon(Icons.close),
  );
}

class SalesPanel extends StatelessWidget {
  const SalesPanel({
    super.key,
    required this.child,
    this.padding,
    this.color = salesPaper,
  });
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: salesLine),
      borderRadius: BorderRadius.circular(salesPanelRadius),
    ),
    clipBehavior: Clip.antiAlias,
    child: padding == null ? child : Padding(padding: padding!, child: child),
  );
}

class SalesBrand extends StatelessWidget {
  const SalesBrand({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: compact ? 24 : 60,
        height: compact ? 24 : 60,
        padding: compact ? const EdgeInsets.all(2) : null,
        decoration: compact
            ? BoxDecoration(
                color: salesPaper,
                borderRadius: BorderRadius.circular(7),
              )
            : null,
        child: Image.asset(
          'assets/branding/app-logo.png',
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ),
      SizedBox(width: compact ? 4 : 12),
      Expanded(
        child: Text(
          brandName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: compact ? salesPaper : salesInk,
            fontSize: compact ? TabletUi.body : 20,
            fontWeight: FontWeight.w700,
            letterSpacing: compact ? .2 : 0,
          ),
        ),
      ),
    ],
  );
}
