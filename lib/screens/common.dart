import 'package:flutter/material.dart';
import '../format.dart';
import '../services/db.dart';
import '../theme.dart';
import '../widgets.dart';

/// Yükleme göstergesi (sayfa içi).
class LoadingBox extends StatelessWidget {
  final String? label;
  const LoadingBox({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.6, color: C.green)),
            if (label != null) ...[
              const SizedBox(height: 12),
              Text(label!, style: tx(13, color: C.sub)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hata + tekrar dene.
class ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorBox({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return CardBox(
      color: C.redSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline_rounded, color: C.red, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(message, style: tx(13.5, w: FontWeight.w500, color: C.red, h: 1.4))),
            ],
          ),
          const SizedBox(height: 12),
          PrimaryButton(label: 'Tekrar Dene', bg: Colors.white, fg: C.red, height: 40, onTap: onRetry),
        ],
      ),
    );
  }
}

/// Boş liste bilgisi.
class EmptyBox extends StatelessWidget {
  final String text;
  final IconData icon;
  const EmptyBox({super.key, required this.text, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Column(
        children: [
          Icon(icon, color: C.sub, size: 28),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: tx(13, color: C.sub, h: 1.4)),
        ],
      ),
    );
  }
}

/// Onay penceresi.
Future<bool> confirmDialog(BuildContext context, {required String title, required String body, String confirm = 'Evet', String cancel = 'Vazgeç'}) async {
  final res = await showDialog<bool>(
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
            const SizedBox(height: 10),
            Text(body, style: tx(13.5, color: C.sub, h: 1.45)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(label: cancel, bg: C.lav, fg: C.ink, onTap: () => Navigator.of(ctx).pop(false)),
                ),
                const SizedBox(width: 10),
                Expanded(child: PrimaryButton(label: confirm, onTap: () => Navigator.of(ctx).pop(true))),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return res ?? false;
}

/// Form alanı etiketi.
class FieldLabel extends StatelessWidget {
  final String text;
  final bool required;
  const FieldLabel(this.text, {super.key, this.required = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: text, style: tx(12.5, w: FontWeight.w600, color: C.sub)),
            if (required) TextSpan(text: ' *', style: tx(12.5, w: FontWeight.w700, color: C.red)),
          ],
        ),
      ),
    );
  }
}

/// Yoklama durumu çipi.
class StatusChip extends StatelessWidget {
  final int status;
  final double fontSize;
  const StatusChip(this.status, {super.key, this.fontSize = 11.5});

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      0 => SoftChip(text: 'Katıldı', bg: C.greenSoft, fg: C.greenDark, fontSize: fontSize, icon: Icons.check_circle_rounded),
      1 => SoftChip(text: 'Devamsız', bg: C.redSoft, fg: C.red, fontSize: fontSize, icon: Icons.cancel_rounded),
      _ => SoftChip(text: 'İzinli', bg: C.blueSoft, fg: C.blue, fontSize: fontSize, icon: Icons.event_busy_rounded),
    };
  }
}

/// Tarih seçtiren kompakt satır: < tarih >
class DateStepper extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  final bool allowFuture;
  const DateStepper({super.key, required this.date, required this.onChanged, this.allowFuture = false});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final canNext = allowFuture || dateOnly(date).isBefore(dateOnly(today));
    return Row(
      children: [
        CircleIconButton(icon: Icons.chevron_left_rounded, onTap: () => onChanged(date.subtract(const Duration(days: 1)))),
        Expanded(
          child: Column(
            children: [
              Text(trDateShort(date), style: tx(15, w: FontWeight.w600)),
              const SizedBox(height: 1),
              Text(dateOnly(date) == dateOnly(today) ? 'Bugün' : kDayNames[dayIndex(date)], style: tx(11.5, color: C.sub)),
            ],
          ),
        ),
        CircleIconButton(
          icon: Icons.chevron_right_rounded,
          onTap: canNext ? () => onChanged(date.add(const Duration(days: 1))) : null,
          bg: canNext ? C.lav : C.lav.withValues(alpha: 0.4),
          fg: canNext ? C.greenDark : C.sub,
        ),
      ],
    );
  }
}

/// API'den dönen Future'ı yükleniyor / hata / veri olarak gösterir.
class AsyncSection<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final String? loadingLabel;
  const AsyncSection({super.key, required this.future, required this.builder, required this.onRetry, this.loadingLabel});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return LoadingBox(label: loadingLabel);
        if (snap.hasError) return ErrorBox(message: errorText(snap.error!), onRetry: onRetry);
        if (!snap.hasData) return EmptyBox(text: 'Kayıt bulunamadı.');
        return builder(snap.data as T);
      },
    );
  }
}

int toMinutes(String t) {
  final p = t.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

/// Dersin zamana göre durumu: kind 0 tamamlandı, 1 şu an, 2 gelecek.
({int kind, String label}) lessonState(int day, int slot) {
  final now = DateTime.now();
  final todayIdx = dayIndex(now);
  final start = kLessonTimes[slot].$1;
  final end = kLessonTimes[slot].$2;
  final nowMin = now.hour * 60 + now.minute;
  final s = toMinutes(start), e = toMinutes(end);
  if (day < todayIdx) return (kind: 0, label: 'Tamamlandı');
  if (day > todayIdx) return (kind: 2, label: start);
  if (nowMin >= e) return (kind: 0, label: 'Tamamlandı');
  if (nowMin >= s) return (kind: 1, label: 'Şu An');
  return (kind: 2, label: '$start’de');
}

String greetingForHour(int hour) {
  if (hour < 12) return 'Günaydın';
  if (hour < 18) return 'İyi Günler';
  return 'İyi Akşamlar';
}
