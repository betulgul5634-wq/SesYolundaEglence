import 'dart:async';
import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'package:flutter/foundation.dart';
import 'student_profile.dart';
import '../services/therapist_state_service.dart';

class PhonemeStat {
  final String phoneme;
  int totalAttempts;
  int correctAttempts;
  int initialAttempts;
  int initialCorrect;
  int medialAttempts;
  int medialCorrect;
  int finalAttempts;
  int finalCorrect;

  PhonemeStat({
    required this.phoneme,
    this.totalAttempts = 0,
    this.correctAttempts = 0,
    this.initialAttempts = 0,
    this.initialCorrect = 0,
    this.medialAttempts = 0,
    this.medialCorrect = 0,
    this.finalAttempts = 0,
    this.finalCorrect = 0,
  });

  int get accuracyPercentage =>
      totalAttempts == 0 ? 0 : ((correctAttempts / totalAttempts) * 100).round();

  int get initialAccuracy =>
      initialAttempts == 0 ? 0 : ((initialCorrect / initialAttempts) * 100).round();

  int get medialAccuracy =>
      medialAttempts == 0 ? 0 : ((medialCorrect / medialAttempts) * 100).round();

  int get finalAccuracy =>
      finalAttempts == 0 ? 0 : ((finalCorrect / finalAttempts) * 100).round();

  Map<String, dynamic> toJson() => {
    'phoneme': phoneme,
    'totalAttempts': totalAttempts,
    'correctAttempts': correctAttempts,
    'initialAttempts': initialAttempts,
    'initialCorrect': initialCorrect,
    'medialAttempts': medialAttempts,
    'medialCorrect': medialCorrect,
    'finalAttempts': finalAttempts,
    'finalCorrect': finalCorrect,
  };

  factory PhonemeStat.fromJson(Map<String, dynamic> json) => PhonemeStat(
    phoneme: json['phoneme']?.toString() ?? '',
    totalAttempts: int.tryParse(json['totalAttempts']?.toString() ?? '') ?? 0,
    correctAttempts: int.tryParse(json['correctAttempts']?.toString() ?? '') ?? 0,
    initialAttempts: int.tryParse(json['initialAttempts']?.toString() ?? '') ?? 0,
    initialCorrect: int.tryParse(json['initialCorrect']?.toString() ?? '') ?? 0,
    medialAttempts: int.tryParse(json['medialAttempts']?.toString() ?? '') ?? 0,
    medialCorrect: int.tryParse(json['medialCorrect']?.toString() ?? '') ?? 0,
    finalAttempts: int.tryParse(json['finalAttempts']?.toString() ?? '') ?? 0,
    finalCorrect: int.tryParse(json['finalCorrect']?.toString() ?? '') ?? 0,
  );
}

class RewardState extends ChangeNotifier {
  static final RewardState _instance = RewardState._internal();
  factory RewardState() => _instance;

  RewardState._internal() {
    _loadFromLocalStorage();
  }

  String _studentName = '';
  String _parentEmail = '';
  String _therapistEmail = '';
  String _therapistCode = '';
  bool _isGuest = false;
  String _activeProfileId = 'profile_1';
  final List<StudentProfile> _profiles = [];
  List<String> _assignedTargetPhonemes = [];

  String get studentName => _studentName;
  String get parentEmail => _parentEmail;
  String get therapistEmail => _therapistEmail;
  String get therapistCode => _therapistCode;
  bool get isGuest => _isGuest;
  String get activeProfileId => _activeProfileId;
  List<StudentProfile> get profiles => List.unmodifiable(_profiles);
  List<String> get assignedTargetPhonemes => List.unmodifiable(_assignedTargetPhonemes);

  void setAssignedTargetPhonemes(String csv) {
    _assignedTargetPhonemes = csv
        .split(',')
        .map((e) => e.replaceAll('/', '').trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();
    notifyListeners();
  }

  void setParentEmail(String email) {
    _parentEmail = email.trim();
    notifyListeners();
  }

  void setTherapistEmail(String email) {
    _therapistEmail = email.trim();
    notifyListeners();
  }

  void setTherapistCode(String code) {
    _therapistCode = code.trim().toUpperCase();
    _saveToLocalStorage();
    notifyListeners();
  }

  void setGuestMode(bool value) {
    _isGuest = value;
    _saveToLocalStorage();
    notifyListeners();
  }

  /// Veritabanından gelen öğrenci istatistiklerini yerel duruma aktarır
  void syncStatsFromBackend({
    int? totalStars,
    int? xp,
    int? gems,
    int? hearts,
    int? streakDays,
    String? lastActiveDate,
    List<String>? practicedDates,
    Map<String, int>? stageStars,
    List<String>? unlockedCharacters,
    List<String>? unlockedStickers,
    List<String>? unlockedBadges,
    Map<String, dynamic>? phonemeStats,
  }) {
    if (totalStars != null) _totalStars = totalStars;
    if (xp != null) _xp = xp;
    if (gems != null) _gems = gems;
    if (hearts != null) _hearts = hearts;
    if (practicedDates != null) {
      _practicedDates
        ..clear()
        ..addAll(practicedDates);
    }
    if (lastActiveDate != null && lastActiveDate.isNotEmpty) {
      _lastPracticeDate = lastActiveDate;
      _practicedDates.add(lastActiveDate);
    }
    if (streakDays != null) {
      _streakDays = _practicedDates.isNotEmpty ? _calculateStreakFromDates() : streakDays;
    }
    if (stageStars != null) {
      _stageStars
        ..clear()
        ..addAll(stageStars);
    }
    if (unlockedCharacters != null) {
      _unlockedCharacters
        ..clear()
        ..addAll(unlockedCharacters)
        ..add('char_skater_can');
    }
    if (unlockedStickers != null) {
      _unlockedStickers
        ..clear()
        ..addAll(unlockedStickers);
    }
    if (unlockedBadges != null) {
      _unlockedBadges
        ..clear()
        ..addAll(unlockedBadges);
    }
    if (phonemeStats != null) {
      _phonemeStats.clear();
      phonemeStats.forEach((k, v) {
        if (v is Map) {
          _phonemeStats[k] = PhonemeStat.fromJson(Map<String, dynamic>.from(v));
        }
      });
    }
    final currentIdx = _profiles.indexWhere((p) => p.id == _activeProfileId);
    if (currentIdx != -1) {
      _profiles[currentIdx]
        ..totalStars = _totalStars
        ..xp = _xp
        ..gems = _gems
        ..hearts = _hearts
        ..stageStars = Map.from(_stageStars);
    }
    _saveToLocalStorage();
    notifyListeners();
  }

  void switchStudent(String profileId) {
    if (_profiles.isEmpty) return;
    // 1. Mevcut aktif profilin verilerini güncelle
    final currentIdx = _profiles.indexWhere((p) => p.id == _activeProfileId);
    if (currentIdx != -1) {
      _profiles[currentIdx]
        ..gems = _gems
        ..hearts = _hearts
        ..totalStars = _totalStars
        ..xp = _xp
        ..avatar = _activeAvatar
        ..name = _studentName
        ..activeCharacterId = _activeCharacterId
        ..equippedHat = _equippedHat
        ..equippedProp = _equippedProp
        ..stageStars = Map.from(_stageStars);
    }

    // 2. Yeni profile geç
    final newP = _profiles.firstWhere((p) => p.id == profileId, orElse: () => _profiles.first);
    _activeProfileId = newP.id;
    _studentName = newP.name;
    _gems = newP.gems;
    _hearts = newP.hearts;
    _totalStars = newP.totalStars;
    _xp = newP.xp;
    _activeAvatar = newP.avatar;
    _activeCharacterId = newP.activeCharacterId;
    _equippedHat = newP.equippedHat;
    _equippedProp = newP.equippedProp;
    _stageStars.clear();
    _stageStars.addAll(newP.stageStars);

    _saveToLocalStorage();
    notifyListeners();
  }

  void addStudent(String name, String avatar) {
    final newId = 'profile_${DateTime.now().millisecondsSinceEpoch}';
    final newProfile = StudentProfile(
      id: newId,
      name: name.trim().isEmpty ? 'Yeni Öğrenci' : name.trim(),
      avatar: avatar,
      gems: 150,
      hearts: 5,
      totalStars: 0,
      xp: 0,
    );
    _profiles.add(newProfile);
    switchStudent(newId);
  }

  void setStudentName(String name) {
    if (name.trim().isEmpty) return;
    _studentName = name.trim();
    final currentIdx = _profiles.indexWhere((p) => p.id == _activeProfileId);
    if (currentIdx != -1) {
      _profiles[currentIdx].name = _studentName;
    }
    _saveToLocalStorage();
    notifyListeners();
  }

  void setActiveAvatar(String avatar) {
    if (avatar.trim().isEmpty) return;
    _activeAvatar = avatar.trim();
    final currentIdx = _profiles.indexWhere((p) => p.id == _activeProfileId);
    if (currentIdx != -1) {
      _profiles[currentIdx].avatar = _activeAvatar;
    }
    _saveToLocalStorage();
    notifyListeners();
  }

  void deleteStudent(String profileId) {
    if (_profiles.length <= 1) return; // En az bir profil kalmalı
    _profiles.removeWhere((p) => p.id == profileId);
    if (_activeProfileId == profileId) {
      switchStudent(_profiles.first.id);
    } else {
      _saveToLocalStorage();
      notifyListeners();
    }
  }

  void _loadFromLocalStorage() {
    if (!kIsWeb) return;
    try {
      final storage = html.window.localStorage;
      if (storage.containsKey('sye_profiles')) {
        final raw = storage['sye_profiles'];
        if (raw != null && raw.isNotEmpty) {
          final list = jsonDecode(raw) as List;
          _profiles.clear();
          for (final item in list) {
            final p = StudentProfile.fromJson(item);
            if (p.name.trim().toLowerCase() != 'd' && p.name.trim() != 'Yeni Kahraman' && p.name.trim() != 'Can') {
              _profiles.add(p);
            }
          }
        }
      }
      _profiles.removeWhere((p) => p.name.trim().toLowerCase() == 'd' || p.name.trim() == 'Yeni Kahraman' || p.name.trim() == 'Can');
      if (_profiles.isEmpty) {
        _profiles.add(StudentProfile(
          id: 'profile_1',
          name: _studentName.isNotEmpty ? _studentName : 'Öğrenci',
          avatar: '⭐',
          gems: _gems,
          hearts: _hearts,
          totalStars: _totalStars,
          xp: _xp,
          stageStars: Map.from(_stageStars),
        ));
      }
      if (storage.containsKey('sye_active_profile_id')) {
        _activeProfileId = storage['sye_active_profile_id'] ?? _profiles.first.id;
      }
      if (storage.containsKey('sye_student_name')) {
        final stName = (storage['sye_student_name'] ?? '').trim();
        if (stName == 'Yeni Kahraman' || stName == 'Can' || stName.toLowerCase() == 'd') {
          storage.remove('sye_student_name');
          _studentName = '';
        } else {
          _studentName = stName;
        }
      }
      if (storage.containsKey('sye_therapist_code')) {
        _therapistCode = storage['sye_therapist_code'] ?? '';
      }
      if (storage.containsKey('sye_is_guest')) {
        _isGuest = storage['sye_is_guest'] == 'true';
      }
      if (storage.containsKey('sye_gems')) {
        _gems = int.tryParse(storage['sye_gems'] ?? '') ?? _gems;
      }
      if (storage.containsKey('sye_hearts')) {
        _hearts = int.tryParse(storage['sye_hearts'] ?? '') ?? _hearts;
      }
      if (storage.containsKey('sye_streak_days')) {
        _streakDays = int.tryParse(storage['sye_streak_days'] ?? '') ?? _streakDays;
      }
      if (storage.containsKey('sye_last_practice_date')) {
        _lastPracticeDate = storage['sye_last_practice_date'];
      }
      if (storage.containsKey('sye_practiced_dates')) {
        final raw = storage['sye_practiced_dates'];
        if (raw != null && raw.isNotEmpty) {
          final list = jsonDecode(raw);
          if (list is List) {
            _practicedDates.addAll(list.map((e) => e.toString()));
          }
        }
      }
      if (_lastPracticeDate != null && _lastPracticeDate!.isNotEmpty) {
        _practicedDates.add(_lastPracticeDate!);
      }
      _checkStreakContinuity();
      if (storage.containsKey('sye_stars')) {
        _totalStars = int.tryParse(storage['sye_stars'] ?? '') ?? _totalStars;
      }
      if (storage.containsKey('sye_xp')) {
        final parsed = int.tryParse(storage['sye_xp'] ?? '') ?? _xp;
        // Eski sahte/mock başlangıç puanlarını (420 veya 300) temizle
        if (parsed == 420 || parsed == 300) {
          _xp = 0;
          storage['sye_xp'] = '0';
        } else {
          _xp = parsed;
        }
      }
      if (_profiles.isNotEmpty) {
        for (final p in _profiles) {
          if (p.xp == 420 || p.xp == 300) {
            p.xp = 0;
          }
        }
      }
      if (storage.containsKey('sye_active_avatar')) {
        _activeAvatar = storage['sye_active_avatar'] ?? _activeAvatar;
      }
      if (storage.containsKey('sye_active_char_name')) {
        _activeCharacterName = storage['sye_active_char_name'] ?? _activeCharacterName;
      }
      if (storage.containsKey('sye_active_char_id')) {
        _activeCharacterId = storage['sye_active_char_id'] ?? _activeCharacterId;
      }
      if (storage.containsKey('sye_unlocked_chars')) {
        final raw = storage['sye_unlocked_chars'];
        if (raw != null && raw.isNotEmpty) {
          final list = jsonDecode(raw);
          if (list is List) {
            _unlockedCharacters.addAll(list.map((e) => e.toString()));
          }
        }
      }
      if (storage.containsKey('sye_equipped_hat')) {
        _equippedHat = storage['sye_equipped_hat'];
      }
      if (storage.containsKey('sye_equipped_glasses')) {
        _equippedGlasses = storage['sye_equipped_glasses'];
      }
      if (storage.containsKey('sye_equipped_prop')) {
        _equippedProp = storage['sye_equipped_prop'];
      }
      if (storage.containsKey('sye_equipped_pet')) {
        _equippedPet = storage['sye_equipped_pet'];
      }
      if (storage.containsKey('sye_unlocked_acc')) {
        final raw = storage['sye_unlocked_acc'];
        if (raw != null && raw.isNotEmpty) {
          final list = jsonDecode(raw);
          if (list is List) {
            _unlockedAccessories.addAll(list.map((e) => e.toString()));
          }
        }
      }
      if (storage.containsKey('sye_unlocked_stickers')) {
        final raw = storage['sye_unlocked_stickers'];
        if (raw != null && raw.isNotEmpty) {
          final list = jsonDecode(raw);
          if (list is List) {
            final set = list.map((e) => e.toString().toLowerCase().trim()).toSet();
            // Eski sahte 10 mock çıkartmayı temizle
            if (set.contains('pasta') && set.contains('panda') && set.length <= 10 && totalPracticedAttempts <= 2) {
              storage.remove('sye_unlocked_stickers');
            } else {
              _unlockedStickers.addAll(set);
            }
          }
        }
      }
      if (storage.containsKey('sye_unlocked_badges')) {
        final raw = storage['sye_unlocked_badges'];
        if (raw != null && raw.isNotEmpty) {
          final list = jsonDecode(raw);
          if (list is List) {
            _unlockedBadges.addAll(list.map((e) => e.toString()));
          }
        }
      }
      final statsOwner = (storage['sye_phoneme_stats_owner'] ?? '').trim().toLowerCase();
      final currentOwner = _studentName.trim().toLowerCase();
      if (storage.containsKey('sye_phoneme_stats') &&
          currentOwner.isNotEmpty &&
          statsOwner == currentOwner) {
        final raw = storage['sye_phoneme_stats'];
        if (raw != null && raw.isNotEmpty) {
          final map = jsonDecode(raw);
          if (map is Map) {
            _phonemeStats.clear();
            map.forEach((k, v) {
              if (v is Map) {
                _phonemeStats[k.toString()] =
                    PhonemeStat.fromJson(Map<String, dynamic>.from(v));
              }
            });
          }
        }
      } else {
        _phonemeStats.clear();
        storage.remove('sye_phoneme_stats');
      }
      if (storage.containsKey('sye_stage_stars')) {
        final raw = storage['sye_stage_stars'];
        if (raw != null && raw.isNotEmpty) {
          final map = jsonDecode(raw);
          if (map is Map) {
            final keys = map.keys.toSet();
            final isMockSet = keys.length <= 5 && keys.contains('sound_p') && keys.contains('sound_b') && totalPracticedAttempts <= 2;
            if (!isMockSet) {
              map.forEach((k, v) {
                _stageStars[k.toString()] = int.tryParse(v.toString()) ?? 0;
              });
            } else {
              storage.remove('sye_stage_stars');
            }
          }
        }
      }
      if (storage.containsKey('sye_world_theme')) {
        _worldTheme = storage['sye_world_theme'] ?? _worldTheme;
      }
      if (storage.containsKey('sye_unlocked_themes')) {
        try {
          final list = jsonDecode(storage['sye_unlocked_themes'] ?? '[]');
          if (list is List) _unlockedThemes.addAll(list.map((e) => e.toString()));
        } catch (_) {}
      }
      _lastDailyChestDate = storage['sye_daily_chest_date'] ?? '';
      _dailyChestStep = int.tryParse(storage['sye_daily_chest_step'] ?? '') ?? 0;
      _bestWeeklyWords = int.tryParse(storage['sye_best_weekly_words'] ?? '') ?? 0;
      _claimedGoalTarget = int.tryParse(storage['sye_claimed_goal_target'] ?? '') ??
          ((effectivePracticedWords ~/ 50) * 50);
      if (storage.containsKey('sye_last_spin_date')) {
        _lastSpinDate = storage['sye_last_spin_date'];
      }
      if (storage.containsKey('sye_quest_date')) {
        _questDate = storage['sye_quest_date'];
        _questWordsCount = int.tryParse(storage['sye_quest_words'] ?? '') ?? 0;
        _questMiniGamesCount = int.tryParse(storage['sye_quest_minigames'] ?? '') ?? 0;
        _questMirrorCount = int.tryParse(storage['sye_quest_mirror'] ?? '') ?? 0;
        _questChestClaimed = storage['sye_quest_chest_claimed'] == 'true';
        if (storage.containsKey('sye_quest_claimed_ids')) {
          final raw = storage['sye_quest_claimed_ids'];
          if (raw != null && raw.isNotEmpty) {
            final list = jsonDecode(raw);
            if (list is List) {
              _claimedQuestIds.addAll(list.map((e) => e.toString()));
            }
          }
        }
      }
      _checkDailyQuestsReset();
      // Eğer gerçek pratik ve harita ilerlemesi sıfırsa eski sahte 80 yıldızı ve önbellek rozetlerini temizle
      if (totalPracticedAttempts == 0 && completedStagesCount == 0 && _questMiniGamesCount == 0) {
        if (_totalStars == 80) {
          _totalStars = 0;
          storage['sye_stars'] = '0';
        }
        _unlockedBadges.clear();
      }
      // Yıldız sayısı 15'ten azsa eski önbellekten kalan Yıldız Koleksiyoncusu rozetini temizle
      if (_totalStars < 15) {
        _unlockedBadges.remove('yildiz_koleksiyoncusu');
      }
      if (completedStagesCount < 3) {
        _unlockedBadges.remove('ses_yolcusu');
      }
      if (completedStagesCount < 6) {
        _unlockedBadges.remove('harita_kasifi');
      }
      if (_questMirrorCount < 1) {
        _unlockedBadges.remove('ayna_kasifi');
      }
      // Eski 'br' test profilini tarayıcı önbelleğinden temizle
      _profiles.removeWhere((p) => p.name.trim().toLowerCase() == 'br');
      if (_studentName.trim().toLowerCase() == 'br') {
        _studentName = _profiles.isNotEmpty ? _profiles.first.name : 'Yeni Kahraman';
        _activeProfileId = _profiles.isNotEmpty ? _profiles.first.id : 'profile_1';
        _isGuest = true;
        _saveToLocalStorage();
      }
    } catch (e) {
      debugPrint('LocalStorage okuma hatası: $e');
    }
  }

  void _saveToLocalStorage() {
    if (!kIsWeb) return;
    try {
      final storage = html.window.localStorage;
      // Aktif profilin anlık durumunu senkronize et
      final activeIdx = _profiles.indexWhere((p) => p.id == _activeProfileId);
      if (activeIdx != -1) {
        _profiles[activeIdx]
          ..gems = _gems
          ..hearts = _hearts
          ..totalStars = _totalStars
          ..xp = _xp
          ..avatar = _activeAvatar
          ..name = _studentName
          ..activeCharacterId = _activeCharacterId
          ..equippedHat = _equippedHat
          ..equippedProp = _equippedProp
          ..stageStars = Map.from(_stageStars);
      }
      storage['sye_profiles'] = jsonEncode(_profiles.map((p) => p.toJson()).toList());
      storage['sye_active_profile_id'] = _activeProfileId;
      storage['sye_student_name'] = _studentName;
      storage['sye_therapist_code'] = _therapistCode;
      storage['sye_is_guest'] = _isGuest ? 'true' : 'false';
      storage['sye_gems'] = _gems.toString();
      storage['sye_hearts'] = _hearts.toString();
      storage['sye_stars'] = _totalStars.toString();
      storage['sye_xp'] = _xp.toString();
      storage['sye_active_avatar'] = _activeAvatar;
      storage['sye_active_char_name'] = _activeCharacterName;
      storage['sye_active_char_id'] = _activeCharacterId;
      storage['sye_unlocked_chars'] = jsonEncode(_unlockedCharacters.toList());
      if (_equippedHat != null) storage['sye_equipped_hat'] = _equippedHat!;
      if (_equippedGlasses != null) storage['sye_equipped_glasses'] = _equippedGlasses!;
      if (_equippedProp != null) storage['sye_equipped_prop'] = _equippedProp!;
      if (_equippedPet != null) storage['sye_equipped_pet'] = _equippedPet!;
      storage['sye_unlocked_acc'] = jsonEncode(_unlockedAccessories.toList());
      storage['sye_unlocked_stickers'] = jsonEncode(_unlockedStickers.toList());
      storage['sye_unlocked_badges'] = jsonEncode(_unlockedBadges.toList());
      final statsMap = <String, dynamic>{};
      _phonemeStats.forEach((k, v) => statsMap[k] = v.toJson());
      storage['sye_phoneme_stats'] = jsonEncode(statsMap);
      storage['sye_phoneme_stats_owner'] = _studentName.trim().toLowerCase();
      storage['sye_stage_stars'] = jsonEncode(_stageStars);
      storage['sye_world_theme'] = _worldTheme;
      storage['sye_unlocked_themes'] = jsonEncode(_unlockedThemes.toList());
      storage['sye_daily_chest_date'] = _lastDailyChestDate;
      storage['sye_daily_chest_step'] = _dailyChestStep.toString();
      storage['sye_best_weekly_words'] = _bestWeeklyWords.toString();
      storage['sye_claimed_goal_target'] = _claimedGoalTarget.toString();
      storage['sye_streak_days'] = _streakDays.toString();
      if (_lastPracticeDate != null) storage['sye_last_practice_date'] = _lastPracticeDate!;
      if (_lastSpinDate != null) storage['sye_last_spin_date'] = _lastSpinDate!;
      storage['sye_practiced_dates'] = jsonEncode(_practicedDates.toList());
      if (_questDate != null) storage['sye_quest_date'] = _questDate!;
      storage['sye_quest_words'] = _questWordsCount.toString();
      storage['sye_quest_minigames'] = _questMiniGamesCount.toString();
      storage['sye_quest_mirror'] = _questMirrorCount.toString();
      storage['sye_quest_chest_claimed'] = _questChestClaimed.toString();
      storage['sye_quest_claimed_ids'] = jsonEncode(_claimedQuestIds.toList());
    } catch (e) {
      debugPrint('LocalStorage yazma hatası: $e');
    }
  }

  int _gems = 50;              // Mücevherler/Elmaslar
  int _hearts = 5;             // Canlar (Maks: 5)
  int _streakDays = 0;         // Günlük seri (gün)
  String? _lastPracticeDate;
  String? _lastSpinDate;
  final Set<String> _practicedDates = {};
  int _totalStars = 0;        // Toplam toplanan yıldız
  int _xp = 0;                // Deneyim puanı (Sıfırdan temiz başlar)

  // 🎡 Şans Çarkıfeleği Günlük Durumu
  bool get isDailyFreeSpinAvailable {
    final today = _formatDate(DateTime.now());
    return _lastSpinDate != today;
  }

  void recordDailyFreeSpin() {
    _lastSpinDate = _formatDate(DateTime.now());
    _saveToLocalStorage();
    notifyListeners();
  }

  bool spendGemsForSpin(int gemCost) {
    if (_gems >= gemCost) {
      _gems -= gemCost;
      _saveToLocalStorage();
      _syncStatsToBackend();
      notifyListeners();
      return true;
    }
    return false;
  }

  void unlockAndEquipFree({
    required String itemId,
    required String category,
    required String emoji,
  }) {
    _unlockedAccessories.add(itemId);
    equipAccessory(category, emoji);
    _saveToLocalStorage();
    notifyListeners();
  }

  // 🎯 Günlük Görevler (Duolingo Tarzı Canlı Takip)
  String? _questDate;
  int _questWordsCount = 0; // Hedef: 5
  int _questMiniGamesCount = 0; // Hedef: 1
  int _questMirrorCount = 0; // Hedef: 1
  final Set<String> _claimedQuestIds = {};
  bool _questChestClaimed = false;

  int get questWordsCount => _questWordsCount;
  int get questMiniGamesCount => _questMiniGamesCount;
  int get questMirrorCount => _questMirrorCount;
  bool isQuestClaimed(String qId) => _claimedQuestIds.contains(qId);
  bool get questChestClaimed => _questChestClaimed;

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _checkDailyQuestsReset() {
    final today = _formatDate(DateTime.now());
    if (_questDate != today) {
      _questDate = today;
      _questWordsCount = 0;
      _questMiniGamesCount = 0;
      _questMirrorCount = 0;
      _claimedQuestIds.clear();
      _questChestClaimed = false;
      _saveToLocalStorage();
    }
  }

  void recordQuestWord() {
    _checkDailyQuestsReset();
    _questWordsCount++;
    _saveToLocalStorage();
    notifyListeners();
  }

  void recordQuestMiniGame() {
    _checkDailyQuestsReset();
    _questMiniGamesCount++;
    _saveToLocalStorage();
    notifyListeners();
  }

  void recordQuestMirror() {
    _checkDailyQuestsReset();
    _questMirrorCount++;
    _saveToLocalStorage();
    notifyListeners();
  }

  bool claimQuestReward(String questId, int gemReward) {
    _checkDailyQuestsReset();
    if (_claimedQuestIds.contains(questId)) return false;
    _claimedQuestIds.add(questId);
    _gems += gemReward;
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
    return true;
  }

  bool claimDailyChest({int gems = 100, int stars = 2, int xp = 80}) {
    _checkDailyQuestsReset();
    if (_questChestClaimed) return false;
    if (_questWordsCount < 5 || _questMiniGamesCount < 1 || _questMirrorCount < 1) {
      return false;
    }
    _questChestClaimed = true;
    _gems += gems;
    _totalStars += stars;
    _xp += xp;
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
    return true;
  }

  final Set<String> _unlockedBadges = {};
  String _activeAvatar = '⭐';
  String _activeCharacterName = 'SES KAŞİFİ';
  String _activeCharacterId = 'char_skater_can';
  final Set<String> _unlockedCharacters = {'char_skater_can'};

  // 🛍️ Gardırop & Aksesuarlar
  String? _equippedHat;
  String? _equippedGlasses;
  String? _equippedProp;
  String? _equippedPet;
  final Set<String> _unlockedAccessories = {};

  // 📖 Çıkartma Albümü (Mikrofonla pratik yapıp kelimeleri bildikçe açılır)
  final Set<String> _unlockedStickers = {};

  // 🎡 Şans Çarkıfeleği Günlük Durumu
  bool _spinWheelAvailable = true;

  // 🌌 Dinamik Dünya Teması: 'day', 'night', 'candy', 'ocean'
  String _worldTheme = 'day';
  final Set<String> _unlockedThemes = {'day'};
  String get worldTheme => _worldTheme;
  Set<String> get unlockedThemes => Set.unmodifiable(_unlockedThemes);
  bool isThemeUnlocked(String theme) => _unlockedThemes.contains(theme);

  void setWorldTheme(String theme) {
    _worldTheme = theme;
    _saveToLocalStorage();
    notifyListeners();
  }

  bool buyOrEquipTheme(String themeId, {int gemCost = 100}) {
    if (_unlockedThemes.contains(themeId)) {
      setWorldTheme(themeId);
      return true;
    }
    if (_gems < gemCost) return false;
    _gems -= gemCost;
    _unlockedThemes.add(themeId);
    _worldTheme = themeId;
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
    return true;
  }

  // 🎁 Günlük Hazine Sandığı & Giriş Bonusu (1..7. gün)
  String _lastDailyChestDate = '';
  int _dailyChestStep = 0;
  int get dailyChestStep => _dailyChestStep;
  bool get canClaimDailyLoginChest => _lastDailyChestDate != _formatDate(DateTime.now());

  Map<String, dynamic> claimDailyLoginChest() {
    final today = _formatDate(DateTime.now());
    if (_lastDailyChestDate == today) {
      return {'claimed': false, 'step': _dailyChestStep, 'gems': 0, 'heart': false};
    }
    _dailyChestStep = (_dailyChestStep % 7) + 1;
    _lastDailyChestDate = today;
    const gemTable = [5, 10, 15, 20, 25, 35, 50];
    final bonusGems = gemTable[(_dailyChestStep - 1).clamp(0, 6)];
    final bonusHeart = _dailyChestStep == 7;
    _gems += bonusGems;
    if (bonusHeart && _hearts < 5) _hearts = 5;
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
    return {'claimed': true, 'step': _dailyChestStep, 'gems': bonusGems, 'heart': bonusHeart};
  }

  // 🏆 Haftalık Kişisel Rekor & Hedef
  int _bestWeeklyWords = 0;
  int _claimedGoalTarget = 0;
  int get bestWeeklyWords => _bestWeeklyWords > effectivePracticedWords ? _bestWeeklyWords : effectivePracticedWords;
  int get weeklyGoalTarget {
    if (_claimedGoalTarget < 15) return 15;
    if (_claimedGoalTarget < 30) return 30;
    if (_claimedGoalTarget < 50) return 50;
    if (_claimedGoalTarget < 100) return 100;
    return ((_claimedGoalTarget ~/ 50) + 1) * 50;
  }

  bool get canClaimWeeklyGoalChest => effectivePracticedWords >= weeklyGoalTarget;

  Map<String, dynamic> claimWeeklyGoalChest() {
    final target = weeklyGoalTarget;
    if (effectivePracticedWords < target) {
      return {'claimed': false, 'target': target, 'gems': 0};
    }
    _claimedGoalTarget = target;
    const bonusGems = 50;
    _gems += bonusGems;
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
    return {'claimed': true, 'target': target, 'gems': bonusGems};
  }

  // Seviye Yıldız İlerlemesi: id -> 1, 2, 3 yıldız (Haritada sesler tamamlandıkça dolar)
  final Map<String, int> _stageStars = {};

  // Klinik Terapist / Ebeveyn İstatistikleri
  final Map<String, PhonemeStat> _phonemeStats = {};

  int get gems => _gems;
  int get hearts => _hearts;
  int get streakDays => _streakDays;
  String? get lastPracticeDate => _lastPracticeDate;
  Set<String> get practicedDates => Set.unmodifiable(_practicedDates);
  int get totalStars => _totalStars;
  int get xp => _xp;

  /// Tamamlanan harita ses durakları sayısı (en az 1 yıldız kazanılan)
  int get completedStagesCount => _stageStars.values.where((s) => s > 0).length;

  /// Gerçek artikülasyon / telaffuz pratik kelime sayısı (Yalnızca gerçek denemeler)
  int get effectivePracticedWords {
    final fromStats = totalPracticedSuccesses;
    final fromQuests = _questWordsCount;
    return fromStats > 0 ? fromStats : fromQuests;
  }

  Set<String> get unlockedBadges {
    final set = Set<String>.from(_unlockedBadges);
    // Konuşma & Telaffuz (8 Rozet)
    if (effectivePracticedWords >= 1) set.add('ses_roket');
    if (effectivePracticedWords >= 5) set.add('fonem_dedektifi');
    if (effectivePracticedWords >= 10) set.add('kelime_ciragi');
    if (effectivePracticedWords >= 25) set.add('artikulasyon_avcisi');
    if (effectivePracticedWords >= 40) set.add('cumle_mimari');
    if (effectivePracticedWords >= 60) set.add('buyuk_usta');
    if (effectivePracticedWords >= 80) set.add('masal_anlaticisi');
    if (effectivePracticedWords >= 100) set.add('kelime_efsanesi');

    // Yıldız & Harita Aşamaları (10 Rozet)
    if (_totalStars >= 3) set.add('ilk_yildiz');
    if (_totalStars >= 15) set.add('yildiz_koleksiyoncusu');
    if (_totalStars >= 30) set.add('yildiz_sampiyonu');
    if (_totalStars >= 60) set.add('galaksi_yildizi');
    if (_totalStars >= 100) set.add('yildiz_imparatoru');
    if (completedStagesCount >= 3) set.add('ses_yolcusu');
    if (completedStagesCount >= 6) set.add('harita_kasifi');
    if (completedStagesCount >= 10) set.add('harita_fatihi');
    if (completedStagesCount >= 15) set.add('ses_fatihi_15');
    if (completedStagesCount >= 20) set.add('ses_ustasi_20');

    // Günlük Seri & Alışkanlık (6 Rozet)
    if (_streakDays >= 1) set.add('ilk_adim');
    if (_streakDays >= 3) set.add('atesli_seri');
    if (_streakDays >= 7) set.add('sonmeyen_mesale');
    if (_streakDays >= 14) set.add('altin_disiplin');
    if (_streakDays >= 30) set.add('efsanevi_seri');
    if (_practicedDates.length >= 5) set.add('istikrar_kahramani');

    // Oyun, Macera & Koleksiyon (8 Rozet)
    if (_questMirrorCount >= 1) set.add('ayna_kasifi');
    if (_questMiniGamesCount >= 3) set.add('canavar_avcisi');
    if (_unlockedStickers.isNotEmpty) set.add('cikartma_cirak');
    if (_unlockedStickers.length >= 5) set.add('cikartma_koleksiyoneri');
    if (_unlockedStickers.length >= 12) set.add('buyuk_album');
    if (_xp >= 150) set.add('lig_sampiyonu');
    if (_xp >= 400) set.add('lig_efsanesi');
    if (_gems >= 250 && (_totalStars > 0 || effectivePracticedWords > 0)) set.add('elmas_zengini');
    return set;
  }

  bool isBadgeUnlocked(String badgeId) => unlockedBadges.contains(badgeId);

  void unlockBadge(String badgeId) {
    if (!_unlockedBadges.contains(badgeId)) {
      _unlockedBadges.add(badgeId);
      _saveToLocalStorage();
      notifyListeners();
    }
  }
  String get activeAvatar => _activeAvatar;
  String get activeCharacterName => _activeCharacterName;
  String get activeCharacterId => _activeCharacterId;
  Set<String> get unlockedCharacters => _unlockedCharacters;
  Map<String, PhonemeStat> get phonemeStats => _phonemeStats;

  int _calculateStreakFromDates() {
    if (_practicedDates.isEmpty) return 0;
    final now = DateTime.now();
    DateTime cursor = DateTime(now.year, now.month, now.day);
    if (!_practicedDates.contains(_formatDate(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!_practicedDates.contains(_formatDate(cursor))) {
        return 0;
      }
    }
    int count = 0;
    while (_practicedDates.contains(_formatDate(cursor))) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  void _checkStreakContinuity() {
    final calculated = _calculateStreakFromDates();
    if (_streakDays != calculated) {
      _streakDays = calculated;
      _saveToLocalStorage();
    }
  }

  void _applyStreakMilestoneRewards() {
    if (_streakDays >= 1 && !_unlockedBadges.contains('ilk_adim')) {
      _unlockedBadges.add('ilk_adim');
      _gems += 10;
    }
    if (_streakDays >= 3 && !_unlockedBadges.contains('atesli_seri')) {
      _unlockedBadges.add('atesli_seri');
      _gems += 30;
    }
    if (_streakDays >= 7 && !_unlockedBadges.contains('sonmeyen_mesale')) {
      _unlockedBadges.add('sonmeyen_mesale');
      _gems += 75;
      if (_hearts < 5) _hearts = (_hearts + 1).clamp(0, 5);
    }
    if (_streakDays >= 14 && !_unlockedBadges.contains('altin_disiplin')) {
      _unlockedBadges.add('altin_disiplin');
      _gems += 150;
    }
    if (_streakDays >= 30 && !_unlockedBadges.contains('efsanevi_seri')) {
      _unlockedBadges.add('efsanevi_seri');
      _gems += 300;
    }
  }

  void recordPracticeToday() {
    final now = DateTime.now();
    final todayStr = _formatDate(now);
    _practicedDates.add(todayStr);
    _lastPracticeDate = todayStr;
    _streakDays = _calculateStreakFromDates();
    _applyStreakMilestoneRewards();
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
  }

  List<bool> getWeeklyCompletedDays() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return List.generate(7, (i) {
      final day = monday.add(Duration(days: i));
      final dayStr = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      return _practicedDates.contains(dayStr);
    });
  }

  void gainHeart([int amount = 1]) {
    _hearts = (_hearts + amount).clamp(0, 5);
    _saveToLocalStorage();
    notifyListeners();
  }

  bool refillHeartsWithGems({int gemCost = 50}) {
    if (_gems >= gemCost && _hearts < 5) {
      _gems -= gemCost;
      _hearts = 5;
      _saveToLocalStorage();
      _syncStatsToBackend();
      notifyListeners();
      return true;
    }
    return false;
  }

  String? get equippedHat => _equippedHat;
  String? get equippedGlasses => _equippedGlasses;
  String? get equippedProp => _equippedProp;
  String? get equippedPet => _equippedPet;
  Set<String> get unlockedAccessories => _unlockedAccessories;
  Set<String> get unlockedStickers => _unlockedStickers;
  bool get spinWheelAvailable => _spinWheelAvailable;

  int getStageStars(String stageId) => _stageStars[stageId] ?? 0;

  void setStageStars(String stageId, int stars) {
    if ((_stageStars[stageId] ?? 0) < stars) {
      _stageStars[stageId] = stars;
      _saveToLocalStorage();
      _syncStatsToBackend();
      notifyListeners();
    }
  }

  void equipCharacter(String charId, String name, String emoji) {
    if (charId != 'char_skater_can' && !_unlockedCharacters.contains(charId)) {
      return;
    }
    _activeAvatar = emoji;
    _activeCharacterName = name;
    _activeCharacterId = charId;
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
  }

  void unlockCharacter(String charId) {
    _unlockedCharacters.add(charId);
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
  }

  bool isCharacterUnlocked(String charId) =>
      charId == 'char_skater_can' || _unlockedCharacters.contains(charId);

  bool buyAndEquipCharacter({
    required String charId,
    required String name,
    required String emoji,
    required int gemCost,
  }) {
    if (_gems >= gemCost && !_unlockedCharacters.contains(charId)) {
      _gems -= gemCost;
      equipCharacter(charId, name, emoji);
      return true;
    }
    return false;
  }

  // Aksesuar Satın Alma ve Kuşanma
  bool buyAndEquipAccessory({
    required String itemId,
    required String category, // 'hat', 'glasses', 'prop'
    required String emoji,
    required int gemCost,
  }) {
    if (_gems >= gemCost && !_unlockedAccessories.contains(itemId)) {
      _gems -= gemCost;
      _unlockedAccessories.add(itemId);
      equipAccessory(category, emoji);
      _saveToLocalStorage();
      _syncStatsToBackend();
      notifyListeners();
      return true;
    }
    return false;
  }

  void equipAccessory(String category, String? emoji) {
    if (category == 'hat') _equippedHat = emoji;
    if (category == 'glasses') _equippedGlasses = emoji;
    if (category == 'prop') _equippedProp = emoji;
    if (category == 'pet') _equippedPet = emoji;
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
  }

  bool isAccessoryUnlocked(String itemId) => _unlockedAccessories.contains(itemId);

  void unlockSticker(String stickerId) {
    _unlockedStickers.add(stickerId.toLowerCase().trim());
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
  }

  bool buyHeroSticker(String stickerId, {int gemCost = 120}) {
    final key = stickerId.toLowerCase().trim();
    if (_gems >= gemCost && !_unlockedStickers.contains(key)) {
      _gems -= gemCost;
      _unlockedStickers.add(key);
      _saveToLocalStorage();
      _syncStatsToBackend();
      notifyListeners();
      return true;
    }
    return false;
  }

  bool isStickerUnlocked(String stickerId) =>
      _unlockedStickers.contains(stickerId.toLowerCase().trim());

  void claimSpinWheel() {
    _spinWheelAvailable = false;
    _saveToLocalStorage();
    notifyListeners();
  }

  /// Çıkış yapıldığında önceki kullanıcının oturum verilerini sıfırlar
  void resetSessionForLogout() {
    _isGuest = true;
    _studentName = 'Yeni Kahraman';
    _parentEmail = '';
    _therapistEmail = '';
    _therapistCode = '';
    _totalStars = 0;
    _xp = 0;
    _gems = 50;
    _hearts = 5;
    _streakDays = 0;
    _lastPracticeDate = null;
    _practicedDates.clear();
    if (kIsWeb) {
      try {
        html.window.localStorage.remove('sye_last_practice_date');
        html.window.localStorage.remove('sye_practiced_dates');
      } catch (_) {}
    }
    _questWordsCount = 0;
    _questMiniGamesCount = 0;
    _questMirrorCount = 0;
    _questChestClaimed = false;
    _claimedQuestIds.clear();
    _stageStars.clear();
    _unlockedStickers.clear();
    _unlockedBadges.clear();
    _phonemeStats.clear();
    _assignedTargetPhonemes = [];
    _saveToLocalStorage();
    notifyListeners();
  }

  Timer? _syncDebounceTimer;

  void _syncStatsToBackend() {
    if (!kIsWeb || _isGuest) return;
    if (_parentEmail.trim().isEmpty && _therapistEmail.trim().isEmpty && (_studentName.trim().isEmpty || _studentName == 'Yeni Kahraman')) {
      return;
    }
    _syncDebounceTimer?.cancel();
    _syncDebounceTimer = Timer(const Duration(milliseconds: 350), _performSyncStats);
  }

  void _performSyncStats() {
    try {
      final token = html.window.localStorage['sye_auth_token'] ?? '';
      if (token.isEmpty) return;
      final statsMap = <String, dynamic>{};
      _phonemeStats.forEach((k, v) => statsMap[k] = v.toJson());
      final req = html.HttpRequest();
      req.open('POST', '/api/students/sync-stats');
      req.setRequestHeader('Content-Type', 'application/json');
      req.setRequestHeader('Authorization', 'Bearer $token');
      req.send(jsonEncode({
        'parent_email': _parentEmail.trim(),
        'student_name': _studentName.trim(),
        'total_stars': _totalStars,
        'xp': _xp,
        'gems': _gems,
        'hearts': _hearts,
        'streak_days': _streakDays,
        'last_active_date': _lastPracticeDate ?? '',
        'practiced_dates': _practicedDates.toList(),
        'stage_stars': _stageStars,
        'unlocked_characters': _unlockedCharacters.toList(),
        'unlocked_stickers': _unlockedStickers.toList(),
        'unlocked_badges': _unlockedBadges.toList(),
        'phoneme_stats': statsMap,
      }));
    } catch (_) {}
  }

  void addReward({required int earnedStars, required int earnedXp, required int earnedGems}) {
    _totalStars += earnedStars;
    _xp += earnedXp;
    _gems += earnedGems;
    // Her yıldız/XP kazanımında bugünkü pratik ve günlük seri otomatik güncellenir
    final todayStr = _formatDate(DateTime.now());
    _practicedDates.add(todayStr);
    _lastPracticeDate = todayStr;
    _streakDays = _calculateStreakFromDates();
    _applyStreakMilestoneRewards();
    if (_totalStars >= 15 && !_unlockedBadges.contains('yildiz_koleksiyoncusu')) {
      _unlockedBadges.add('yildiz_koleksiyoncusu');
    }
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
  }

  String? buyStickerPackWithGems({int gemCost = 40, required List<String> candidateStickerIds}) {
    if (_gems < gemCost) return null;
    final locked = candidateStickerIds.where((id) => !_unlockedStickers.contains(id)).toList();
    if (locked.isEmpty) return null;
    _gems -= gemCost;
    locked.shuffle();
    final picked = locked.first;
    _unlockedStickers.add(picked);
    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
    return picked;
  }

  void loseHeart() {
    if (_hearts > 0) {
      _hearts--;
      _saveToLocalStorage();
      _syncStatsToBackend();
      notifyListeners();
    }
  }

  void refillHearts() {
    if (_gems >= 50 && _hearts < 5) {
      _gems -= 50;
      _hearts = 5;
      _saveToLocalStorage();
      _syncStatsToBackend();
      notifyListeners();
    }
  }

  /// Artikülasyon denemesini pozisyonuna ve sesine göre anlık kaydeder
  void recordAttempt({
    required String phoneme,
    required String position, // 'Başta', 'Ortada', 'Sonda', 'Cümle', 'Hikaye'
    required bool isCorrect,
  }) {
    final cleanP = phoneme.replaceAll('/', '').trim().toUpperCase();
    if (!_phonemeStats.containsKey(cleanP)) {
      _phonemeStats[cleanP] = PhonemeStat(phoneme: cleanP);
    }

    final stat = _phonemeStats[cleanP]!;
    stat.totalAttempts++;
    if (isCorrect) stat.correctAttempts++;

    final posLower = position.toLowerCase();
    if (posLower.contains('baş')) {
      stat.initialAttempts++;
      if (isCorrect) stat.initialCorrect++;
    } else if (posLower.contains('orta')) {
      stat.medialAttempts++;
      if (isCorrect) stat.medialCorrect++;
    } else if (posLower.contains('son')) {
      stat.finalAttempts++;
      if (isCorrect) stat.finalCorrect++;
    }

    try {
      final sName = _studentName.trim().toLowerCase();
      if (!_isGuest && sName.length > 1 && sName != 'd' && sName != 'test') {
        TherapistStateService().recordSession(
          studentName: _studentName,
          phoneme: cleanP,
          accuracy: stat.accuracyPercentage.toDouble(),
          wordsCorrect: stat.correctAttempts,
          wordsAttempted: stat.totalAttempts,
          therapistCode: _therapistCode,
        );
      }
    } catch (_) {}

    _saveToLocalStorage();
    _syncStatsToBackend();
    notifyListeners();
  }

  int get totalPracticedAttempts {
    int sum = 0;
    for (final s in _phonemeStats.values) {
      sum += s.totalAttempts;
    }
    return sum;
  }

  int get totalPracticedSuccesses {
    int sum = 0;
    for (final s in _phonemeStats.values) {
      sum += s.correctAttempts;
    }
    return sum;
  }

  int get overallAccuracy {
    if (totalPracticedAttempts == 0) return 0;
    return ((totalPracticedSuccesses / totalPracticedAttempts) * 100).round();
  }

  /// Klinik fonem artikülasyon verilerini sıfırlar ve temizler
  void clearTherapyStats() {
    _phonemeStats.clear();
    _saveToLocalStorage();
    notifyListeners();
  }

  /// Lig sıralaması ve XP puanını sıfırlar (Bronz Ligi 0 XP'ye döner)
  void resetLeagueAndXp() {
    _xp = 0;
    for (final p in _profiles) {
      p.xp = 0;
    }
    if (kIsWeb) {
      try {
        html.window.localStorage['sye_xp'] = '0';
        html.window.localStorage['sye_profiles'] = jsonEncode(_profiles.map((p) => p.toJson()).toList());
      } catch (_) {}
    }
    _saveToLocalStorage();
    notifyListeners();
  }

  /// Tüm ilerlemeyi temiz başlangıç için sıfırlar
  void resetAllData() {
    _xp = 0;
    _totalStars = 0;
    _streakDays = 0;
    _lastPracticeDate = null;
    _practicedDates.clear();
    _gems = 150;
    _phonemeStats.clear();
    _stageStars.clear();
    for (final p in _profiles) {
      p.xp = 0;
      p.totalStars = 0;
      p.gems = 150;
      p.stageStars.clear();
    }
    if (kIsWeb) {
      try {
        html.window.localStorage['sye_xp'] = '0';
        html.window.localStorage['sye_stars'] = '0';
        html.window.localStorage.remove('sye_phoneme_stats');
        html.window.localStorage['sye_profiles'] = jsonEncode(_profiles.map((p) => p.toJson()).toList());
      } catch (_) {}
    }
    _saveToLocalStorage();
    notifyListeners();
  }
}
