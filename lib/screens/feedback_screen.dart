import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/feedback_service.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  int _selectedVote = 0;
  String _selectedActivity = 'Hafif Yürüyüş';
  final TextEditingController _noteController = TextEditingController();
  bool _submitting = false;

  static const List<String> _activities = [
    'Oturma / Masa Başı',
    'Hafif Yürüyüş',
    'Tempolu Yürüyüş',
    'Egzersiz / Koşu',
    'Açık Alan Bekleme',
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Konfor Geri Bildirimi',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const InfoNote(
                icon: Icons.tune,
                text:
                    'Geri bildirimleriniz kişisel ısıl konfor kalibrasyonunuzu günceller '
                    've saati olmayan kullanıcılar için aktivite/konfor bağlamı sağlar.',
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Şu anki ısıl hissiniz',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: p.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    AdaptiveGrid(
                      minItemWidth: 95,
                      maxColumns: 5,
                      spacing: 8,
                      children: [
                        for (final o in feedbackOptions)
                          ChoiceChip(
                            label: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(o.$2, style: const TextStyle(fontSize: 18)),
                                Text(
                                  o.$3,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ],
                            ),
                            selected: _selectedVote == o.$1,
                            onSelected: (_) => setState(() => _selectedVote = o.$1),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mevcut aktivite durumunuz',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: p.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedActivity,
                      items: _activities
                          .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedActivity = val);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _noteController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Ek not (isteğe bağlı)',
                        hintText: 'Örn: Rüzgarlı açık alanda yürüyüş...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: _submitting
                      ? null
                      : () async {
                          setState(() => _submitting = true);
                          final ok = await submitFeedback(
                            ref,
                            vote: _selectedVote,
                            activity: _selectedActivity,
                            note: _noteController.text,
                          );
                          if (!mounted) return;
                          setState(() => _submitting = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Geri bildiriminiz kaydedildi.'
                                    : 'Hava durumu verisi henüz alınamadı.',
                              ),
                            ),
                          );
                          if (ok) Navigator.pop(context);
                        },
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Kaydet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}