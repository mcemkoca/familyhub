import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/constants.dart';
import '../../../data/municipal_paperwork.dart';
import '../../../services/paperwork_reminder_service.dart';

/// 4.-5. Gün — Belediye evrakları.
///
/// 8 hazır şablon (ikamet, kimlik, aile birleşimi, doğum, okul kaydı,
/// adres, vergi, çocuk parası): sade Türkçe açıklama, gerekli belgeler,
/// resmi kaynak bağlantısı ve görünür "resmi bilgi değildir" uyarısı.
/// Kullanıcı şablonu kendi son tarihiyle 1 dakikadan kısa sürede ekler;
/// 30 / 7 / 1 gün kala hatırlatma kurulur, evrak aile takviminde de görünür.
class MvpPaperworkScreen extends StatefulWidget {
  const MvpPaperworkScreen({super.key});

  @override
  State<MvpPaperworkScreen> createState() => _MvpPaperworkScreenState();
}

class _MvpPaperworkScreenState extends State<MvpPaperworkScreen> {
  PaperworkCatalog? _catalog;
  bool _loadFailed = false;
  List<PaperworkItem> _items = PaperworkStore.items;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    try {
      final catalog = await PaperworkCatalog.load();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _loadFailed = false;
      });
    } catch (_) {
      // 6. Gün ara kontrol: sonsuz "yükleniyor" yerine hata durumu + tekrar dene.
      if (!mounted) return;
      setState(() => _loadFailed = true);
    }
  }

  void _refreshItems() {
    if (mounted) setState(() => _items = PaperworkStore.items);
  }

  Future<void> _openTemplate(PaperworkTemplate template) async {
    final catalog = _catalog;
    if (catalog == null) return;
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _PaperworkDetailScreen(
          template: template,
          disclaimerTr: catalog.disclaimerTr,
          checkedAt: catalog.checkedAt,
        ),
      ),
    );
    if (added == true) {
      _refreshItems();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Evrak eklendi. Hatırlatmalar: son tarihe 30, 7 ve 1 gün kala.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _toggleCompleted(PaperworkItem item) async {
    try {
      await _toggleCompletedInner(item);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Evrak güncellenemedi, tekrar dene.'),
        ),
      );
    }
  }

  Future<void> _toggleCompletedInner(PaperworkItem item) async {
    final completed = item.displayStatus != PaperworkStatus.completed;
    var updated = item.copyWith(
      status: completed
          ? PaperworkStatus.completed
          : PaperworkStatus.waiting,
    );
    if (completed) {
      await PaperworkReminderService.cancelForItem(item);
      updated = updated.copyWith(notificationIds: const []);
    } else {
      final ids = await PaperworkReminderService.scheduleForItem(updated);
      updated = updated.copyWith(notificationIds: ids);
    }
    await PaperworkStore.update(updated);
    _refreshItems();
  }

  Future<void> _deleteItem(PaperworkItem item) async {
    try {
      await PaperworkReminderService.cancelForItem(item);
      await PaperworkStore.remove(item.id);
      _refreshItems();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Evrak kaldırılamadı, tekrar dene.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog;
    return Scaffold(
      appBar: AppBar(title: const Text('Belediye Evrakları')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.warning.withAlpha(28),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      catalog?.disclaimerTr ??
                          'Resmi bilgi değildir, belediyenizden teyit edin.',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Evraklarım',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_items.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Henüz evrak eklemedin. Aşağıdaki şablonlardan birini '
                  'seç, son tarihini gir; hatırlatmalar otomatik kurulur '
                  've evrak takviminde görünür.',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            )
          else
            ..._items.map(
              (item) => Card(
                child: ListTile(
                  leading: Icon(
                    item.displayStatus == PaperworkStatus.completed
                        ? Icons.check_circle
                        : Icons.description_outlined,
                    color: _statusColor(item.displayStatus),
                  ),
                  title: Text(item.titleTr),
                  subtitle: Text(
                    'Son tarih: ${_formatDate(item.deadline)}'
                    '${_daysLeftText(item)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(
                        label: Text(
                          item.displayStatus.label,
                          style: const TextStyle(fontSize: 12),
                        ),
                        side: BorderSide(
                          color: _statusColor(item.displayStatus),
                        ),
                      ),
                      IconButton(
                        tooltip:
                            item.displayStatus == PaperworkStatus.completed
                                ? 'Bekliyor olarak işaretle'
                                : 'Tamamlandı olarak işaretle',
                        icon: Icon(
                          item.displayStatus == PaperworkStatus.completed
                              ? Icons.undo
                              : Icons.check,
                        ),
                        onPressed: () => _toggleCompleted(item),
                      ),
                      IconButton(
                        tooltip: 'Evrağı kaldır',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteItem(item),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          const Text(
            'Şablonlar',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (catalog == null && _loadFailed)
            Card(
              child: ListTile(
                leading:
                    const Icon(Icons.error_outline, color: AppColors.error),
                title: const Text('Şablonlar yüklenemedi'),
                subtitle: const Text('Tekrar denemek için dokun.'),
                onTap: _loadCatalog,
              ),
            )
          else if (catalog == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Şablonlar yükleniyor…'),
              ),
            )
          else if (catalog.templates.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Şu an gösterilecek evrak şablonu yok. '
                  'Evrakların ve hatırlatmaların çalışmaya devam eder.',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            )
          else
            ...catalog.templates.map(
              (template) => Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.folder_outlined,
                    color: AppColors.mvpTeal,
                  ),
                  title: Text(template.titleTr),
                  subtitle: Text(
                    template.titleNl.isEmpty
                        ? template.whereTr
                        : '${template.titleNl} · ${template.titleFr}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openTemplate(template),
                ),
              ),
            ),
          if (catalog != null && catalog.checkedAt.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Şablon bilgileri ${catalog.checkedAt} tarihinde resmi '
              'kaynaklardan kontrol edildi.',
              style: const TextStyle(fontSize: 12, color: AppColors.slate),
            ),
          ],
        ],
      ),
    );
  }

  static Color _statusColor(PaperworkStatus status) {
    switch (status) {
      case PaperworkStatus.waiting:
        return AppColors.mvpTeal;
      case PaperworkStatus.completed:
        return AppColors.success;
      case PaperworkStatus.expired:
        return AppColors.error;
    }
  }

  static String _daysLeftText(PaperworkItem item) {
    if (item.displayStatus == PaperworkStatus.completed) return '';
    final days = item.daysLeft;
    if (days < 0) return ' · ${-days} gün geçti';
    if (days == 0) return ' · bugün son tarih';
    if (days == 1) return ' · yarın son tarih';
    return ' · $days gün kaldı';
  }
}

class _PaperworkDetailScreen extends StatelessWidget {
  const _PaperworkDetailScreen({
    required this.template,
    required this.disclaimerTr,
    required this.checkedAt,
  });

  final PaperworkTemplate template;
  final String disclaimerTr;
  final String checkedAt;

  Future<void> _addWithDeadline(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      helpText: 'Son tarihi seç',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
      initialDate: now.add(const Duration(days: 30)),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !context.mounted) return;
    try {
      final item = await PaperworkStore.add(
        template: template,
        deadline: picked,
      );
      final ids = await PaperworkReminderService.scheduleForItem(item);
      await PaperworkStore.update(item.copyWith(notificationIds: ids));
      if (context.mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Evrak eklenemedi, tekrar dene.'),
        ),
      );
    }
  }

  Future<void> _openLink(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bağlantı açılamadı: $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(template.titleTr)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (template.titleNl.isNotEmpty)
            Text(
              '${template.titleNl} · ${template.titleFr}',
              style: const TextStyle(fontSize: 13, color: AppColors.slate),
            ),
          const SizedBox(height: 16),
          _Section(title: 'Bu nedir?', body: template.whatTr),
          _Section(title: 'Nereye başvurulur?', body: template.whereTr),
          _Section(title: 'Son tarih kuralı', body: template.deadlineTr),
          const Text(
            'Gerekli belgeler',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (template.documentsTr.isEmpty)
            Text(
              template.documentsNoteTr.isEmpty
                  ? 'Bu şablon için doğrulanmış bir belge listesi yok; '
                      'belediyenizin sayfasından kontrol edin.'
                  : template.documentsNoteTr,
              style: const TextStyle(fontSize: 14),
            )
          else
            ...template.documentsTr.map(
              (document) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: AppColors.mvpTeal,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(document)),
                  ],
                ),
              ),
            ),
          if (template.documentsTr.isNotEmpty &&
              template.documentsNoteTr.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              template.documentsNoteTr,
              style: const TextStyle(fontSize: 13, color: AppColors.slate),
            ),
          ],
          if (template.amountsNoteTr != null &&
              template.amountsNoteTr!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Section(title: 'Tutarlar', body: template.amountsNoteTr!),
          ],
          if (template.flags.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              color: AppColors.warning.withAlpha(28),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dikkat: doğrulanamayan noktalar',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...template.flags.map(
                      (flag) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $flag'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Resmi kaynaklar',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (template.officialLinks.isEmpty)
            const Text(
              'Bu şablon için doğrulanmış resmi bağlantı yok; '
              'belediyenizin sayfasından kontrol edin.',
              style: TextStyle(fontSize: 14),
            )
          else
            ...template.officialLinks.map(
            (link) => Card(
              child: ListTile(
                leading: const Icon(
                  Icons.open_in_new,
                  color: AppColors.mvpTeal,
                ),
                title: Text(
                  link,
                  style: const TextStyle(fontSize: 13),
                ),
                onTap: () => _openLink(context, link),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: AppColors.warning.withAlpha(28),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                disclaimerTr,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (checkedAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Kontrol tarihi: $checkedAt',
              style: const TextStyle(fontSize: 12, color: AppColors.slate),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _addWithDeadline(context),
            icon: const Icon(Icons.add),
            label: const Text('Son tarihle ekle'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.mvpTeal,
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ekleyince son tarihe 30, 7 ve 1 gün kala hatırlatma kurulur '
            've evrak aile takviminde görünür.',
            style: TextStyle(fontSize: 13, color: AppColors.slate),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    if (body.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(fontSize: 14, height: 1.4)),
        ],
      ),
    );
  }
}

String _formatDate(DateTime day) {
  const months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];
  return '${day.day} ${months[day.month - 1]} ${day.year}';
}
