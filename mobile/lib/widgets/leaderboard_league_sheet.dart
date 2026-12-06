import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/reward_state.dart';
import '../services/sound_effects_service.dart';
import '../services/therapist_state_service.dart';

class _LeagueUser {
  final String name;
  final String avatar;
  final int xp;
  final bool isCurrentUser;
  final bool isMyClient;
  final String badge;

  _LeagueUser({
    required this.name,
    required this.avatar,
    required this.xp,
    this.isCurrentUser = false,
    this.isMyClient = false,
    this.badge = '',
  });
}

/// 🏅 LİG KADEMELERİ VERİ MODELİ
class LeagueTier {
  final int level;
  final String name;
  final String emoji;
  final Color color;
  final Color lightBg;
  final int minXp;
  final int maxXp;
  final int rewardGems;
  final String nextLeagueName;
  final String nextLeagueEmoji;

  const LeagueTier({
    required this.level,
    required this.name,
    required this.emoji,
    required this.color,
    required this.lightBg,
    required this.minXp,
    required this.maxXp,
    required this.rewardGems,
    required this.nextLeagueName,
    required this.nextLeagueEmoji,
  });
}

const List<LeagueTier> kLeagueTiers = [
  LeagueTier(
    level: 1,
    name: 'Bronz Ligi',
    emoji: '🥉',
    color: Color(0xFFCD7F32),
    lightBg: Color(0xFFFFF3E0),
    minXp: 0,
    maxXp: 299,
    rewardGems: 80,
    nextLeagueName: 'Gümüş Ligi',
    nextLeagueEmoji: '🥈',
  ),
  LeagueTier(
    level: 2,
    name: 'Gümüş Ligi',
    emoji: '🥈',
    color: Color(0xFF78909C),
    lightBg: Color(0xFFECEFF1),
    minXp: 300,
    maxXp: 699,
    rewardGems: 150,
    nextLeagueName: 'Altın Ligi',
    nextLeagueEmoji: '🥇',
  ),
  LeagueTier(
    level: 3,
    name: 'Altın Ligi',
    emoji: '🥇',
    color: Color(0xFFFFA000),
    lightBg: Color(0xFFFFF8E1),
    minXp: 700,
    maxXp: 1199,
    rewardGems: 250,
    nextLeagueName: 'Safir Ligi',
    nextLeagueEmoji: '💎',
  ),
  LeagueTier(
    level: 4,
    name: 'Safir Ligi',
    emoji: '💎',
    color: Color(0xFF1E88E5),
    lightBg: Color(0xFFE3F2FD),
    minXp: 1200,
    maxXp: 1999,
    rewardGems: 400,
    nextLeagueName: 'Elmas Ligi',
    nextLeagueEmoji: '👑',
  ),
  LeagueTier(
    level: 5,
    name: 'Elmas Ligi',
    emoji: '👑',
    color: Color(0xFF8E24AA),
    lightBg: Color(0xFFF3E5F5),
    minXp: 2000,
    maxXp: 999999,
    rewardGems: 600,
    nextLeagueName: 'Şampiyonlar Zirvesi',
    nextLeagueEmoji: '🏆',
  ),
];

LeagueTier getLeagueForXp(int xp) {
  for (int i = kLeagueTiers.length - 1; i >= 0; i--) {
    if (xp >= kLeagueTiers[i].minXp) {
      return kLeagueTiers[i];
    }
  }
  return kLeagueTiers[0];
}

/// 🏆 SÜPER ARTİKÜLASYON LİGİ (DUOLINGO TARZI HAFTALIK SIRALAMA)
class LeaderboardLeagueSheet extends StatefulWidget {
  const LeaderboardLeagueSheet({super.key});

  @override
  State<LeaderboardLeagueSheet> createState() => _LeaderboardLeagueSheetState();
}

class _LeaderboardLeagueSheetState extends State<LeaderboardLeagueSheet> {
  List<Map<String, dynamic>> _backendLeaderboard = [];
  bool _onlyMyClients = false;

  @override
  void initState() {
    super.initState();
    _fetchLeaderboard();
  }

  Future<void> _fetchLeaderboard() async {
    if (!kIsWeb) return;
    try {
      final respText = await html.HttpRequest.getString('/api/leaderboard');
      final decoded = jsonDecode(respText) as Map<String, dynamic>;
      final list = decoded['leaderboard'] as List<dynamic>? ?? [];
      if (mounted) {
        setState(() {
          _backendLeaderboard = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        });
      }
    } catch (_) {}
  }

  String _getWeeklyCountdown() {
    final now = DateTime.now();
    // Duolingo ve ligler her Pazar gecesi 23:59:59'da sıfırlanır
    int daysUntilSunday = DateTime.sunday - now.weekday;
    if (daysUntilSunday < 0) daysUntilSunday += 7;
    final sundayMidnight = DateTime(now.year, now.month, now.day + daysUntilSunday, 23, 59, 59);
    final diff = sundayMidnight.difference(now);

    if (diff.isNegative) {
      return 'Yeni hafta başlıyor... ⏳';
    }
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    if (days > 0) {
      return 'Haftalık Sıralama • Bitişe: $days Gün $hours Saat ⏳';
    } else if (hours > 0) {
      return 'Haftalık Sıralama • Bitişe: $hours Saat $minutes Dakika ⏳';
    } else {
      return 'Haftalık Sıralama • Bitişe: $minutes Dakika ⏳';
    }
  }

  void _showResetLeagueDialog(BuildContext context, RewardState rewardState) {
    final sfx = SoundEffectsService();
    sfx.playPopSound();
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.restart_alt_rounded, color: Colors.deepOrange, size: 28),
            SizedBox(width: 8),
            Text('Lig Puanlarını Sıfırla', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          ],
        ),
        content: const Text(
          'Haftalık lig puanlarını ve sıralamayı sıfırlamak istiyor musunuz?\n\n'
          'Puanınız 0 ⭐ olacak ve Bronz Ligi\'ne (Seviye 1) dönerek tertemiz bir başlangıç yapacaksınız.',
          style: TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('İptal', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              rewardState.resetLeagueAndXp();
              sfx.playSuccessSound();
              Navigator.pop(dCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('🔄 Lig puanları ve sıralaması sıfırlandı! Bronz Ligi 0 ⭐ ile temiz başlangıç yapıldı.'),
                  backgroundColor: Color(0xFFE65100),
                  duration: Duration(seconds: 3),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE65100),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text('Evet, Ligi Sıfırla', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAllLeaguesDialog(BuildContext context, RewardState rewardState, LeagueTier currentTier) {
    final sfx = SoundEffectsService();
    sfx.playPopSound();

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Container(
          width: 440,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: Colors.white,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🏆', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Konuşma Ligleri Kademesi',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF263238)),
                          ),
                          Text(
                            'Duolingo Tarzı Haftalık Terfi Sistemi',
                            style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.grey),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...kLeagueTiers.map((tier) {
                  final isCurrent = tier.level == currentTier.level;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isCurrent ? tier.lightBg : const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isCurrent ? tier.color : Colors.grey[300]!,
                        width: isCurrent ? 2.5 : 1,
                      ),
                      boxShadow: isCurrent
                          ? [
                              BoxShadow(
                                color: tier.color.withValues(alpha: 0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : [],
                    ),
                    child: Row(
                      children: [
                        Text(tier.emoji, style: const TextStyle(fontSize: 32)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    tier.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: tier.color,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '(Seviye ${tier.level})',
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.bold),
                                  ),
                                  if (isCurrent) ...[
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: tier.color,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'ŞU ANKİ LİGİN 🎯',
                                        style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                tier.maxXp > 90000 ? '200+ ⭐' : '${tier.minXp ~/ 10} - ${tier.maxXp ~/ 10} ⭐',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF455A64)),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '🎁 Terfi Ödülü: ${tier.rewardGems} Elmas 💎',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF2E7D32)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCompetitorDialog(BuildContext context, _LeagueUser user, LeagueTier tier) {
    final sfx = SoundEffectsService();
    sfx.playPopSound();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: tier.lightBg,
              child: Text(user.avatar, style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  Text(
                    user.badge,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F8E9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFAED581)),
              ),
              child: Row(
                children: [
                  const Text('⭐', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Text(
                    'Toplam Yıldız: ${user.xp ~/ 10} ⭐',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF2E7D32)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user.isCurrentUser
                ? 'Harika gidiyorsun! Pratik yaptıkça ⭐ Yıldız kazanacak ve sıralamada yükseleceksin ⭐'
                : '${user.name} ile tatlı bir rekabet içindesin! Şimdi pratik yaparak onu geçebilirsin 💪',
              style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF37474F)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rewardState = RewardState();
    final sfx = SoundEffectsService();

    return ListenableBuilder(
      listenable: rewardState,
      builder: (context, _) {
        final userXp = rewardState.xp;
        final currentTier = getLeagueForXp(userXp);

        // 🏆 GERÇEK KLİNİK VE ÖĞRENCİ VERİLERİ (SAHTE/BOT VERİ İÇERMEZ)
        final dktService = TherapistStateService();
        final List<_LeagueUser> competitors = [];
        final Set<String> registeredNames = {};

        // 1. Aktif Öğrenci (Kendisi) - Terapist hesabıyla giriş yapıldıysa lige ekleme
        if (!dktService.isLoggedIn) {
          final rawName = rewardState.studentName.trim();
          final activeName = (rawName.isEmpty || rawName.toLowerCase() == 'd' || rawName == 'Yeni Kahraman')
              ? (rewardState.parentEmail.isNotEmpty ? rewardState.parentEmail.split('@').first : 'Danışan')
              : rawName;
          competitors.add(
            _LeagueUser(
              name: '$activeName (Sen)',
              avatar: rewardState.activeAvatar,
              xp: userXp,
              isCurrentUser: true,
              badge: rewardState.streakDays >= 3
                  ? '🔥 ${rewardState.streakDays} Gün Serisi'
                  : (userXp > 0 ? 'Yükselen Yıldız ⭐' : 'Yeni Başlayan 🌱'),
            ),
          );
          registeredNames.add(activeName.toLowerCase());
        }
        registeredNames.add('d');
        registeredNames.add('yeni kahraman');
        registeredNames.add('can');

        // 2. Veritabanındaki canlı kayıtlı danışanlar (/api/leaderboard)
        final myDktCode = dktService.therapistCode.trim().toUpperCase();
        if (_backendLeaderboard.isNotEmpty) {
          for (final row in _backendLeaderboard) {
            final sName = (row['name'] as String? ?? '').trim();
            final clean = sName.toLowerCase();
            final activeLower = rewardState.studentName.trim().toLowerCase();
            final rowCode = (row['therapist_code'] as String? ?? '').trim().toUpperCase();
            final isMine = dktService.isLoggedIn && myDktCode.isNotEmpty && rowCode == myDktCode;
            if (clean.isNotEmpty &&
                !registeredNames.contains(clean) &&
                !clean.contains(activeLower) &&
                !activeLower.contains(clean)) {
              registeredNames.add(clean);
              competitors.add(
                _LeagueUser(
                  name: sName,
                  avatar: row['avatar'] as String? ?? '🧒',
                  xp: (row['xp'] as num?)?.toInt() ?? 0,
                  isMyClient: isMine,
                  badge: row['badge'] as String? ?? 'Kayıtlı Danışan 🌱',
                ),
              );
            }
          }
        } else {
          // Çevrimdışı yedek: sadece yerel senkronize gerçek XP değerleri
          for (final st in dktService.students) {
            final sName = (st['name'] as String? ?? '').trim();
            final clean = sName.toLowerCase();
            final activeLower = rewardState.studentName.trim().toLowerCase();
            if (clean.isNotEmpty &&
                !registeredNames.contains(clean) &&
                !clean.contains(activeLower) &&
                !activeLower.contains(clean)) {
              registeredNames.add(clean);
              final realXp = (st['xp'] as num?)?.toInt() ?? 0;
              final sessionsCount = (st['sessions_count'] as int?) ?? 0;
              competitors.add(
                _LeagueUser(
                  name: sName,
                  avatar: st['avatar'] as String? ?? '🧒',
                  xp: realXp,
                  isMyClient: dktService.isLoggedIn,
                  badge: sessionsCount > 0 ? '$sessionsCount Seans Tamamlandı' : 'Kayıtlı Danışan 🌱',
                ),
              );
            }
          }
        }

        // XP'ye göre büyükten küçüğe sırala (eşitlikte aktif kullanıcı öncelikli)
        competitors.sort((a, b) {
          final comp = b.xp.compareTo(a.xp);
          if (comp != 0) return comp;
          if (a.isCurrentUser) return -1;
          if (b.isCurrentUser) return 1;
          return 0;
        });

        final userRank = competitors.indexWhere((u) => u.isCurrentUser) + 1;
        final isUserInTop3 = userRank <= 3;
        final isUserInDanger = userRank >= 9;

        final thirdPlaceXp = competitors.length >= 3 ? competitors[2].xp : 0;
        final xpNeededForTop3 = (thirdPlaceXp - userXp + 15).clamp(10, 800);

        return Container(
          height: MediaQuery.of(context).size.height * 0.90,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              // Çekme Barı
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),

              // ÜST BAŞLIK & DİNAMİK LİG ROZETİ
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: currentTier.lightBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: currentTier.color, width: 2),
                      ),
                      child: Text(currentTier.emoji, style: const TextStyle(fontSize: 26)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                currentTier.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF455A64),
                                ),
                              ),
                              const SizedBox(width: 6),
                              InkWell(
                                onTap: () => _showAllLeaguesDialog(context, rewardState, currentTier),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDE7F6),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('🏅 Kademeler', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF673AB7))),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _getWeeklyCountdown(),
                            style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: 'Lig Puanlarını ve Sıralamayı Sıfırla',
                      child: IconButton(
                        icon: const Icon(Icons.restart_alt_rounded, color: Colors.deepOrange),
                        onPressed: () => _showResetLeagueDialog(context, rewardState),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.grey),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // DİNAMİK TERFİ & DURUM BİLGİ KARTI
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isUserInTop3
                      ? const Color(0xFFE8F5E9)
                      : (isUserInDanger ? const Color(0xFFFFEBEE) : const Color(0xFFFFF8E1)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isUserInTop3
                        ? const Color(0xFF81C784)
                        : (isUserInDanger ? const Color(0xFFEF9A9A) : const Color(0xFFFFD54F)),
                  ),
                ),
                child: Row(
                  children: [
                    Text(isUserInTop3 ? '🚀' : (isUserInDanger ? '⚠️' : '⚡'), style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        dktService.isLoggedIn
                            ? '🗣️ Terapist Görünümü: Genel lig sıralamasını ve kendi danışanlarının yerini canlı olarak takip ediyorsun.'
                            : (userXp == 0
                                ? '🌱 Lig haftası sıfırlandı ve yeni başladı! Henüz yıldız kazanılmadı. Hemen bir konuşma pratiği yap, ilk ⭐ Yıldızını kazan ve #1. sıraya yerleş! 🚀'
                                : (isUserInTop3
                                    ? '🎉 Harika! Şu an #$userRank. sıradasın ve ${currentTier.nextLeagueName}\'ne (${currentTier.nextLeagueEmoji}) terfi bölgesindesin! Ödül: ${currentTier.rewardGems} Elmas 💎'
                                    : (isUserInDanger
                                        ? 'Düşme hattındasın! Alt lige düşmemek için kelime pratikleri yaparak ⭐ Yıldız topla.'
                                        : 'İlk 3 sıradaki konuşma ustaları ${currentTier.nextLeagueName}\'ne (${currentTier.nextLeagueEmoji}) yükselir ve ${currentTier.rewardGems} Elmas kazanır! (İlk 3 için: ${(xpNeededForTop3 / 10).ceil()} ⭐)'))),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isUserInTop3
                              ? const Color(0xFF2E7D32)
                              : (isUserInDanger ? const Color(0xFFC62828) : const Color(0xFFE65100)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (dktService.isLoggedIn) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text('🌐 Tüm Lig (${competitors.length})'),
                        selected: !_onlyMyClients,
                        onSelected: (_) => setState(() => _onlyMyClients = false),
                        selectedColor: const Color(0xFFE0F2FE),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: !_onlyMyClients ? const Color(0xFF0369A1) : const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('🗣️ Danışanlarım (${competitors.where((u) => u.isMyClient).length})'),
                        selected: _onlyMyClients,
                        onSelected: (_) => setState(() => _onlyMyClients = true),
                        selectedColor: const Color(0xFFDCFCE7),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: _onlyMyClients ? const Color(0xFF15803D) : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // CANLI SIRALAMA LİSTESİ
              Expanded(
                child: Builder(
                  builder: (ctx) {
                    final rankedList = <({int rank, _LeagueUser user})>[];
                    for (int idx = 0; idx < competitors.length; idx++) {
                      final u = competitors[idx];
                      if (!_onlyMyClients || u.isMyClient) {
                        rankedList.add((rank: idx + 1, user: u));
                      }
                    }
                    final showEmptyBanner = !_onlyMyClients && competitors.length <= 2;
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: rankedList.length + (showEmptyBanner ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) {
                        if (i == rankedList.length) {
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F8E9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFAED581)),
                        ),
                        child: const Row(
                          children: [
                            Text('🌟', style: TextStyle(fontSize: 22)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Tebrikler! Liginde gerçek verilerle 1. sıradasın. Kliniğe ve platforma yeni danışanlar katıldıkça burada gerçek zamanlı yarışacaksınız.',
                                style: TextStyle(
                                  color: Color(0xFF33691E),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    final user = rankedList[i].user;
                    final rank = rankedList[i].rank;
                    final isTop3 = rank <= 3;
                    final isDanger = rank >= 9;

                    return InkWell(
                      onTap: () => _showCompetitorDialog(context, user, currentTier),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: user.isCurrentUser
                              ? const Color(0xFFFFF9C4)
                              : (user.isMyClient
                                  ? const Color(0xFFF0FDF4)
                                  : (isTop3 ? Colors.white : (isDanger ? const Color(0xFFFFFDE7) : const Color(0xFFFAFAFA)))),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: user.isCurrentUser
                                ? const Color(0xFFFBC02D)
                                : (user.isMyClient
                                    ? const Color(0xFF4ADE80)
                                    : (isTop3 ? const Color(0xFFFFD54F) : (isDanger ? const Color(0xFFFFCCBC) : Colors.grey[200]!))),
                            width: user.isCurrentUser ? 2.5 : (user.isMyClient || isTop3 ? 1.5 : 1.0),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: user.isCurrentUser
                                  ? const Color(0x33FBC02D)
                                  : Colors.black.withValues(alpha: 0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // Sıralama Numarası veya Madalya
                            SizedBox(
                              width: 34,
                              child: Text(
                                rank == 1 ? '🥇' : (rank == 2 ? '🥈' : (rank == 3 ? '🥉' : '#$rank')),
                                style: TextStyle(
                                  fontSize: isTop3 ? 20 : 14,
                                  fontWeight: FontWeight.w900,
                                  color: isTop3 ? Colors.amber[800] : Colors.grey[600],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Avatar
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: user.isCurrentUser
                                  ? const Color(0xFFFFE082)
                                  : (isTop3 ? const Color(0xFFFFF3E0) : const Color(0xFFEDE7F6)),
                              child: Text(user.avatar, style: const TextStyle(fontSize: 22)),
                            ),
                            const SizedBox(width: 12),

                            // İsim ve Unvan
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          user.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13.5,
                                            color: user.isCurrentUser
                                                ? const Color(0xFFF57F17)
                                                : const Color(0xFF263238),
                                          ),
                                        ),
                                      ),
                                      if (user.isMyClient) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF16A34A),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            '🗣️ Danışanın',
                                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Colors.white),
                                          ),
                                        ),
                                      ],
                                      if (user.isCurrentUser) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF57F17),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'SEN',
                                            style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user.badge,
                                    style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),

                            // XP Skoru
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF58CC02).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Text('⭐', style: TextStyle(fontSize: 13)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${user.xp ~/ 10} ⭐',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }),
            ),

              // ALT AKSİYON BAR
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                        onPressed: () {
                          sfx.playSuccessDing();
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('🎯 Haritadan bir ses seçip pratik yaparak ⭐ Yıldız kazan ve #$userRank. sıradan yüksel!'),
                              backgroundColor: const Color(0xFF1E88E5),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF58CC02),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          elevation: 3,
                        ),
                        icon: const Text('⚡', style: TextStyle(fontSize: 18)),
                        label: const Text(
                          'Hemen Pratik Yap & Sıralamada Yüksel',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }
    }
