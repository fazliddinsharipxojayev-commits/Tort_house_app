import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

enum AppIconKind {
  home,
  search,
  bag,
  gift,
  user,
  back,
  bell,
  pin,
  clock,
  phone,
  heart,
  chevronRight,
  check,
  close,
  location,
  plus,
  minus,
  target,
  send,
  trash,
  edit,
  receipt,
  truck,
  store,
  chevronDown,
  instagram,
  info,
  refresh,
  chat,
  note,
  logout,
}

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.kind, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 2,
    this.filled = false,
  });

  final AppIconKind kind;
  final double size;
  final Color? color;
  final double strokeWidth;
  final bool filled;

  static const _paths = <AppIconKind, String>{
    AppIconKind.home: 'M3 11l9-8 9 8v10h-6v-6H9v6H3z',
    AppIconKind.search: 'M11 4a7 7 0 105 12l4 4 1-1-4-4A7 7 0 0011 4z',
    AppIconKind.bag: 'M5 8h14l1 13H4zM9 8a3 3 0 016 0',
    AppIconKind.gift:
        'M3 8h18v4H3zM5 12h14v9H5zM12 8v13M12 8c-3-5-7-2-4 0m4 0c3-5 7-2 4 0',
    AppIconKind.user:
        'M12 12a4 4 0 100-8 4 4 0 000 8zm-8 9c0-4 4-6 8-6s8 2 8 6',
    AppIconKind.back: 'M15 5l-7 7 7 7',
    AppIconKind.bell: 'M6 17V11a6 6 0 0112 0v6l2 2H4zM10 21h4',
    AppIconKind.pin: 'M12 22s7-7 7-12a7 7 0 10-14 0c0 5 7 12 7 12z',
    AppIconKind.clock: 'M12 7v5l3 2M12 3a9 9 0 100 18 9 9 0 000-18z',
    AppIconKind.phone:
        'M5 4h4l2 5-2.5 1.5a11 11 0 005 5L15 13l5 2v4a2 2 0 01-2 2A16 16 0 013 6a2 2 0 012-2z',
    AppIconKind.heart:
        'M12 20s-8-5-8-11a4.5 4.5 0 018-2 4.5 4.5 0 018 2c0 6-8 11-8 11z',
    AppIconKind.chevronRight: 'M9 5l7 7-7 7',
    AppIconKind.check: 'M4 12l5 5 11-11',
    AppIconKind.close: 'M6 6l12 12M18 6L6 18',
    AppIconKind.location: 'M12 22s7-7 7-12a7 7 0 10-14 0c0 5 7 12 7 12z',
    AppIconKind.plus: 'M12 5v14M5 12h14',
    AppIconKind.minus: 'M5 12h14',
    AppIconKind.target:
        'M12 2v3M12 19v3M2 12h3M19 12h3M12 5a7 7 0 100 14 7 7 0 000-14zM12 10a2 2 0 100 4 2 2 0 000-4z',
    AppIconKind.send: 'M21 3L3 10.5l6.5 2.5M21 3l-7 18-4.5-8M21 3L9.5 13',
    AppIconKind.trash: 'M4 7h16M9 7V4h6v3M6 7l1 14h10l1-14M10 11v6M14 11v6',
    AppIconKind.edit: 'M4 20h4L19 9l-4-4L4 16zM13 7l4 4',
    AppIconKind.receipt: 'M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2zM9 8h6M9 12h6',
    AppIconKind.truck:
        'M2 6h12v10H2zM14 10h4l4 3v3h-8M7 19a2 2 0 100-4 2 2 0 000 4zM17 19a2 2 0 100-4 2 2 0 000 4z',
    AppIconKind.store: 'M4 10v10h16V10M3 10l2-6h14l2 6zM10 20v-5h4v5',
    AppIconKind.chevronDown: 'M5 9l7 7 7-7',
    AppIconKind.instagram:
        'M7 3h10a4 4 0 014 4v10a4 4 0 01-4 4H7a4 4 0 01-4-4V7a4 4 0 014-4zM12 8a4 4 0 100 8 4 4 0 000-8zM17 7h.01',
    AppIconKind.info: 'M12 3a9 9 0 100 18 9 9 0 000-18zM12 11v5M12 8h.01',
    AppIconKind.refresh: 'M20 11a8 8 0 10-2 6M20 4v7h-7',
    AppIconKind.chat: 'M4 5h16v11H10l-5 4v-4H4zM8 9h8M8 12h5',
    AppIconKind.note: 'M5 3h10l4 4v14H5zM9 10h6M9 14h6',
    AppIconKind.logout: 'M10 4H5v16h5M15 8l4 4-4 4M19 12H9',
  };

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? IconTheme.of(context).color ?? Colors.black;
    final argb = iconColor.toARGB32().toRadixString(16).padLeft(8, '0');
    final opacity = int.parse(argb.substring(0, 2), radix: 16) / 255;
    final fill = filled ? '#${argb.substring(2)}' : 'none';
    final svg =
        '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="$fill" stroke="#${argb.substring(2)}" stroke-opacity="$opacity" stroke-width="$strokeWidth" stroke-linecap="round" stroke-linejoin="round"><path d="${_paths[kind]}"/></svg>
''';

    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}
