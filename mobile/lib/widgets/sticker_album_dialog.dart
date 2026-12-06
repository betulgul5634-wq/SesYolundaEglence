import 'package:flutter/material.dart';
import '../data/sound_groups_data.dart';
import '../models/reward_state.dart';
import '../services/audio_speech_service.dart';
import '../services/sound_effects_service.dart';

class _CartoonStickerSpec {
  final String title;
  final String emoji;
  final Color bgTop;
  final Color bgBottom;

  const _CartoonStickerSpec({
    required this.title,
    required this.emoji,
    required this.bgTop,
    required this.bgBottom,
  });
}

class _AlbumSticker {
  final String title;
  final String emoji;
  final String phonemeLabel;
  final String soundLetter;
  final Color bgTop;
  final Color bgBottom;
  final bool isUnlocked;

  const _AlbumSticker({
    required this.title,
    required this.emoji,
    required this.phonemeLabel,
    required this.soundLetter,
    required this.bgTop,
    required this.bgBottom,
    required this.isUnlocked,
  });
}

/// 🖼️ ÇOCUK DOSTU ETKİLEŞİMLİ ÇİZGi FİLM ÇIKARTMA ALBÜMÜ DEFTERİ
class StickerAlbumDialog extends StatelessWidget {
  const StickerAlbumDialog({super.key});

  static const Map<String, _CartoonStickerSpec> _cartoonBySound = {
    'P': _CartoonStickerSpec(title: 'Süper Pelerin', emoji: '🦸', bgTop: Color(0xFFFFEBEE), bgBottom: Color(0xFFFFCDD2)),
    'B': _CartoonStickerSpec(title: 'Büyücü Baykuş', emoji: '🦉', bgTop: Color(0xFFF3E5F5), bgBottom: Color(0xFFE1BEE7)),
    'T': _CartoonStickerSpec(title: 'Ninja Kaplumbağa', emoji: '🐢', bgTop: Color(0xFFE8F5E9), bgBottom: Color(0xFFC8E6C9)),
    'D': _CartoonStickerSpec(title: 'Mini Dinozor', emoji: '🦕', bgTop: Color(0xFFE0F7FA), bgBottom: Color(0xFFB2EBF2)),
    'K': _CartoonStickerSpec(title: 'Kral Aslan', emoji: '🦁', bgTop: Color(0xFFFFF8E1), bgBottom: Color(0xFFFFECB3)),
    'G': _CartoonStickerSpec(title: 'Gökkuşağı Tekboynuz', emoji: '🦄', bgTop: Color(0xFFFCE4EC), bgBottom: Color(0xFFF8BBD0)),
    'F': _CartoonStickerSpec(title: 'Kurnaz Tilki', emoji: '🦊', bgTop: Color(0xFFFFF3E0), bgBottom: Color(0xFFFFE0B2)),
    'V': _CartoonStickerSpec(title: 'Peri Prenses', emoji: '🧚‍♀️', bgTop: Color(0xFFEDE7F6), bgBottom: Color(0xFFD1C4E9)),
    'S': _CartoonStickerSpec(title: 'Uzay Robotu', emoji: '🤖', bgTop: Color(0xFFE3F2FD), bgBottom: Color(0xFFBBDEFB)),
    'Z': _CartoonStickerSpec(title: 'Zıplayan Zebra', emoji: '🦓', bgTop: Color(0xFFF5F5F5), bgBottom: Color(0xFFE0E0E0)),
    'Ş': _CartoonStickerSpec(title: 'Kung Fu Panda', emoji: '🐼', bgTop: Color(0xFFE8EAF6), bgBottom: Color(0xFFC5CAE9)),
    'J': _CartoonStickerSpec(title: 'Kristal Ejderha', emoji: '🐉', bgTop: Color(0xFFE0F2F1), bgBottom: Color(0xFFB2DFDB)),
    'H': _CartoonStickerSpec(title: 'Astronot Kedi', emoji: '🐱', bgTop: Color(0xFFFFFDE7), bgBottom: Color(0xFFFFF9C4)),
    'Ç': _CartoonStickerSpec(title: 'Cesur Şövalye', emoji: '🛡️', bgTop: Color(0xFFEFEBE9), bgBottom: Color(0xFFD7CCC8)),
    'C': _CartoonStickerSpec(title: 'Zıplayan Kurbağa', emoji: '🐸', bgTop: Color(0xFFF1F8E9), bgBottom: Color(0xFFDCEDC8)),
    'M': _CartoonStickerSpec(title: 'Sevgi Ayıcığı', emoji: '🧸', bgTop: Color(0xFFFFF3E0), bgBottom: Color(0xFFFFCCBC)),
    'N': _CartoonStickerSpec(title: 'Neşeli Yunus', emoji: '🐬', bgTop: Color(0xFFE1F5FE), bgBottom: Color(0xFFB3E5FC)),
    'L': _CartoonStickerSpec(title: 'Renkli Kelebek', emoji: '🦋', bgTop: Color(0xFFF3E5F5), bgBottom: Color(0xFFE1BEE7)),
    'R': _CartoonStickerSpec(title: 'Korsan Papağan', emoji: '🦜', bgTop: Color(0xFFE8F5E9), bgBottom: Color(0xFFA5D6A7)),
    'Y': _CartoonStickerSpec(title: 'Yıldız Savaşçısı', emoji: '🌟', bgTop: Color(0xFFFFF8E1), bgBottom: Color(0xFFFFE082)),
  };

  static const List<_CartoonStickerSpec> _bonusCartoonStickers = [
    _CartoonStickerSpec(title: 'Uzay Roketi', emoji: '🚀', bgTop: Color(0xFFE3F2FD), bgBottom: Color(0xFF90CAF9)),
    _CartoonStickerSpec(title: 'Süper Sincap', emoji: '🐿️', bgTop: Color(0xFFFFF3E0), bgBottom: Color(0xFFFFCC80)),
    _CartoonStickerSpec(title: 'Deniz Kızı', emoji: '🧜‍♀️', bgTop: Color(0xFFE0F7FA), bgBottom: Color(0xFF80DEEA)),
    _CartoonStickerSpec(title: 'Dans Eden Penguen', emoji: '🐧', bgTop: Color(0xFFECEFF1), bgBottom: Color(0xFFB0BEC5)),
    _CartoonStickerSpec(title: 'Neşeli Kardan Adam', emoji: '⛄', bgTop: Color(0xFFE1F5FE), bgBottom: Color(0xFFB3E5FC)),
    _CartoonStickerSpec(title: 'Şirin Koala', emoji: '🐨', bgTop: Color(0xFFF3E5F5), bgBottom: Color(0xFFCE93D8)),
    _CartoonStickerSpec(title: 'Müzik Notası', emoji: '🎵', bgTop: Color(0xFFFCE4EC), bgBottom: Color(0xFFF48FB1)),
    _CartoonStickerSpec(title: 'Sihirli Değnek', emoji: '🪄', bgTop: Color(0xFFEDE7F6), bgBottom: Color(0xFFB39DDB)),
    _CartoonStickerSpec(title: 'Hızlı Çita', emoji: '🐆', bgTop: Color(0xFFFFFDE7), bgBottom: Color(0xFFFFF59D)),
    _CartoonStickerSpec(title: 'Bal Arısı', emoji: '🐝', bgTop: Color(0xFFFFF8E1), bgBottom: Color(0xFFFFE082)),
    _CartoonStickerSpec(title: 'Altın Kupa', emoji: '🏆', bgTop: Color(0xFFFFF3E0), bgBottom: Color(0xFFFFB74D)),
    _CartoonStickerSpec(title: 'Gökkuşağı Bulutu', emoji: '🌈', bgTop: Color(0xFFE8F5E9), bgBottom: Color(0xFFA5D6A7)),
    _CartoonStickerSpec(title: 'Kral Tavşan', emoji: '🐇', bgTop: Color(0xFFFCE4EC), bgBottom: Color(0xFFF8BBD0)),
    _CartoonStickerSpec(title: 'Şef Ahtapot', emoji: '🐙', bgTop: Color(0xFFFFEBEE), bgBottom: Color(0xFFEF9A9A)),
    _CartoonStickerSpec(title: 'Tembel Dost', emoji: '🦥', bgTop: Color(0xFFEFEBE9), bgBottom: Color(0xFFBCAAA4)),
    _CartoonStickerSpec(title: 'Mutlu Fil', emoji: '🐘', bgTop: Color(0xFFE8EAF6), bgBottom: Color(0xFF9FA8DA)),
  ];

  @override
  Widget build(BuildContext context) {
    final rewardState = RewardState();
    final audio = AudioSpeechService();
    final sfx = SoundEffectsService();

    return ListenableBuilder(
      listenable: rewardState,
      builder: (context, _) {
        final List<_AlbumSticker> allStickers = [];

        for (final stage in kBookStages) {
          final letter = stage.soundLetter.trim().toUpperCase();
          final spec = _cartoonBySound[letter];
          final title = spec?.title ?? stage.soundLetter;
          final emoji = spec?.emoji ?? stage.emoji;
          final unlocked = rewardState.getStageStars(stage.id) > 0 ||
              rewardState.isStickerUnlocked(title);
          allStickers.add(
            _AlbumSticker(
              title: title,
              emoji: emoji,
              phonemeLabel: stage.phoneme,
              soundLetter: stage.soundLetter,
              bgTop: spec?.bgTop ?? const Color(0xFFFFFDE7),
              bgBottom: spec?.bgBottom ?? const Color(0xFFFFF59D),
              isUnlocked: unlocked,
            ),
          );
        }

        for (final bonus in _bonusCartoonStickers) {
          allStickers.add(
            _AlbumSticker(
              title: bonus.title,
              emoji: bonus.emoji,
              phonemeLabel: 'Özel Ödül',
              soundLetter: 'Bonus',
              bgTop: bonus.bgTop,
              bgBottom: bonus.bgBottom,
              isUnlocked: rewardState.isStickerUnlocked(bonus.title),
            ),
          );
        }

        final unlockedCount = allStickers.where((s) => s.isUnlocked).length;

        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 540, maxHeight: 640),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFFDE7), Color(0xFFFFFFFF)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text('🖼️', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Çizgi Kahraman Çıkartmalarım',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF5D4037)),
                            ),
                            Text(
                              '$unlockedCount / ${allStickers.length} kahraman açık • ⭐ ${rewardState.totalStars} • 💎 ${rewardState.gems}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF8D6E63)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                  ],
                ),
                const Divider(height: 18),
                Expanded(
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final cols = constraints.maxWidth < 380 ? 2 : 3;
                      return GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: cols == 2 ? 1.0 : 0.84,
                        ),
                        itemCount: allStickers.length,
                        itemBuilder: (ctx, i) {
                      final st = allStickers[i];
                      return InkWell(
                        onTap: () {
                          sfx.playPopSound();
                          if (st.isUnlocked) {
                            audio.speakTurkish(st.title, phoneme: st.soundLetter);
                          } else if (rewardState.buyHeroSticker(st.title, gemCost: 120)) {
                            sfx.playVictoryFanfare();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('💎 "${st.title}" çıkartması 120 Elmasla açıldı!'),
                                duration: const Duration(seconds: 2),
                                backgroundColor: const Color(0xFF0284C7),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('🎯 "${st.title}" için ${st.phonemeLabel} sesinden ⭐ kazan veya 120 💎 biriktir!'),
                                duration: const Duration(seconds: 2),
                                backgroundColor: const Color(0xFF7B1FA2),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: st.isUnlocked
                                ? LinearGradient(
                                    colors: [st.bgTop, st.bgBottom],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            color: st.isUnlocked ? null : const Color(0xFFF5F5F4),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: st.isUnlocked ? const Color(0xFFFFB300) : const Color(0xFFD6D3D1),
                              width: st.isUnlocked ? 2.2 : 1.2,
                            ),
                            boxShadow: st.isUnlocked
                                ? const [BoxShadow(color: Color(0x22FFB300), blurRadius: 8, offset: Offset(0, 3))]
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Opacity(
                                opacity: st.isUnlocked ? 1.0 : 0.45,
                                child: Text(st.emoji, style: const TextStyle(fontSize: 36)),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                st.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11,
                                  color: st.isUnlocked ? const Color(0xFF3E2723) : const Color(0xFF78716C),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: st.isUnlocked ? const Color(0xFFDCFCE7) : const Color(0xFFE7E5E4),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  st.isUnlocked ? '✅ ${st.phonemeLabel}' : '🔒 ${st.phonemeLabel} • 120 💎',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: st.isUnlocked ? const Color(0xFF15803D) : const Color(0xFF57534E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
