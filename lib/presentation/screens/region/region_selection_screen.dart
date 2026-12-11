import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../config/constants.dart';
import '../../../config/mvp_config.dart';
import '../../../config/routes.dart';
import '../../../services/region_service.dart';

/// 1. Gün — Bölge seçimi (ilk açılış / ayarlardan değiştirme).
///
/// Belçika'da okul tatilleri Flaman ve Fransız topluluklarında farklıdır.
/// Bu seçim 2. günde eklenecek tatil verisinin hangi takvimi göstereceğini
/// belirler. Seçim Ayarlar'dan ve Takvim ekranından değiştirilebilir.
class RegionSelectionScreen extends StatefulWidget {
  const RegionSelectionScreen({super.key});

  @override
  State<RegionSelectionScreen> createState() => _RegionSelectionScreenState();
}

class _RegionSelectionScreenState extends State<RegionSelectionScreen> {
  BelgiumRegion? _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selected = RegionService.selectedRegion;
  }

  /// 10. Gün: Takvim/Ayarlar'dan push ile gelindiyse geri dönülür
  /// (geri yığını korunur); ilk açılış yönlendirmesinde Hub'a gidilir.
  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.hub);
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bölge kaydedilemedi, tekrar dene.'),
      ),
    );
  }

  Future<void> _saveAndContinue() async {
    final region = _selected;
    if (region == null || _saving) return;
    setState(() => _saving = true);
    try {
      await RegionService.saveRegion(region);
    } catch (_) {
      // Kayıt başarısızsa sessizce devam etme: kullanıcı seçimin
      // kaydedilmediğini görsün ve tekrar deneyebilsin.
      if (!mounted) return;
      setState(() => _saving = false);
      _showSaveError();
      return;
    }
    if (!mounted) return;
    _leave();
  }

  Future<void> _dismiss() async {
    if (_saving) return;
    // Zaten seçili bir bölge varsa "Daha sonra" sadece geri dönmektir;
    // ilk açılış susturma bayrağına dokunulmaz.
    if (RegionService.selectedRegion != null && context.canPop()) {
      context.pop();
      return;
    }
    setState(() => _saving = true);
    try {
      await RegionService.dismissRegionPrompt();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSaveError();
      return;
    }
    if (!mounted) return;
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Bölgeni seç')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Okul tatilleri bölgene göre değişir',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Belçika’da okul tatilleri Flaman ve Fransız topluluklarında '
                'farklıdır. Bölgeni seç, takvimin doğru gelsin.',
                style: TextStyle(
                  fontSize: 15,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.slate,
                ),
              ),
              const SizedBox(height: 24),
              ...BelgiumRegion.values.map(
                (region) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RegionCard(
                    region: region,
                    selected: _selected == region,
                    onTap: () => setState(() => _selected = region),
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: _selected == null || _saving ? null : _saveAndContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.mvpTeal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Devam et',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving ? null : _dismiss,
                child: const Text('Daha sonra'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Seçimini Ayarlar’dan ve Takvim ekranından değiştirebilirsin.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.slate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegionCard extends StatelessWidget {
  final BelgiumRegion region;
  final bool selected;
  final VoidCallback onTap;

  const _RegionCard({
    required this.region,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.large),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.mvpTeal.withAlpha(20)
              : (isDark ? AppColors.darkCard : AppColors.card),
          borderRadius: BorderRadius.circular(AppRadius.large),
          border: Border.all(
            color: selected ? AppColors.mvpTeal : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected ? AppColors.mvpTeal : AppColors.border,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.school_outlined,
                color: selected ? Colors.white : AppColors.slate,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    region.label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    region.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.slate,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColors.mvpTeal : AppColors.slateLight,
            ),
          ],
        ),
      ),
    );
  }
}
