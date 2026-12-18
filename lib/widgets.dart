import 'package:flutter/material.dart';
import 'theme.dart';

const kStudentAvatar = 'assets/images/student_avatar.jpg';
const kTeacherAvatar = 'assets/images/teacher_avatar.jpg';
const kAdminAvatar = 'assets/images/admin_avatar.jpg';

// ---------------------------------------------------------------------------
// Yardımcılar
// ---------------------------------------------------------------------------

void showToast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg, style: tx(13.5, w: FontWeight.w500, color: Colors.white)),
        backgroundColor: C.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
}

Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  String? body,
  Widget? content,
  String action = 'Tamam',
  VoidCallback? onAction,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: tx(18, w: FontWeight.w600)),
            if (body != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(body, style: tx(13.5, color: C.sub, h: 1.45)),
              ),
            if (content != null)
              Padding(padding: const EdgeInsets.only(top: 12), child: content),
            const SizedBox(height: 18),
            PrimaryButton(
              label: action,
              onTap: () {
                Navigator.of(ctx).pop();
                onAction?.call();
              },
            ),
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Üst çubuklar
// ---------------------------------------------------------------------------

class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: C.green,
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.school_outlined, color: Colors.white, size: size * 0.58),
    );
  }
}

class _BellButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _BellButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: SizedBox(
        width: 34,
        height: 34,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.notifications_none_rounded, color: C.ink, size: 24),
            Positioned(
              top: 6,
              right: 7,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: C.redDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Öğrenci üst çubuğu. `onBack` verilirse geri oklu alt ekran başlığı olur.
class TopBarStudent extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onBell;
  final VoidCallback? onAvatar;
  const TopBarStudent({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.onBell,
    this.onAvatar,
  });

  @override
  Widget build(BuildContext context) {
    if (onBack != null) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
        child: Row(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onBack,
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.arrow_back_ios_new_rounded, color: C.green, size: 18),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: tx(17.5, w: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(subtitle!, style: tx(13.5, color: C.sub), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                ],
              ),
            ),
            _BellButton(onTap: onBell),
          ],
        ),
      );
    }
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          const LogoMark(size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('HEDEF AKADEMİ', style: tx(16.5, w: FontWeight.w500, color: C.green, ls: 0.2)),
                const SizedBox(height: 1),
                Text(title, style: tx(14, color: C.sub), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          _BellButton(onTap: onBell),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onAvatar,
            child: ClipOval(
              child: Image.asset(kStudentAvatar, width: 36, height: 36, fit: BoxFit.cover),
            ),
          ),
        ],
      ),
    );
  }
}

/// Öğretmen ve yönetici üst çubuğu.
class TopBarStaff extends StatelessWidget {
  final String badge;
  final String subtitle;
  final Color badgeBg;
  final Color badgeFg;
  final VoidCallback? onBell;
  final VoidCallback? onAvatar;
  const TopBarStaff({
    super.key,
    required this.badge,
    required this.subtitle,
    this.badgeBg = C.greenSoft,
    this.badgeFg = C.greenDark,
    this.onBell,
    this.onAvatar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          const LogoMark(size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Hedef Akademi',
                        style: tx(17.5, w: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 7),
                    SoftChip(
                      text: badge,
                      bg: badgeBg,
                      fg: badgeFg,
                      fontSize: 9.5,
                      w: FontWeight.w700,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: tx(12.5, color: C.sub2), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          _BellButton(onTap: onBell),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onAvatar,
            child: CircleAvatar(
              radius: 16,
              backgroundColor: C.greenDark,
              child: const Icon(Icons.person_rounded, color: Colors.white, size: 19),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Alt gezinme
// ---------------------------------------------------------------------------

class NavItem {
  final IconData icon;
  final String label;
  const NavItem(this.icon, this.label);
}

class PortalNav extends StatelessWidget {
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;
  const PortalNav({super.key, required this.items, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x12000000), blurRadius: 14, offset: Offset(0, -3))],
      ),
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: Row(
        children: List.generate(items.length, (i) {
          final sel = i == index;
          final color = sel ? C.green : C.sub2;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onTap(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(items[i].icon, size: 22, color: color),
                    const SizedBox(height: 4),
                    Text(
                      items[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tx(11, w: FontWeight.w600, color: color),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartlar, çipler, düğmeler
// ---------------------------------------------------------------------------

class CardBox extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Border? border;
  final EdgeInsetsGeometry? margin;
  const CardBox({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.border,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: border,
      ),
      child: child,
    );
  }
}

class SoftChip extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final IconData? icon;
  final double fontSize;
  final FontWeight w;
  final EdgeInsetsGeometry padding;
  final int maxLines;
  const SoftChip({
    super.key,
    required this.text,
    this.bg = C.lav,
    this.fg = C.greenDark,
    this.icon,
    this.fontSize = 12,
    this.w = FontWeight.w600,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: fontSize + 3, color: fg), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              text,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: tx(fontSize, w: w, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  final double size;
  final double iconSize;
  final double radius;
  const IconTile({
    super.key,
    required this.icon,
    this.bg = C.greenSoft2,
    this.fg = C.green,
    this.size = 38,
    this.iconSize = 20,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius)),
      alignment: Alignment.center,
      child: Icon(icon, color: fg, size: iconSize),
    );
  }
}

class StatTile extends StatelessWidget {
  final String value;
  final String label;
  final Color bg;
  final Color valueColor;
  final Color labelColor;
  final double valueSize;
  final EdgeInsetsGeometry padding;
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.bg = C.lav,
    this.valueColor = C.greenDark,
    this.labelColor = C.sub,
    this.valueSize = 17,
    this.padding = const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: tx(valueSize, w: FontWeight.w700, color: valueColor, h: 1.2)),
          ),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: tx(11.5, color: labelColor, h: 1.3)),
        ],
      ),
    );
  }
}

class TileRow extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  const TileRow({super.key, required this.children, this.gap = 8});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color bg;
  final Color fg;
  final IconData? icon;
  final double? height;
  final double fontSize;
  final double radius;
  final EdgeInsetsGeometry padding;
  const PrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.bg = C.green,
    this.fg = Colors.white,
    this.icon,
    this.height,
    this.fontSize = 14,
    this.radius = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: height ?? 46),
          padding: padding,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: fontSize + 4, color: fg), const SizedBox(width: 7)],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: tx(fontSize, w: FontWeight.w600, color: fg, h: 1.25),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color bg;
  final Color fg;
  final double size;
  final double iconSize;
  const CircleIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.bg = C.lav,
    this.fg = C.greenDark,
    this.size = 38,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: fg, size: iconSize),
        ),
      ),
    );
  }
}

class InitialsBadge extends StatelessWidget {
  final String text;
  final double size;
  final Color bg;
  final Color fg;
  final double radius;
  const InitialsBadge({super.key, required this.text, this.size = 36, this.bg = C.lav, this.fg = C.greenDark, this.radius = 99});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius)),
      child: Text(text, style: tx(size * 0.34, w: FontWeight.w700, color: fg)),
    );
  }
}

class AppAvatar extends StatelessWidget {
  final String? asset;
  final String? initials;
  final double size;
  final Color bg;
  final Color fg;
  const AppAvatar({super.key, this.asset, this.initials, this.size = 40, this.bg = C.lav, this.fg = C.greenDark});

  @override
  Widget build(BuildContext context) {
    if (asset != null) {
      return ClipOval(
        child: Image.asset(asset!, width: size, height: size, fit: BoxFit.cover),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        initials ?? '',
        style: tx(size * 0.34, w: FontWeight.w700, color: fg),
      ),
    );
  }
}

class StepDot extends StatelessWidget {
  final String text;
  final bool filled;
  final double size;
  const StepDot({super.key, required this.text, this.filled = true, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? C.green : C.greenSoft,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: tx(size * 0.5, w: FontWeight.w700, color: filled ? Colors.white : C.greenDark),
      ),
    );
  }
}

class SegToggle extends StatelessWidget {
  final List<SegItem> items;
  final int selected;
  final ValueChanged<int> onChanged;
  final Color containerBg;
  final Color activeFg;
  final Color inactiveFg;
  const SegToggle({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.containerBg = C.lav,
    this.activeFg = C.greenDark,
    this.inactiveFg = C.greenDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: containerBg, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: List.generate(items.length, (i) {
          final sel = i == selected;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(
                  color: sel ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (items[i].icon != null) ...[
                      Icon(items[i].icon, size: 16, color: sel ? activeFg : inactiveFg),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        items[i].label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: tx(13, w: FontWeight.w600, color: sel ? activeFg : inactiveFg, h: 1.2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class SegItem {
  final String label;
  final IconData? icon;
  const SegItem(this.label, {this.icon});
}

class AppInput extends StatelessWidget {
  final TextEditingController? controller;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final Widget? prefix;
  final String? initialValue;
  final TextAlign textAlign;
  final bool obscureText;
  const AppInput({
    super.key,
    this.controller,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.onChanged,
    this.prefix,
    this.initialValue,
    this.textAlign = TextAlign.start,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    final deco = InputDecoration(
      isDense: true,
      filled: true,
      fillColor: C.lav,
      hintText: hint,
      hintStyle: tx(13.5, color: C.sub),
      prefixIcon: prefix == null ? null : Padding(padding: const EdgeInsets.only(left: 12, right: 6), child: prefix),
      prefixIconConstraints: const BoxConstraints(minHeight: 20, minWidth: 0),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.green, width: 1.4)),
    );
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      onChanged: onChanged,
      textAlign: textAlign,
      obscureText: obscureText,
      enableSuggestions: !obscureText,
      autocorrect: !obscureText,
      cursorColor: C.green,
      style: tx(14, w: FontWeight.w500),
      decoration: deco,
    );
  }
}

class AppDropdown<T> extends StatelessWidget {
  final T value;
  final List<T> items;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final double fontSize;
  final Color bg;
  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.label,
    required this.onChanged,
    this.fontSize = 13.5,
    this.bg = C.lav,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(14),
          icon: const Icon(Icons.expand_more_rounded, color: C.ink, size: 20),
          padding: const EdgeInsets.symmetric(vertical: 11),
          style: tx(fontSize, w: FontWeight.w500, color: C.ink),
          items: items
              .map(
                (e) => DropdownMenuItem<T>(
                  value: e,
                  child: Text(label(e), overflow: TextOverflow.ellipsis, style: tx(fontSize, w: FontWeight.w500, color: C.ink)),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class InfoNote extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color bg;
  final Color fg;
  const InfoNote({super.key, required this.text, this.icon = Icons.info_outline_rounded, this.bg = C.lav, this.fg = C.greenDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 16, color: fg)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: tx(12.5, color: C.sub, h: 1.45))),
        ],
      ),
    );
  }
}

/// Bölüm başlığı: başlık + sağda küçük etiket.
class HeadRow extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const HeadRow(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: Text(title, style: tx(18, w: FontWeight.w600))),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// Listeye eşit aralıklarla boşluk ekler.
List<Widget> spaced(List<Widget> items, [double gap = 12]) {
  final out = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    if (i > 0) out.add(SizedBox(height: gap));
    out.add(items[i]);
  }
  return out;
}

/// Telefon genişliğinde ortalanmış gövde (web/masaüstünde de düzgün görünür).
class PhoneFrame extends StatelessWidget {
  final Widget child;
  const PhoneFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFE9EAF3),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ColoredBox(color: C.bg, child: child),
        ),
      ),
    );
  }
}
