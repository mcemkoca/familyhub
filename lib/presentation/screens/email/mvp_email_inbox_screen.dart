import 'package:flutter/material.dart';

import '../../../config/constants.dart';
import '../../../data/email_events.dart';

/// 7.-9. Gün — E-postadan takvime: onay ekranı.
///
/// Öneriler kart olarak gösterilir: çıkarılan tarih, saat ve yer.
/// Kullanıcı onaylar, düzeltir veya "bu bir etkinlik değil" der;
/// onaylanmayan hiçbir şey takvime girmez. Kabul hedefi: onay akışı
/// 20 saniyenin altında (tek dokunuşla onay).
///
/// Gmail bu sürümde bağlı DEĞİLDİR: kaynak stub'dır ve gömülü 20 test
/// e-postasını gösterir; ekranda açıkça etiketlenir. Gizlilik cümlesi
/// her zaman görünürdür.
class MvpEmailInboxScreen extends StatefulWidget {
  const MvpEmailInboxScreen({super.key, this.source});

  /// Testte değiştirilebilir; varsayılan stub (test e-postaları).
  final EmailSuggestionSource? source;

  @override
  State<MvpEmailInboxScreen> createState() => _MvpEmailInboxScreenState();
}

class _MvpEmailInboxScreenState extends State<MvpEmailInboxScreen> {
  late final EmailSuggestionSource _source =
      widget.source ?? StubEmailSuggestionSource();
  List<EmailSuggestion>? _suggestions;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final suggestions = await _source.fetchSuggestions();
      if (!mounted) return;
      setState(() {
        _suggestions = suggestions;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadFailed = true);
    }
  }

  List<EmailSuggestion> get _pending {
    final all = _suggestions ?? const <EmailSuggestion>[];
    final dismissed = EmailEventStore.dismissedIds;
    final approvedIds =
        EmailEventStore.approved.map((e) => e.sourceSuggestionId).toSet();
    return all
        .where((s) => !dismissed.contains(s.id) && !approvedIds.contains(s.id))
        .toList();
  }

  void _showSaveError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kaydedilemedi, tekrar dene.'),
      ),
    );
  }

  Future<void> _approve(EmailSuggestion suggestion) async {
    final extracted = suggestion.extracted;
    if (extracted.date == null) {
      await _edit(suggestion);
      return;
    }
    try {
      await EmailEventStore.approve(
        suggestion: suggestion,
        title: suggestion.title,
        date: extracted.date!,
        timeLabel: extracted.timeLabel,
        place: extracted.place,
      );
    } catch (_) {
      _showSaveError();
      return;
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Takvime eklendi.')),
    );
  }

  Future<void> _dismiss(EmailSuggestion suggestion) async {
    try {
      await EmailEventStore.dismiss(suggestion.id);
    } catch (_) {
      _showSaveError();
      return;
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Anlaşıldı, bu öneri bir daha gösterilmeyecek.'),
      ),
    );
  }

  Future<void> _edit(EmailSuggestion suggestion) async {
    final extracted = suggestion.extracted;
    final titleController = TextEditingController(text: suggestion.title);
    final timeController =
        TextEditingController(text: extracted.timeLabel ?? '');
    final placeController = TextEditingController(text: extracted.place ?? '');
    var pickedDate = extracted.date ?? DateTime.now();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Öneriyi düzelt'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Başlık'),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: Text(_formatDate(pickedDate)),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: dialogContext,
                      helpText: 'Tarihi seç',
                      cancelText: 'Vazgeç',
                      confirmText: 'Seç',
                      initialDate: pickedDate,
                      firstDate: DateTime(DateTime.now().year - 1),
                      lastDate: DateTime(DateTime.now().year + 3),
                    );
                    if (picked != null) {
                      setDialogState(() => pickedDate = picked);
                    }
                  },
                ),
                TextField(
                  controller: timeController,
                  decoration: const InputDecoration(
                    labelText: 'Saat (örn. 18:30, boş bırakılabilir)',
                  ),
                  keyboardType: TextInputType.datetime,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: placeController,
                  decoration: const InputDecoration(labelText: 'Yer'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Onayla ve ekle'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await EmailEventStore.approve(
        suggestion: suggestion,
        title: titleController.text.trim().isEmpty
          ? suggestion.title
            : titleController.text.trim(),
        date: pickedDate,
        timeLabel: timeController.text.trim().isEmpty
            ? null
            : timeController.text.trim(),
        place: placeController.text.trim().isEmpty
            ? null
            : placeController.text.trim(),
      );
    } catch (_) {
      _showSaveError();
      return;
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Düzeltilmiş haliyle takvime eklendi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = _pending;
    final approved = EmailEventStore.approved;
    return Scaffold(
      appBar: AppBar(title: const Text('E-postadan Takvime')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.mvpTealLight,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lock_outline, color: AppColors.mvpTeal),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _source.labelTr,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'E-postanız saklanmaz, sadece tarih önerilir. '
                    'Hiçbir şey onayınız olmadan takvime eklenmez.',
                    style: TextStyle(fontSize: 14),
                  ),
                  if (_source.isStub) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Gmail henüz bağlı değil; aşağıdaki öneriler '
                      'gömülü test e-postalarından çıkarılır.',
                      style: TextStyle(fontSize: 13, color: AppColors.slate),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Onay bekleyen öneriler',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_loadFailed)
            Card(
              child: ListTile(
                leading: const Icon(Icons.error_outline, color: AppColors.error),
                title: const Text('Öneriler yüklenemedi'),
                subtitle: const Text('Tekrar denemek için dokun.'),
                onTap: _load,
              ),
            )
          else if (_suggestions == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Öneriler yükleniyor…'),
              ),
            )
          else if (pending.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Onay bekleyen öneri yok. Yeni e-posta geldiğinde '
                  'tarih önerisi burada görünür.',
                ),
              ),
            )
          else
            ...pending.map((suggestion) => _SuggestionCard(
                  suggestion: suggestion,
                  dateLabel: suggestion.extracted.date == null
                      ? 'Tarih bulunamadı — düzeltip ekleyebilirsin'
                      : _formatDate(suggestion.extracted.date!),
                  onApprove: () => _approve(suggestion),
                  onEdit: () => _edit(suggestion),
                  onDismiss: () => _dismiss(suggestion),
                )),
          const SizedBox(height: 20),
          const Text(
            'Takvime eklenenler',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (approved.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Henüz onayladığın bir e-posta etkinliği yok.'),
              ),
            )
          else
            ...approved.map(
              (event) => Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.event_available_outlined,
                    color: AppColors.mvpTeal,
                  ),
                  title: Text(event.title),
                  subtitle: Text(
                    [
                      _formatDate(event.date),
                      if (event.timeLabel != null) event.timeLabel!,
                      if (event.place != null) event.place!,
                    ].join(' · '),
                  ),
                  trailing: IconButton(
                    tooltip: 'Takvimden kaldır',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      try {
                        await EmailEventStore.removeApproved(event.id);
                      } catch (_) {
                        _showSaveError();
                        return;
                      }
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime day) {
    const months = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.dateLabel,
    required this.onApprove,
    required this.onEdit,
    required this.onDismiss,
  });

  final EmailSuggestion suggestion;
  final String dateLabel;
  final VoidCallback onApprove;
  final VoidCallback onEdit;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final extracted = suggestion.extracted;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              suggestion.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              suggestion.from,
              style: const TextStyle(fontSize: 12, color: AppColors.slate),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_month_outlined,
                    size: 18, color: AppColors.mvpTeal),
                const SizedBox(width: 8),
                Expanded(child: Text(dateLabel)),
                if (extracted.timeLabel != null) ...[
                  const Icon(Icons.schedule_outlined,
                      size: 18, color: AppColors.mvpTeal),
                  const SizedBox(width: 4),
                  Text(extracted.timeLabel!),
                ],
              ],
            ),
            if (extracted.place != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.place_outlined,
                      size: 18, color: AppColors.mvpTeal),
                  const SizedBox(width: 8),
                  Expanded(child: Text(extracted.place!)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.check),
                  label: const Text('Onayla'),
                ),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Düzelt'),
                ),
                TextButton(
                  onPressed: onDismiss,
                  child: const Text('Bu bir etkinlik değil'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
