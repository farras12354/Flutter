import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:image_picker/image_picker.dart';
import 'detail_mobil.dart';
import 'landingpage.dart';
import 'login.dart';
import 'tambah_mobil.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = [
    'Semua',
    'MPV',
    'SUV',
    'Sedan',
    'City Car',
  ];

  List<Map<String, dynamic>> _cars = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchCars();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatRupiah(dynamic price) {
    if (price == null) return 'Rp 0';
    final numVal = double.tryParse(price.toString())?.toInt() ?? 0;
    final str = numVal.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final formatted = str.replaceAllMapped(reg, (Match m) => '${m[1]}.');
    return 'Rp $formatted';
  }

  String _inferCategory(String model, String brand) {
    final lower = '$brand $model'.toLowerCase();
    if (lower.contains('avanza') ||
        lower.contains('xenia') ||
        lower.contains('xpander') ||
        lower.contains('innova')) {
      return 'MPV';
    } else if (lower.contains('brio') ||
        lower.contains('jazz') ||
        lower.contains('yaris') ||
        lower.contains('agya') ||
        lower.contains('ayla')) {
      return 'City Car';
    } else if (lower.contains('fortuner') ||
        lower.contains('pajero') ||
        lower.contains('rush') ||
        lower.contains('terios') ||
        lower.contains('hrv') ||
        lower.contains('crv')) {
      return 'SUV';
    } else if (lower.contains('civic') ||
        lower.contains('camry') ||
        lower.contains('corolla') ||
        lower.contains('city')) {
      return 'Sedan';
    }
    return 'MPV';
  }

static const _defaultMobileBase = 'https://pmv9xlsz-3001.asse.devtunnels.ms';
static const _defaultLocalBase = 'http://localhost:3001';

String get _carsApiBase {
  final isMobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  return isMobile ? _defaultMobileBase : _defaultLocalBase;
}

String get _carsApiUrl {
  final isMobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  final baseUrl = isMobile ? _defaultMobileBase : _defaultLocalBase;
  return '$baseUrl/api/cars';
}

  Future<void> _fetchCars() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final url = _carsApiUrl;

    dynamic responseData;
    bool success = false;
    String? fetchError;

    try {
      final res = await http
          .get(
            Uri.parse(url),
            headers: {
              'Accept': 'application/json',
              'x-tunnel-skip-auth-redirect': '1',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is List) {
          responseData = decoded;
          success = true;
        } else if (decoded is Map<String, dynamic> && decoded['data'] is List) {
          responseData = decoded['data'];
          success = true;
        } else {
          fetchError = 'Format data API tidak sesuai';
        }
      } else {
        fetchError = 'Gagal memuat data dari $url (Status ${res.statusCode})';
      }
    } catch (e) {
      fetchError = 'Gagal terhubung ke $url: $e';
    }

    if (!mounted) return;

    if (success && responseData is List) {
      final List<Map<String, dynamic>> loadedCars = [];
      for (final item in responseData) {
        if (item is Map<String, dynamic>) {
          final brand = item['brand']?.toString() ?? '';
          final model = item['model']?.toString() ?? '';
          final fullName = brand.isNotEmpty && model.isNotEmpty
              ? '$brand $model'
              : (model.isNotEmpty
                  ? model
                  : (brand.isNotEmpty ? brand : 'Mobil'));

          final category = _inferCategory(model, brand);
          final rawPrice = item['price_per_day'];
          final formattedPrice = _formatRupiah(rawPrice);

          final year = item['year']?.toString() ?? '';
          final color = item['color']?.toString();
          final plate = item['license_plate']?.toString() ?? '';

          final specsParts = <String>[];
          if (year.isNotEmpty) specsParts.add('Tahun $year');
          if (color != null && color.isNotEmpty) specsParts.add(color);
          if (plate.isNotEmpty) specsParts.add(plate);
          final specs = specsParts.isNotEmpty
              ? specsParts.join(' • ')
              : 'Spesifikasi Lengkap';

          final rawImage = item['image']?.toString();

          loadedCars.add({
            'id': item['id'],
            'owner_id': item['owner_id'],
            'brand': brand,
            'model': model,
            'name': fullName,
            'category': category,
            'specs': specs,
            'price': formattedPrice,
            'raw_price': rawPrice,
            'rating': '4.8',
            'status': item['status']?.toString() ?? 'available',
            'image': rawImage,
            'license_plate': plate,
            'year': year,
            'color': color,
            'owner_name': item['owner_name']?.toString() ?? 'Admin Rental',
            'owner_phone': item['owner_phone']?.toString() ?? '-',
          });
        }
      }

      setState(() {
        _cars = loadedCars;
        _isLoading = false;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _errorMessage = fetchError ?? 'Tidak dapat terhubung ke server API';
        _isLoading = false;
      });
    }
  }

  void _showBookingDialog(Map<String, dynamic> car) {
    final isAvailable = car['status'] == 'available';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.directions_car_rounded,
                    color: Color(0xFFEF4444),
                    size: 32,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        car['name'],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        car['specs'],
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 32),
            const Text(
              'Rincian Pemesanan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tarif per hari:',
                    style: TextStyle(color: Colors.grey)),
                Text(car['price'],
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 6),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Durasi Sewa:', style: TextStyle(color: Colors.grey)),
                Text('1 Hari (Lepas Kunci)',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Status:', style: TextStyle(color: Colors.grey)),
                Text(
                  isAvailable ? 'Tersedia' : 'Sedang Disewa',
                  style: TextStyle(
                    color: isAvailable ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (car['owner_name'] != null &&
                car['owner_name'].toString().isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Pemilik:', style: TextStyle(color: Colors.grey)),
                  Text(
                    car['owner_name'],
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 6),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Asuransi:', style: TextStyle(color: Colors.grey)),
                Text('Termasuk (Gratis)',
                    style: TextStyle(
                        color: Colors.green, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: isAvailable
                  ? () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: Colors.green,
                          content:
                              Text('Pemesanan ${car['name']} berhasil diajukan!'),
                        ),
                      );
                    }
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                disabledBackgroundColor: Colors.grey.shade400,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                isAvailable ? 'Konfirmasi & Bayar' : 'Mobil Sedang Disewa',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Akun'),
        content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const CarRentalLandingPage()),
                (route) => false,
              );
            },
            style:
                FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadImageForCar(Map<String, dynamic> car) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1200,
    );
    if (image == null) return;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Mengunggah gambar...'), duration: Duration(seconds: 60)),
    );

    try {
      final uri = Uri.parse('$_carsApiBase/api/cars/${car['id']}');
      final request = http.MultipartRequest('PUT', uri);
      request.headers['x-tunnel-skip-auth-redirect'] = '1';

      request.fields['brand'] = car['brand'] ?? '';
      request.fields['model'] = car['model'] ?? '';
      request.fields['license_plate'] = car['license_plate'] ?? '';
      request.fields['year'] = car['year']?.toString() ?? '';
      request.fields['color'] = car['color']?.toString() ?? '';
      request.fields['price_per_day'] = car['raw_price']?.toString() ?? '0';
      request.fields['status'] = car['status'] ?? 'available';

      final bytes = await image.readAsBytes();
      final ext = image.name.split('.').last.toLowerCase();
      final mimeType = ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: image.name,
        contentType: http_parser.MediaType.parse(mimeType),
      ));

      final response = await request.send().timeout(const Duration(seconds: 30));

      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: Colors.green, content: Text('Gambar berhasil ditambahkan!')),
        );
        _fetchCars();
      } else {
        final body = await response.stream.bytesToString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: const Color(0xFFEF4444), content: Text('Gagal: $body')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: const Color(0xFFEF4444), content: Text('Error: $e')),
      );
    }
  }

  Future<void> _deleteImageForCar(Map<String, dynamic> car) async {
    // Konfirmasi dulu
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto ${car['name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Menghapus foto...'), duration: Duration(seconds: 60)),
    );

    try {
      final uri = Uri.parse('$_carsApiBase/api/cars/${car['id']}');
      final request = http.MultipartRequest('PUT', uri);
      request.headers['x-tunnel-skip-auth-redirect'] = '1';
      request.fields['brand'] = car['brand'] ?? '';
      request.fields['model'] = car['model'] ?? '';
      request.fields['license_plate'] = car['license_plate'] ?? '';
      request.fields['year'] = car['year']?.toString() ?? '';
      request.fields['color'] = car['color']?.toString() ?? '';
      request.fields['price_per_day'] = car['raw_price']?.toString() ?? '0';
      request.fields['status'] = car['status'] ?? 'available';
      request.fields['image'] = '';

      final response = await request.send().timeout(const Duration(seconds: 15));

      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: Colors.green, content: Text('Foto berhasil dihapus!')),
        );
        _fetchCars();
      } else {
        final body = await response.stream.bytesToString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: const Color(0xFFEF4444), content: Text('Gagal: $body')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: const Color(0xFFEF4444), content: Text('Error: $e')),
      );
    }
  }

  Widget _buildCarImage(dynamic image) {
    final imageStr = image?.toString() ?? '';
    final isNetwork =
        imageStr.startsWith('http://') || imageStr.startsWith('https://');

    if (isNetwork) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          imageStr,
          height: 140,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _buildPlaceholderCarIcon(),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              height: 140,
              width: double.infinity,
              color: const Color(0xFFFFF1F2),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFEF4444),
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    return _buildPlaceholderCarIcon();
  }

  Widget _buildPlaceholderCarIcon() {
    return Container(
      height: 130,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.directions_car_filled_rounded,
        size: 64,
        color: Color(0xFFEF4444),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredCars = _cars.where((car) {
      final matchCategory = _selectedCategory == 'Semua' ||
          car['category'] == _selectedCategory ||
          car['brand'] == _selectedCategory;
      final matchSearch = _searchQuery.isEmpty ||
          car['name']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          car['brand']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          car['model']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          car['category']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          car['license_plate']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          car['specs']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());
      return matchCategory && matchSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TambahMobilPage()),
            );
            if (result == true) _fetchCars();
          },
          backgroundColor: const Color(0xFFEF4444),
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text(
            'Tambah Mobil',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.directions_car_rounded,
                color: Color(0xFFEF4444),
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'RentalMobil',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Segarkan Data',
            onPressed: _fetchCars,
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF64748B)),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchCars,
          color: const Color(0xFFEF4444),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Halo, Selamat datang 👋',
                        style:
                            TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        UserSession.currentUserEmail.isNotEmpty
                            ? UserSession.currentUserEmail
                            : 'Pelanggan',
                        style: const TextStyle(
                            color: Color(0xFF64748B), fontSize: 13),
                      ),
                    ],
                  ),
                  CircleAvatar(
                    backgroundColor: const Color(0xFFFFF1F2),
                    child: Text(
                      UserSession.currentUserEmail.isNotEmpty
                          ? UserSession.currentUserEmail[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _searchController,
                onChanged: (val) {
                  setState(() => _searchQuery = val);
                },
                decoration: InputDecoration(
                  hintText: 'Cari mobil, merk, plat, tipe...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Kategori Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    final isSelected = cat == _selectedCategory;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: const Color(0xFFEF4444),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) {
                          setState(() => _selectedCategory = cat);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isLoading
                        ? 'Memuat Mobil...'
                        : 'Mobil Pilihan (${filteredCars.length})',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  if (_isLoading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // State Loading
              if (_isLoading && _cars.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      vertical: 48, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(color: Color(0xFFEF4444)),
                      const SizedBox(height: 16),
                      const Text(
                        'Memuat data dari API...',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _carsApiUrl,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Color(0xFF64748B), fontSize: 12),
                      ),
                    ],
                  ),
                )
              // State Error
              else if (_errorMessage != null && _cars.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      vertical: 36, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFECDD3)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 48,
                        color: Color(0xFFEF4444),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Gagal Memuat Data Mobil',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Color(0xFF64748B), fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _fetchCars,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              // State Kosong (tidak ada hasil filter)
              else if (filteredCars.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      vertical: 40, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.directions_car_outlined,
                        size: 48,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _searchQuery.isNotEmpty || _selectedCategory != 'Semua'
                            ? 'Mobil tidak ditemukan'
                            : 'Belum ada data mobil',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _searchQuery.isNotEmpty
                            ? 'Coba gunakan kata kunci pencarian yang lain.'
                            : 'Data mobil tidak ditemukan pada kategori ini.',
                        style: const TextStyle(
                            color: Color(0xFF64748B), fontSize: 13),
                      ),
                    ],
                  ),
                )
              // State Ada Data
              else
                ...filteredCars.map((car) {
                  final isAvailable = car['status'] == 'available';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailMobilPage(car: car),
                          ),
                        );
                      },
                      child: Card(
                      margin: EdgeInsets.zero,
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                _buildCarImage(car['image']),
                                // Tombol tambah/ganti gambar
                                if (car['image'] == null || car['image'].toString().isEmpty || (!car['image'].toString().startsWith('http://') && !car['image'].toString().startsWith('https://')))
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: GestureDetector(
                                      onTap: () => _uploadImageForCar(car),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.add_a_photo_rounded, color: Colors.white, size: 14),
                                            SizedBox(width: 4),
                                            Text('Tambah Foto', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                // Tombol hapus gambar
                                if (car['image'] != null && car['image'].toString().startsWith('http'))
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: GestureDetector(
                                      onTap: () => _deleteImageForCar(car),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.delete_outline_rounded, color: Colors.white, size: 14),
                                            SizedBox(width: 4),
                                            Text('Hapus Foto', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isAvailable
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFFF59E0B),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.12),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      isAvailable ? 'Tersedia' : 'Sedang Disewa',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    car['name'],
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        color: Color(0xFFF59E0B), size: 18),
                                    Text(
                                      ' ${car['rating']}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              car['specs'],
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: car['price'],
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const TextSpan(
                                        text: ' / hari',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                FilledButton(
                                  onPressed: isAvailable
                                      ? () => _showBookingDialog(car)
                                      : null,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFEF4444),
                                    disabledBackgroundColor:
                                        Colors.grey.shade300,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: Text(
                                    isAvailable
                                        ? 'Sewa Sekarang'
                                        : 'Sedang Disewa',
                                    style: TextStyle(
                                      color: isAvailable
                                          ? Colors.white
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
