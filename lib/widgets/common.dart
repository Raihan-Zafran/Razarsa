import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'shape_art.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../core/i18n.dart';

class Assets {
  static const sceneDay = 'assets/images/scene_day.webp';
  static const sceneNight = 'assets/images/scene_night.webp';
  static const logo = 'assets/images/logo.png';
}

/// Tingkat efek kaca dari pengaturan (0 mati, 1 halus, 2 kuat). Tanpa store (misalnya di tes) dianggap mati.
/// Kaca hanya berarti di atas latar ilustrasi, jadi mati juga saat "Pakai latar" atau "Kurangi efek" diubah.
int glassLevelOf(BuildContext context) {
  final s = context.dependOnInheritedWidgetOfExactType<StoreScope>()?.notifier;
  if (s == null || !s.useBg || s.lite) return 0;
  // Latar ilustrasi hanya ada di HP. Di jendela lebar / Windows kaca buram tidak berguna dan sangat
  // berat (setiap kartu memburamkan isi di belakangnya tiap bingkai), jadi selalu mati.
  if (defaultTargetPlatform == TargetPlatform.windows || MediaQuery.sizeOf(context).width >= 900) return 0;
  return s.glassLevel;
}

/// Permukaan kartu: warna biasa, atau kaca (tembus pandang + buram) kalau efek kaca menyala,
/// supaya latar bergerak di belakangnya tetap terlihat.
///
/// [hero] dipakai untuk kartu hijau tua (lebih pekat agar teks putih tetap terbaca).
class GlassPane extends StatelessWidget {
  const GlassPane({
    super.key,
    required this.color,
    required this.child,
    this.radius = 12,
    this.border,
    this.padding,
    this.hero = false,
    this.circle = false,
    this.color2,
  });

  final Color color;

  /// Warna kedua: kalau diisi, permukaan berupa gradasi diagonal dari [color] ke [color2].
  final Color? color2;
  final Widget child;
  final double radius;
  final BoxBorder? border;
  final EdgeInsetsGeometry? padding;
  final bool hero;
  final bool circle;

  Gradient? _gradient(double alpha) => color2 == null
      ? null
      : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: color.a * alpha), color2!.withValues(alpha: color2!.a * alpha)],
        );

  @override
  Widget build(BuildContext context) {
    final level = glassLevelOf(context);
    final shape = circle ? BoxShape.circle : BoxShape.rectangle;
    final br = circle ? null : BorderRadius.circular(radius);
    if (level == 0) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(color: color2 == null ? color : null, gradient: _gradient(1), shape: shape, borderRadius: br, border: border),
        child: child,
      );
    }
    final alpha = hero ? (level == 1 ? 0.82 : 0.58) : (level == 1 ? 0.80 : 0.52);
    final sigma = level == 1 ? 5.0 : 10.0;
    final inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color2 == null ? color.withValues(alpha: color.a * alpha) : null,
        gradient: _gradient(alpha),
        shape: shape,
        borderRadius: br,
        border: border,
      ),
      child: child,
    );
    final blur = BackdropFilter(filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma), child: inner);
    return circle ? ClipOval(child: blur) : ClipRRect(borderRadius: br!, child: blur);
  }
}

/// Kartu dasar: putih di mode terang, hijau gelap bergaris di mode gelap.
class ZCard extends StatelessWidget {
  const ZCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 18});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final z = ZColors.of(context);
    final light = Theme.of(context).brightness == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        // Prototipe `.rz .card`: 0 1px 2px rgba(15,30,20,.04), 0 14px 30px -20px rgba(15,30,20,.2).
        boxShadow: light
            ? const [
                BoxShadow(color: Color(0x0A0F1E14), blurRadius: 2, offset: Offset(0, 1)),
                BoxShadow(color: Color(0x330F1E14), blurRadius: 25, spreadRadius: -20, offset: Offset(0, 14)),
              ]
            : null,
      ),
      child: GlassPane(
        color: z.card,
        radius: radius,
        // Garis tepi 1 px warna --border, sama dengan kartu prototipe (terang dan gelap).
        border: Border.all(color: z.border),
        padding: padding,
        child: child,
      ),
    );
  }
}

/// Kotak ikon berwarna untuk kategori.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.tone, this.size = 42, this.radius = 9});

  final IconData icon;
  final String tone;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final z = ZColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: z.toneBg(tone), borderRadius: BorderRadius.circular(radius)),
      child: Icon(icon, size: size * 0.48, color: z.toneFg(tone)),
    );
  }
}

class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, this.size = 42});

  final Category category;
  final double size;

  @override
  Widget build(BuildContext context) =>
      IconTile(icon: category.icon, tone: category.tone, size: size, radius: size * 0.21);
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: -0.15))),
        ?trailing,
      ],
    );
  }
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.actions = const [], this.onBack, this.backIcon = Icons.arrow_back_rounded});

  final String text;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final IconData backIcon;

  @override
  Widget build(BuildContext context) {
    final z = ZColors.of(context);
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          if (onBack != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                onPressed: onBack,
                icon: Icon(backIcon, color: z.text),
                tooltip: tr('Kembali'),
                style: IconButton.styleFrom(padding: EdgeInsets.zero),
              ),
            ),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: onBack != null ? 18 : 22, fontWeight: FontWeight.w800)),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Tombol bulat 44px bergaris (untuk aksi di header).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap, required this.tooltip, this.filled = false, this.size = 44});

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool filled;

  /// Diameter tampilan. Area ketuk tetap minimal 44 px.
  final double size;

  @override
  Widget build(BuildContext context) {
    final z = ZColors.of(context);
    final hit = size < 44 ? 44.0 : size;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: hit,
          height: hit,
          child: Center(
            child: GlassPane(
              color: filled ? z.track : z.card,
              circle: true,
              border: Border.all(color: filled ? Colors.transparent : z.border),
              child: SizedBox(width: size, height: size, child: Icon(icon, size: size * 0.55, color: filled ? z.muted : z.text)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pilihan tersegmentasi (contoh: Pengeluaran | Pemasukan).
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.value, required this.onChanged, this.height = 40});

  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final z = ZColors.of(context);
    // Prototipe: Windows `.rz .seg` 12 / tombol 9, HP 14 / tombol 11.
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return GlassPane(
      color: z.track,
      radius: wide ? 12 : 14,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final (v, label) in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  height: height,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: v == value ? z.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(wide ? 9 : 11),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: v == value ? z.onPrimary : z.text2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ZChip extends StatelessWidget {
  const ZChip({super.key, required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Ikon kecil di depan teks (misalnya jenis sumber saldo).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final z = ZColors.of(context);
    final fg = selected ? z.onPrimary : z.text2;
    final content = Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: 17, color: fg), const SizedBox(width: 7)],
      Text(label, maxLines: 1, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: fg)),
    ]);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: selected
                ? AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: z.primary,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: z.primary),
                    ),
                    child: Center(widthFactor: 1, child: content),
                  )
                : GlassPane(
                    color: z.card,
                    radius: 999,
                    border: Border.all(color: z.chipBorder),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(height: 34, child: Center(widthFactor: 1, child: content)),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Tampilan kosong dengan maskot.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.message, this.icon = Icons.inbox_rounded, this.action});

  final String title;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final z = ZColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      child: Column(
        children: [
          ShapeEmblem(size: 104, child: Icon(icon)),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: z.muted, height: 1.45)),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

/// Satu baris transaksi.
class TxnRow extends StatelessWidget {
  const TxnRow({
    super.key,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.isIncome,
    this.showDivider = true,
    this.onLongPress,
    this.onTap,
  });

  final Category category;
  final String title;
  final String subtitle;
  final String amountText;
  final bool isIncome;
  final bool showDivider;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final z = ZColors.of(context);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: showDivider ? z.divider : Colors.transparent)),
        ),
        child: Row(
          children: [
            CategoryTile(category: category),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: z.muted2)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(amountText,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isIncome ? z.accentText : z.text)),
          ],
        ),
      ),
    );
  }
}

/// Logo Razarsa (kepala dinosaurus menyamping).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 28, this.color});

  final double size;

  /// Warna siluet. Kosong = warna aksen tema, supaya terbaca di mode terang maupun gelap.
  final Color? color;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/logo.png',
        width: size,
        height: size,
        color: color ?? ZColors.of(context).accentText,
        colorBlendMode: BlendMode.srcIn,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'Razarsa',
      );
}

/// Snackbar yang muncul di atas dock.
/// Tinggi dasar [base] yang ikut membesar mengikuti ukuran font sistem (maksimal 1,8x),
/// untuk wadah berukuran tetap yang berisi teks supaya tidak terpotong di font besar.
double scaledHeight(BuildContext context, double base) =>
    MediaQuery.textScalerOf(context).scale(base).clamp(base, base * 1.8).toDouble();

void showZToast(BuildContext context, String text, {String? actionLabel, VoidCallback? onAction}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Row(children: [
      Icon(Icons.check_rounded, color: ZColors.of(context)['toastAccent'], size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(text)),
    ]),
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 104),
    duration: const Duration(seconds: 2),
    // Flutter 3.29+ membuat SnackBar yang punya tombol aksi menetap selamanya (persist = action != null).
    // Pop up kita harus hilang sendiri, termasuk yang punya tombol "Batalkan".
    persist: false,
    action: actionLabel == null ? null : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
  ));
}

/// Dialog konfirmasi hapus yang seragam di seluruh aplikasi (judul, tombol, dan urutannya sama).
/// [title] dan [message] boleh diganti; bawaannya "Hapus?" dan "\"{nama}\" akan dihapus.".
Future<bool> confirmDelete(BuildContext context, String name, VoidCallback onDelete, {String? title, String? message}) async {
  final ok = await showZDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title ?? tr('Hapus?')),
      content: Text(message ?? trf('"{0}" akan dihapus.', [name])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Batal'))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Hapus'))),
      ],
    ),
  );
  if (ok == true) onDelete();
  return ok == true;
}

/// Lembar bawah muncul naik 0,35 s (prototipe `.sheet` animasi `up`).
const kSheetAnimation = AnimationStyle(
  duration: Duration(milliseconds: 350),
  reverseDuration: Duration(milliseconds: 240),
  curve: Cubic(0.22, 0.8, 0.3, 1),
);

/// Pengganti [showDialog] dengan animasi prototipe `dIn` (0,28 s): memudar sambil naik sedikit dan membesar
/// (Windows 10 px + skala 0,98; HP 12 px + skala 0,94). Tema, semantik, dan penghalang sama dengan [showDialog].
Future<T?> showZDialog<T>({required BuildContext context, required WidgetBuilder builder, bool barrierDismissible = true, Color? barrierColor}) {
  final nav = Navigator.of(context);
  return nav.push<T>(_ZDialogRoute<T>(
    context: context,
    builder: builder,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor ?? Colors.black54,
    wide: MediaQuery.sizeOf(context).width >= 900,
    themes: InheritedTheme.capture(from: context, to: nav.context),
  ));
}

class _ZDialogRoute<T> extends DialogRoute<T> {
  _ZDialogRoute({required super.context, required super.builder, required super.barrierDismissible, required super.barrierColor, required super.themes, required this.wide})
      : super(barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel);

  final bool wide;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 280);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 160);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final a = CurvedAnimation(parent: animation, curve: const Cubic(0.22, 0.8, 0.3, 1), reverseCurve: Curves.easeIn);
    final dy = wide ? 10.0 : 12.0;
    final s0 = wide ? 0.98 : 0.94;
    return FadeTransition(
      opacity: a,
      child: AnimatedBuilder(
        animation: a,
        child: child,
        builder: (context, child) {
          final t = 1 - a.value;
          final k = 1 - (1 - s0) * t;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.translationValues(0, dy * t, 0)..scaleByDouble(k, k, 1, 1),
            child: child,
          );
        },
      ),
    );
  }
}

/// Lembar pilihan sederhana: judul + daftar opsi, centang di opsi terpilih. Mengembalikan kunci yang dipilih.
Future<String?> showPickSheet(BuildContext context, String title, List<(String, String)> options, String current) {
  return showModalBottomSheet<String>(
    sheetAnimationStyle: kSheetAnimation,
    context: context,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final (id, label) in options)
          ListTile(
            title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            trailing: id == current ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.pop(c, id),
          ),
        const SizedBox(height: 8),
      ]),
    ),
  );
}


/// Menambahkan titik ribuan saat mengetik: 25000 -> 25.000 (maksimal 12 digit).
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final text = digits.isEmpty ? '' : dots(int.parse(digits));
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Angka dari isian berformat ribuan ("1.500.000" -> 1500000). null kalau kosong.
int? parseAmount(String text) {
  final d = text.replaceAll(RegExp(r'\D'), '');
  return d.isEmpty ? null : int.tryParse(d);
}

/// Membungkus dialog / lembar yang membutuhkan [TextEditingController] supaya dibuang otomatis
/// sesudah animasi tutup selesai (tidak bocor dan tidak dipakai setelah dibuang).
class TextCtrlScope extends StatefulWidget {
  const TextCtrlScope({super.key, required this.initial, required this.builder});

  final List<String> initial;
  final Widget Function(BuildContext context, List<TextEditingController> ctrls) builder;

  @override
  State<TextCtrlScope> createState() => _TextCtrlScopeState();
}

class _TextCtrlScopeState extends State<TextCtrlScope> {
  late final List<TextEditingController> _ctrls = [for (final t in widget.initial) TextEditingController(text: t)];

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _ctrls);
}
