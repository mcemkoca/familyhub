import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../config/constants.dart';
import '../../../config/mvp_config.dart';
import '../../../config/routes.dart';
import '../../../services/region_service.dart';

/// 1. Gün — Aile takvimi iskeleti.
///
/// Ay görünümü ve gün seçimi çalışır; etkinlik listesi ise bilinçli olarak
/// boştur: okul tatilleri 2.-3. günlerde, belediye evrakları 4.-5. günlerde
/// eklenecek. Sahte tatil tarihi gösterilmez — boş durum açıkça yazılır.
class MvpCalendarScreen extends StatefulWidget {
  const MvpCalendarScreen({super.key});

  @override
  State<MvpCalendarScreen> createState() => _MvpCalendarScreenState();
}

class _MvpCalendarScreenState extends State<MvpCalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final region = RegionService.selectedRegion;
    final selectedDay = _selectedDay ?? _focusedDay;

    return Scaffold(
      appBar: AppBar(title: const Text('Aile Takvimi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _RegionCard(
            region: region,
            onChange: () => context.push(AppRoutes.regionSelection),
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
                // 1. gün: henüz etkinlik yok — liste bilinçli olarak boş.
                eventLoader: (day) => const [],
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = selected;
                    _focusedDay = focused;
                  });
                },
                onPageChanged: (focused) {
                  _focusedDay = focused;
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
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _dayTitle(selectedDay),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Bu günde henüz etkinlik yok.',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.slate,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withAlpha(20),
                      borderRadius: BorderRadius.circular(AppRadius.medium),
                    ),
                    child: const Text(
                      'Okul tatilleri 2. günde, belediye evrakları 4. günde '
                      'bu takvime eklenecek.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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
