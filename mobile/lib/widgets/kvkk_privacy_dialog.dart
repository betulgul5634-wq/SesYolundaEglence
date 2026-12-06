import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../screens/onboarding_auth_screen.dart';

/// 🛡️ KVKK (6698) & GDPR Aydınlatma Metni, Veri İndirme ve Hesap Silme Paneli
class KvkkPrivacyDialog extends StatefulWidget {
  final bool showDataRights;
  const KvkkPrivacyDialog({super.key, this.showDataRights = false});

  static Future<void> show(BuildContext context, {bool showDataRights = false}) {
    return showDialog(
      context: context,
      builder: (_) => KvkkPrivacyDialog(showDataRights: showDataRights),
    );
  }

  @override
  State<KvkkPrivacyDialog> createState() => _KvkkPrivacyDialogState();
}

class _KvkkPrivacyDialogState extends State<KvkkPrivacyDialog> {
  bool _isBusy = false;

  String get _token =>
      kIsWeb ? (html.window.localStorage['sye_auth_token'] ?? '').trim() : '';

  Future<void> _exportMyData() async {
    if (!kIsWeb || _token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veri indirmek için aktif oturum gereklidir.')),
      );
      return;
    }
    setState(() => _isBusy = true);
    try {
      final req = await html.HttpRequest.request(
        '/api/auth/my-data',
        method: 'GET',
        requestHeaders: {'Authorization': 'Bearer $_token'},
      );
      final raw = req.responseText ?? '{}';
      final pretty = const JsonEncoder.withIndent('  ').convert(jsonDecode(raw));
      final blob = html.Blob([pretty], 'application/json;charset=utf-8');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute('download', 'ses_yolunda_verilerim.json')
        ..click();
      html.Url.revokeObjectUrl(url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Kişisel verileriniz JSON olarak indirildi (KVKK m.11 / GDPR Art.20).'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veri dışa aktarılamadı: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _confirmAndDeleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hesabı Kalıcı Sil? ⚠️', style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Text(
          'KVKK Madde 7 / GDPR Madde 17 kapsamında hesabınız, tüm terapi seanslarınız, '
          'oyun puanlarınız ve ses kayıtlarınız sunucudan kalıcı olarak silinecektir. Bu işlem geri alınamaz.',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Evet, Kalıcı Olarak Sil'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      if (kIsWeb && _token.isNotEmpty) {
        await html.HttpRequest.request(
          '/api/auth/my-account',
          method: 'DELETE',
          requestHeaders: {'Authorization': 'Bearer $_token'},
        );
        html.window.localStorage.remove('sye_auth_token');
        html.window.localStorage.remove('sye_user_role');
        html.window.localStorage.remove('sye_student_name');
        html.window.localStorage.remove('sye_parent_email');
        html.window.localStorage.remove('sye_therapist_code');
      }
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const OnboardingAuthScreen()),
        (_) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🗑️ Hesabınız ve tüm verileriniz kalıcı olarak silindi.'),
          backgroundColor: Color(0xFF374151),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hesap silinemedi: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 580),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('🛡️', style: TextStyle(fontSize: 22)),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'KVKK & GDPR Veri Gizliliği',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('1. Veri Sorumlusu ve İşleme Amacı'),
                      _sectionBody(
                        'Ses Yolunda Eğlence platformunda paylaşılan veriler; yalnızca çocuğun artikülasyon '
                        'terapisi egzersizlerinin yapay zeka ile analiz edilmesi, gelişim raporlarının oluşturulması '
                        've eşleştiği Dil ve Konuşma Terapisti tarafından takip edilebilmesi amacıyla işlenir.',
                      ),
                      const SizedBox(height: 10),
                      _sectionTitle('2. İşlenen Kişisel ve Klinik Veriler'),
                      _sectionBody(
                        '• Kimlik/Profil: Ad veya takma ad, yaş grubu, seçilen avatar.\n'
                        '• İletişim: Veli/terapist e-posta adresi (yalnızca hesap doğrulama ve bildirim için).\n'
                        '• Ses ve Terapi Verileri: Egzersiz ses kayıtları, doğruluk puanları ve hata dağılımları.',
                      ),
                      const SizedBox(height: 10),
                      _sectionTitle('3. Güvenlik ve Üçüncü Taraf Paylaşımı'),
                      _sectionBody(
                        'Şifreler PBKDF2-SHA256 ile özetlenerek saklanır, oturumlar JWT ile korunur. '
                        'Ses kayıtları ve gelişim puanları reklam/pazarlama amacıyla hiçbir üçüncü tarafla paylaşılmaz; '
                        'yalnızca geçerli terapist koduyla eşleşen yetkili uzman erişebilir.',
                      ),
                      const SizedBox(height: 10),
                      _sectionTitle('4. Haklarınız (KVKK m.11 & GDPR Art.15-20)'),
                      _sectionBody(
                        'Dilediğiniz zaman kayıtlı tüm verilerinizi JSON formatında indirebilir (Veri Taşınabilirliği) '
                        'veya hesabınızı tüm ses kayıtlarıyla birlikte sunucudan kalıcı olarak silebilirsiniz (Unutulma Hakkı).',
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.showDataRights && _token.isNotEmpty) ...[
                const Divider(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isBusy ? null : _exportMyData,
                        icon: const Icon(Icons.download_rounded, size: 17),
                        label: const Text('Verilerimi İndir', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0284C7),
                          side: const BorderSide(color: Color(0xFF38BDF8)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isBusy ? null : _confirmAndDeleteAccount,
                        icon: const Icon(Icons.delete_forever_rounded, size: 17),
                        label: const Text('Hesabımı Sil', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Anladım, Kapat', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Text(t, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
      );

  Widget _sectionBody(String t) => Text(
        t,
        style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF334155), fontWeight: FontWeight.w500),
      );
}
