import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../config/constants.dart';
import '../../../config/mvp_config.dart';
import '../../../config/routes.dart';
import '../../../data/email_events.dart';
import '../../../data/municipal_paperwork.dart';
import '../../../data/school_holidays.dart';
import '../../../services/holiday_reminder_service.dart';
import '../../../services/region_service.dart';

/// 2.-3. Gün — Aile takvimi: okul tatilleri eklendi.
///
/// Seçili bölgenin (Flaman / Fransız) 2026-2027 okul tatilleri gömülü
/// veriden gelir (`assets/data/school_holidays_2026_2027.json`, resmi
/// kaynaklar: Vlaanderen.be ve Fédération Wallonie-Bruxelles).
/// Tatiller takvimde kilitli blok olarak ayrı renkte görünür, sıradaki
/// tatil ve kaç gün kaldığı kartta yazılır, tatil başlamadan 14 ve 3 gün
/// önce yerel hatırlatma kurulur. Okulun kendi ek kapalı günü tek
/// dokunuşla eklenebilir. 4.-5. gün: belediye evrağı son tarihleri de
/// takvimde mercan işaretle ve yaklaşan evraklar kartında görünür.
class MvpCalendarScreen extends StatefulWidget {
  const MvpCalendarScreen({super.key});

  @override
  State<MvpCalendarScreen> createState() => _MvpCalendarScreenState();
}

class _MvpCalendarScreenState extends State<MvpCalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  SchoolHolidayCalendar? _calendar;
  bool _loadingHolidays = true;
  bool _holidaysLoadFailed = false;
  bool _remindersScheduled = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadHolidays();
  }

  Future<void> _loadHolidays() async {
    if (mounted && (_calendar != null || _holidaysLoadFailed)) {
      setState(() {
        _loadingHolidays = true;
        _holidaysLoadFailed = false;
      });
    }
    try {
      final calendar = await SchoolHolidayCalendar.load();
      if (!mounted) return;
      setState(() {
        _calendar = calendar;
        _loadingHolidays = false;
      });
      await _scheduleReminders();
    } catch (_) {
      // 10. Gün: sessiz boş durum yerine hata + tekrar dene gösterilir;
      // evrak ve e-posta kartları yine de çalışmaya devam eder.
      if (!mounted) return;
      setState(() {
        _loadingHolidays = false;
        _holidaysLoadFailed = true;
      });
    }
  }

  Future<void> _scheduleReminders() async {
    if (_remindersScheduled) return;
    final region = RegionService.selectedRegion;
    final calendar = _calendar;
    if (region == null || calendar == null) return;
    _remindersScheduled = true;
    await HolidayReminderService.scheduleForRegion(
      region,
      calendar.holidaysFor(region),
    );
  }

  BelgiumRegion? get _region => RegionService.selectedRegion;

  List<SchoolHoliday> _holidaysOnDay(DateTime day) {
    final region = _region;
    final calendar = _calendar;
    if (region == null || calendar == null) return const [];
    return calendar.holidaysOn(region, day);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final region = _region;
    final selectedDay = _selectedDay ?? _focusedDay;
    final dayHolidays = _holidaysOnDay(selectedDay);
    final nextHoliday =
        region == null || _calendar == null
            ? null
            : _calendar!.nextHoliday(region);
    final paperworkItems = PaperworkStore.items;
    final selectedPaperwork =
        paperworkItems.where((item) => item.isOnDay(selectedDay)).toList();
    final upcomingPaperwork = paperworkItems
        .where(
          (item) => item.displayStatus != PaperworkStatus.completed,
        )
        .take(3)
        .toList();
    // 7.-9. Gün: onaylanmış e-posta etkinlikleri takvimde görünür.
    final emailEvents = EmailEventStore.approved;
    final selectedEmailEvents =
        emailEvents.where((event) => event.isOnDay(selectedDay)).toList();
    final upcomingEmailEvents = emailEvents
        .where((event) => !event.date.isBefore(
              DateTime(DateTime.now().year, DateTime.now().month,
                  DateTime.now().day),
            ))
        .take(3)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aile Takvimi'),
        actions: [
          IconButton(
            tooltip: 'E-postadan takvime',
            icon: const Icon(Icons.mark_email_read_outlined),
            onPressed: () async {
              await context.push(AppRoutes.emailInbox);
              if (mounted) setState(() {});
            },
          ),
          IconButton(
            tooltip: 'Belediye evrakları',
            icon: const Icon(Icons.folder_outlined),
            onPressed: () async {
              await context.push(AppRoutes.paperwork);
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _RegionCard(
            region: region,
            onChange: () async {
              await context.push(AppRoutes.regionSelection);
              if (mounted) setState(() => _remindersScheduled = false);
              await _scheduleReminders();
            },
          ),
          const SizedBox(height: 12),
          if (region == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Okul tatillerini görmek için önce bölgeni seç. '
                  'Flaman ve Fransız topluluğunun tatil tarihleri farklıdır.',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            )
          else if (_loadingHolidays)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Expanded(child: Text('Okul tatilleri yükleniyor…')),
                  ],
                ),
              ),
            )
          else if (_holidaysLoadFailed)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.error_outline,
                  color: AppColors.error,
                ),
                title: const Text('Okul tatilleri yüklenemedi'),
                subtitle: const Text(
                  'Tatil blokları şu an gösterilemiyor. '
                  'Tekrar denemek için dokun.',
                ),
                onTap: _loadHolidays,
              ),
            )
          else if (nextHoliday != null)
            _NextHolidayCard(
              holiday: nextHoliday,
              daysLeft: _daysUntil(nextHoliday.start),
              isOngoing: nextHoliday.contains(DateTime.now()),
            )
          else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  '2026-2027 için yaklaşan okul tatili kalmadı. '
                  'Yeni öğretim yılının tarihleri resmi kaynaklarda '
                  'yayımlanınca eklenecek.',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.folder_outlined,
                color: AppColors.mvpTeal,
              ),
              title: const Text('Belediye evrakları'),
              subtitle: Text(
                upcomingPaperwork.isEmpty
                    ? 'Şablonlardan evrak ekle, son tarih kaçmasın.'
                    : upcomingPaperwork
                        .map(
                          (item) =>
                              '${item.titleTr}: ${_dayTitle(item.deadline)}',
                        )
                        .join('\n'),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await context.push(AppRoutes.paperwork);
                if (mounted) setState(() {});
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.mark_email_read_outlined,
                color: AppColors.mvpTeal,
              ),
              title: const Text('E-postadan takvime'),
              subtitle: Text(
                upcomingEmailEvents.isEmpty
                    ? 'E-posta önerilerini onayla, takvime girsin.'
                    : upcomingEmailEvents
                        .map((event) =>
                            '${event.title}: ${_dayTitle(event.date)}')
                        .join('\n'),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await context.push(AppRoutes.emailInbox);
                if (mounted) setState(() {});
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: TableCalendar(
                locale: 'tr_TR',
                firstDay: DateTime.utc(2026, 1, 1),
                lastDay: DateTime.utc(2027, 12, 31),
                focusedDay: _focusedDay,
                calendarFormat: CalendarFormat.month,
                availableCalendarFormats: const {
                  CalendarFormat.month: 'Ay',
                },
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                calendarBuilders: CalendarBuilders(
                  defaultBuilder: (context, day, focusedDay) {
                    final holidays = _holidaysOnDay(day);
                    final hasPaperwork = paperworkItems.any(
                      (item) => item.isOnDay(day),
                    );
                    final hasEmailEvent = emailEvents.any(
                      (event) => event.isOnDay(day),
                    );
                    if ((holidays.isEmpty &&
                            !hasPaperwork &&
                            !hasEmailEvent) ||
                        day.month != focusedDay.month) {
                      return null;
                    }
                    final isBreak = holidays.any((h) => h.isBreak);
                    final isCustom = holidays.any((h) => h.isCustom);
                    return Container(
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: holidays.isEmpty
                            ? null
                            : isCustom
                            ? AppColors.coral.withAlpha(30)
                            : isBreak
                            ? AppColors.mvpTealLight
                            : AppColors.warning.withAlpha(40),
                        border:
                            isCustom || hasPaperwork
                                ? Border.all(
                                    color: AppColors.coral,
                                    width: hasPaperwork ? 2 : 1,
                                  )
                                : null,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color:
                                  isCustom
                                      ? AppColors.coral
                                      : AppColors.mvpTealDark,
                            ),
                          ),
                          if (hasPaperwork || hasEmailEvent)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasPaperwork)
                                  const _DayDot(color: AppColors.coral),
                                if (hasPaperwork && hasEmailEvent)
                                  const SizedBox(width: 3),
                                if (hasEmailEvent)
                                  const _DayDot(color: AppColors.cobalt),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                ),
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = selected;
                    _focusedDay = focused;
                  });
                },
                onPageChanged: (focused) {
                  setState(() => _focusedDay = focused);
                },
                calendarStyle: CalendarStyle(
                  selectedDecoration: const BoxDecoration(
                    color: AppColors.mvpTeal,
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: AppColors.mvpTeal.withAlpha(70),
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: const BoxDecoration(
                    color: AppColors.warning,
                    shape: BoxShape.circle,
                  ),
                ),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const _CalendarLegend(),
          const SizedBox(height: 12),
          _DayDetailCard(
            day: selectedDay,
            dayTitle: _dayTitle(selectedDay),
            holidays: dayHolidays,
            paperwork: selectedPaperwork,
            emailEvents: selectedEmailEvents,
            holidaysLoaded: _calendar != null,
            isDark: isDark,
            onAddCustomDay: () async {
              final calendar = _calendar;
              if (calendar == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Tatil verisi yüklenmeden ek gün eklenemez. '
                      'Yukarıdaki karttan tekrar dene.',
                    ),
                  ),
                );
                return;
              }
              try {
                final added = await calendar.addCustomClosedDay(selectedDay);
                if (!mounted) return;
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      added
                          ? 'Okulun ek kapalı günü eklendi.'
                          : 'Bu gün zaten tatilde.',
                    ),
                  ),
                );
              } catch (_) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Ek gün kaydedilemedi, tekrar dene.'),
                  ),
                );
              }
            },
            onRemoveCustomDay: (holiday) async {
              final calendar = _calendar;
              if (calendar == null) return;
              try {
                await calendar.removeCustomClosedDay(holiday.id);
              } catch (_) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Ek gün kaldırılamadı, tekrar dene.'),
                  ),
                );
                return;
              }
              if (!mounted) return;
              setState(() {});
            },
          ),
          const SizedBox(height: 12),
          if (region != null && _calendar != null)
            _RemindersCard(
              reminders: HolidayReminderService.upcomingReminders(
                _calendar!.holidaysFor(region),
              ).take(3).toList(),
            ),
          const SizedBox(height: 12),
          const Text(
            'Tatil kaynağı: Vlaanderen.be ve Fédération '
            'Wallonie-Bruxelles (enseignement.be) — 10 Aralık 2026\u2019da '
            'kontrol edildi. Kendi okulunun takvimini de kontrol et.\n'
            'Belediye evrakları resmi bilgi değildir, belediyenizden '
            'teyit edin.\n'
            'E-postanız saklanmaz, sadece tarih önerilir. '
            'Test e-postaları (Gmail henüz bağlı değil).',
            style: TextStyle(fontSize: 12, color: AppColors.slate),
          ),
        ],
      ),
    );
  }

  int _daysUntil(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(day.year, day.month, day.day).difference(today).inDays;
  }

  String _dayTitle(DateTime day) {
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
}

class _NextHolidayCard extends StatelessWidget {
  const _NextHolidayCard({
    required this.holiday,
    required this.daysLeft,
    required this.isOngoing,
  });

  final SchoolHoliday holiday;
  final int daysLeft;
  final bool isOngoing;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.mvpTealLight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.beach_access, color: AppColors.mvpTeal),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOngoing
                        ? 'Şu an tatilde: ${holiday.nameTr}'
                        : 'Sıradaki tatil: ${holiday.nameTr}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    isOngoing
                        ? '${_shortRange(holiday)} arasında tatildesiniz.'
                        : daysLeft == 0
                        ? 'Bugün başlıyor — ${_shortRange(holiday)}'
                        : '$daysLeft gün kaldı — ${_shortRange(holiday)}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _shortRange(SchoolHoliday holiday) {
    String fmt(DateTime d) =>
        '${d.day} ${_shortMonths[d.month - 1]} ${d.year}';
    if (holiday.isSingleDay) return fmt(holiday.start);
    return '${fmt(holiday.start)} – ${fmt(holiday.end)}';
  }

  static const _shortMonths = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
}

class _DayDetailCard extends StatelessWidget {
  const _DayDetailCard({
    required this.day,
    required this.dayTitle,
    required this.holidays,
    required this.paperwork,
    required this.emailEvents,
    required this.holidaysLoaded,
    required this.isDark,
    required this.onAddCustomDay,
    required this.onRemoveCustomDay,
  });

  final DateTime day;
  final String dayTitle;
  final List<SchoolHoliday> holidays;
  final List<PaperworkItem> paperwork;
  final List<ApprovedEmailEvent> emailEvents;
  final bool holidaysLoaded;
  final bool isDark;
  final VoidCallback onAddCustomDay;
  final void Function(SchoolHoliday holiday) onRemoveCustomDay;

  @override
  Widget build(BuildContext context) {
    SchoolHoliday? customHoliday;
    for (final holiday in holidays) {
      if (holiday.isCustom) {
        customHoliday = holiday;
        break;
      }
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dayTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            if (holidays.isEmpty &&
                paperwork.isEmpty &&
                emailEvents.isEmpty)
              Text(
                holidaysLoaded
                    ? 'Bu günde tatil, evrak son tarihi veya '
                        'e-postadan eklenen etkinlik yok.'
                    : 'Bu günde evrak son tarihi veya e-postadan '
                        'eklenen etkinlik yok. Tatil bilgisi yüklenemediği '
                        'için tatil durumu bilinmiyor.',
                style: TextStyle(
                  fontSize: 14,
                  color:
                      isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.slate,
                ),
              )
            else if (holidays.isNotEmpty)
              ...holidays.map(
                (holiday) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            holiday.isCustom
                                ? Icons.school_outlined
                                : Icons.lock_outline,
                            size: 18,
                            color: AppColors.mvpTeal,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              holiday.nameTr,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            holiday.isCustom ? 'Ek gün' : 'Tatil',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.slate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        holiday.isSingleDay
                            ? 'Okul kapalı — tek gün.'
                            : 'Okul kapalı — ${_rangeText(holiday)}.',
                        style: const TextStyle(fontSize: 13),
                      ),
                      if (holiday.note != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          holiday.note!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.slate,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (paperwork.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Bu gün son tarihli evraklar',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              ...paperwork.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        size: 18,
                        color: AppColors.coral,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(item.titleTr)),
                      Text(
                        item.displayStatus.label,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.slate,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Text(
                'Resmi bilgi değildir, belediyenizden teyit edin.',
                style: TextStyle(fontSize: 12, color: AppColors.slate),
              ),
            ],
            if (emailEvents.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Bu gün e-postadan eklenenler',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              ...emailEvents.map(
                (event) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_available_outlined,
                        size: 18,
                        color: AppColors.cobalt,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(event.title)),
                      if (event.timeLabel != null)
                        Text(
                          event.timeLabel!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.slate,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (customHoliday != null)
              TextButton(
                onPressed: () => onRemoveCustomDay(customHoliday!),
                child: const Text('Bu ek günü kaldır'),
              )
            else if (holidays.isEmpty)
              FilledButton.tonal(
                onPressed: onAddCustomDay,
                child: const Text('Okulumuzun kapalı günü olarak ekle'),
              ),
          ],
        ),
      ),
    );
  }

  static String _rangeText(SchoolHoliday holiday) {
    String fmt(DateTime d) =>
        '${d.day} ${_shortMonths[d.month - 1]} ${d.year}';
    return '${fmt(holiday.start)} – ${fmt(holiday.end)}';
  }

  static const _shortMonths = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
}

class _RemindersCard extends StatelessWidget {
  const _RemindersCard({required this.reminders});

  final List<({SchoolHoliday holiday, int daysBefore, DateTime date})>
  reminders;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Yaklaşan hatırlatmalar',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (reminders.isEmpty)
              const Text(
                'Yaklaşan tatil hatırlatması yok.',
                style: TextStyle(fontSize: 14),
              )
            else
              ...reminders.map(
                (reminder) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_outlined,
                        size: 18,
                        color: AppColors.mvpTeal,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${reminder.holiday.nameTr} başlamadan '
                          '${reminder.daysBefore} gün önce — '
                          '${reminder.date.day} '
                          '${_shortMonths[reminder.date.month - 1]} '
                          '${reminder.date.year}, 09.00',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static const _shortMonths = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
}

class _RegionCard extends StatelessWidget {
  final BelgiumRegion? region;
  final VoidCallback onChange;

  const _RegionCard({required this.region, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      color: isDark ? AppColors.darkCard : AppColors.mvpTealLight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined, color: AppColors.mvpTeal),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Okul bölgesi',
                    style: TextStyle(fontSize: 12, color: AppColors.slate),
                  ),
                  Text(
                    region?.label ?? 'Bölge seçilmedi',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (region == null)
                    const Text(
                      'Okul tatillerini görmek için bölge seç.',
                      style: TextStyle(fontSize: 13),
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: onChange,
              child: Text(region == null ? 'Bölge seç' : 'Değiştir'),
            ),
          ],
        ),
      ),
    );
  }
}


/// 10. Gün: üç işin takvimdeki renk/işaret anlamları tek yerde.
class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        _LegendItem(color: AppColors.mvpTealLight, label: 'Okul tatili'),
        _LegendItem(color: AppColors.warning, label: 'Tek günlük tatil'),
        _LegendItem(
          color: AppColors.coral,
          label: 'Evrak son tarihi / ek kapalı gün',
          isDot: true,
        ),
        _LegendItem(
          color: AppColors.cobalt,
          label: 'E-postadan eklenen',
          isDot: true,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.isDot = false,
  });

  final Color color;
  final String label;
  final bool isDot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isDot ? 8 : 14,
          height: isDot ? 8 : 14,
          decoration: BoxDecoration(
            color: color,
            shape: isDot ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isDot ? null : BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.slate),
        ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
