import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  runApp(const TalyaHafriyatApp());
}

class TalyaHafriyatApp extends StatelessWidget {
  const TalyaHafriyatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Talya Hafriyat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE65100),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF212121),
          foregroundColor: Colors.white,
        ),
      ),
      home: const AnaSayfa(),
    );
  }
}

class CalismaKaydi {
  final String id;
  final String tarih;
  final String musteri;
  final String isTuru;
  final double saat;
  final double birimFiyat;
  final double alinanOdeme;

  CalismaKaydi({
    required this.id,
    required this.tarih,
    required this.musteri,
    required this.isTuru,
    required this.saat,
    required this.birimFiyat,
    required this.alinanOdeme,
  });

  double get toplamTutar => saat * birimFiyat;
  double get kalanBakiye => toplamTutar - alinanOdeme;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tarih': tarih,
        'musteri': musteri,
        'isTuru': isTuru,
        'saat': saat,
        'birimFiyat': birimFiyat,
        'alinanOdeme': alinanOdeme,
      };

  factory CalismaKaydi.fromJson(Map<String, dynamic> json) => CalismaKaydi(
        id: json['id'],
        tarih: json['tarih'],
        musteri: json['musteri'],
        isTuru: json['isTuru'],
        saat: (json['saat'] as num).toDouble(),
        birimFiyat: (json['birimFiyat'] as num).toDouble(),
        alinanOdeme: (json['alinanOdeme'] as num).toDouble(),
      );
}

class YakitKaydi {
  final String id;
  final String tarih;
  final String makine;
  final double litre;
  final double tutar;

  YakitKaydi({
    required this.id,
    required this.tarih,
    required this.makine,
    required this.litre,
    required this.tutar,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'tarih': tarih,
        'makine': makine,
        'litre': litre,
        'tutar': tutar,
      };

  factory YakitKaydi.fromJson(Map<String, dynamic> json) => YakitKaydi(
        id: json['id'],
        tarih: json['tarih'],
        makine: json['makine'],
        litre: (json['litre'] as num).toDouble(),
        tutar: (json['tutar'] as num).toDouble(),
      );
}

class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});

  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  int _seciliSekme = 0;
  List<CalismaKaydi> _calismalar = [];
  List<YakitKaydi> _yakitlar = [];

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  Future<File> get _veriDosyasi async {
    final dizin = await getApplicationDocumentsDirectory();
    return File('${dizin.path}/talya_hafriyat_data.json');
  }

  Future<void> _verileriYukle() async {
    try {
      final dosya = await _veriDosyasi;
      if (await dosya.exists()) {
        final icerik = await dosya.readAsString();
        final Map<String, dynamic> veri = jsonDecode(icerik);
        setState(() {
          _calismalar = (veri['calismalar'] as List? ?? [])
              .map((e) => CalismaKaydi.fromJson(e))
              .toList();
          _yakitlar = (veri['yakitlar'] as List? ?? [])
              .map((e) => YakitKaydi.fromJson(e))
              .toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _verileriKaydet() async {
    final dosya = await _veriDosyasi;
    final veri = {
      'calismalar': _calismalar.map((e) => e.toJson()).toList(),
      'yakitlar': _yakitlar.map((e) => e.toJson()).toList(),
    };
    await dosya.writeAsString(jsonEncode(veri));
  }

  String _bugunTarih() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}';
  }

  Future<void> _csvDisaAktar() async {
    final buffer = StringBuffer();
    buffer.writeln('--- TALYA HAFRIYAT CALISMA VE CARI KAYITLARI ---');
    buffer.writeln('Tarih;Musteri;Is Turu;Saat;Birim Fiyat;Toplam Tutar;Alinan Odeme;Kalan Bakiye');
    for (final c in _calismalar) {
      buffer.writeln(
          '${c.tarih};${c.musteri};${c.isTuru};${c.saat};${c.birimFiyat};${c.toplamTutar};${c.alinanOdeme};${c.kalanBakiye}');
    }
    buffer.writeln('');
    buffer.writeln('--- YAKIT KAYITLARI ---');
    buffer.writeln('Tarih;Makine;Litre;Tutar');
    for (final y in _yakitlar) {
      buffer.writeln('${y.tarih};${y.makine};${y.litre};${y.tutar}');
    }

    final geciciDizin = await getTemporaryDirectory();
    final csvDosya = File('${geciciDizin.path}/talya_hafriyat_rapor.csv');
    await csvDosya.writeAsString('\uFEFF${buffer.toString()}');

    await Share.shareXFiles(
      [XFile(csvDosya.path)],
      text: 'Talya Hafriyat Çalışma ve Yakıt Raporu',
    );
  }

  void _calismaEklePenceresi() {
    final tarihCtrl = TextEditingController(text: _bugunTarih());
    final musteriCtrl = TextEditingController();
    final isTuruCtrl = TextEditingController(text: 'Temel Kazı');
    final saatCtrl = TextEditingController();
    final fiyatCtrl = TextEditingController();
    final odemeCtrl = TextEditingController(text: '0');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Yeni Çalışma / Cari Kaydı',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: tarihCtrl,
                decoration: const InputDecoration(labelText: 'Tarih', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: musteriCtrl,
                decoration: const InputDecoration(labelText: 'Müşteri / Şantiye Adı', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: isTuruCtrl,
                decoration: const InputDecoration(labelText: 'Yapılan İş (Kazı, Kırıcı, Tesviye vb.)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: saatCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Çalışma Saati', border: OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: fiyatCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Saat Ücreti (₺)', border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: odemeCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Alınan Ödeme (₺)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (musteriCtrl.text.trim().isEmpty) return;
                    final yeni = CalismaKaydi(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      tarih: tarihCtrl.text.trim(),
                      musteri: musteriCtrl.text.trim(),
                      isTuru: isTuruCtrl.text.trim(),
                      saat: double.tryParse(saatCtrl.text.replaceAll(',', '.')) ?? 0,
                      birimFiyat: double.tryParse(fiyatCtrl.text.replaceAll(',', '.')) ?? 0,
                      alinanOdeme: double.tryParse(odemeCtrl.text.replaceAll(',', '.')) ?? 0,
                    );
                    setState(() => _calismalar.insert(0, yeni));
                    _verileriKaydet();
                    Navigator.pop(ctx);
                  },
                  child: const Text('Kaydet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _yakitEklePenceresi() {
    final tarihCtrl = TextEditingController(text: _bugunTarih());
    final makineCtrl = TextEditingController(text: 'Ekskavatör');
    final litreCtrl = TextEditingController();
    final tutarCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Yeni Yakıt Kaydı',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: tarihCtrl,
                decoration: const InputDecoration(labelText: 'Tarih', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: makineCtrl,
                decoration: const InputDecoration(labelText: 'Makine / Araç', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: litreCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Alınan Litre', border: OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: tutarCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Toplam Tutar (₺)', border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final yeni = YakitKaydi(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      tarih: tarihCtrl.text.trim(),
                      makine: makineCtrl.text.trim(),
                      litre: double.tryParse(litreCtrl.text.replaceAll(',', '.')) ?? 0,
                      tutar: double.tryParse(tutarCtrl.text.replaceAll(',', '.')) ?? 0,
                    );
                    setState(() => _yakitlar.insert(0, yeni));
                    _verileriKaydet();
                    Navigator.pop(ctx);
                  },
                  child: const Text('Kaydet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ozetEkrani() {
    final toplamSaat = _calismalar.fold<double>(0, (sum, e) => sum + e.saat);
    final toplamHakEdis = _calismalar.fold<double>(0, (sum, e) => sum + e.toplamTutar);
    final toplamAlinan = _calismalar.fold<double>(0, (sum, e) => sum + e.alinanOdeme);
    final toplamAlacak = toplamHakEdis - toplamAlinan;
    final toplamLitre = _yakitlar.fold<double>(0, (sum, e) => sum + e.litre);
    final toplamYakitTutar = _yakitlar.fold<double>(0, (sum, e) => sum + e.tutar);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _ozetKart('Toplam Çalışma Saati', '${toplamSaat.toStringAsFixed(1)} Saat', Icons.timer, Colors.orange.shade800),
        _ozetKart('Toplam Hak Ediş', '${toplamHakEdis.toStringAsFixed(2)} ₺', Icons.account_balance_wallet, Colors.blue.shade800),
        _ozetKart('Tahsil Edilen', '${toplamAlinan.toStringAsFixed(2)} ₺', Icons.check_circle, Colors.green.shade700),
        _ozetKart('Kalan Alacak (Bakiye)', '${toplamAlacak.toStringAsFixed(2)} ₺', Icons.pending_actions, Colors.red.shade700),
        const Divider(height: 24),
        _ozetKart('Toplam Yakıt Tüketimi', '${toplamLitre.toStringAsFixed(1)} Litre', Icons.local_gas_station, Colors.brown.shade700),
        _ozetKart('Toplam Yakıt Gideri', '${toplamYakitTutar.toStringAsFixed(2)} ₺', Icons.receipt_long, Colors.grey.shade800),
      ],
    );
  }

  Widget _ozetKart(String baslik, String deger, IconData ikon, Color renk) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: renk, child: Icon(ikon, color: Colors.white)),
        title: Text(baslik, style: const TextStyle(fontSize: 14)),
        subtitle: Text(deger, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _calismaListesi() {
    if (_calismalar.isEmpty) {
      return const Center(child: Text('Henüz çalışma kaydı eklenmedi.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _calismalar.length,
      itemBuilder: (ctx, i) {
        final c = _calismalar[i];
        return Card(
          child: ListTile(
            title: Text('${c.musteri} (${c.tarih})', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
              '${c.isTuru} • ${c.saat} Saat x ${c.birimFiyat.toStringAsFixed(0)} ₺\n'
              'Toplam: ${c.toplamTutar.toStringAsFixed(2)} ₺ | Kalan: ${c.kalanBakiye.toStringAsFixed(2)} ₺',
            ),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () {
                setState(() => _calismalar.removeAt(i));
                _verileriKaydet();
              },
            ),
          ),
        );
      },
    );
  }

  Widget _yakitListesi() {
    if (_yakitlar.isEmpty) {
      return const Center(child: Text('Henüz yakıt kaydı eklenmedi.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _yakitlar.length,
      itemBuilder: (ctx, i) {
        final y = _yakitlar[i];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.local_gas_station, color: Colors.orange),
            title: Text('${y.makine} (${y.tarih})', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${y.litre.toStringAsFixed(1)} Litre • ${y.tutar.toStringAsFixed(2)} ₺'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () {
                setState(() => _yakitlar.removeAt(i));
                _verileriKaydet();
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ekranlar = [_ozetEkrani(), _calismaListesi(), _yakitListesi()];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Talya Hafriyat'),
        actions: [
          IconButton(
            tooltip: 'CSV / Excel Raporu Paylaş',
            icon: const Icon(Icons.share),
            onPressed: _csvDisaAktar,
          ),
        ],
      ),
      body: ekranlar[_seciliSekme],
      floatingActionButton: _seciliSekme == 0
          ? null
          : FloatingActionButton.extended(
              onPressed: _seciliSekme == 1 ? _calismaEklePenceresi : _yakitEklePenceresi,
              icon: const Icon(Icons.add),
              label: Text(_seciliSekme == 1 ? 'Çalışma Ekle' : 'Yakıt Ekle'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _seciliSekme,
        onDestinationSelected: (index) => setState(() => _seciliSekme = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Özet'),
          NavigationDestination(icon: Icon(Icons.engineering), label: 'Çalışma / Cari'),
          NavigationDestination(icon: Icon(Icons.local_gas_station), label: 'Yakıt'),
        ],
      ),
    );
  }
}
