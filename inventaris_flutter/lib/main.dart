
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const InventarisApp());
}

// Alamat REST API PHP
const String apiUrl = 'http://127.0.0.1:8000/barang.php';

class InventarisApp extends StatelessWidget {
  const InventarisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Inventaris Barang',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF173B70),
        ),
        useMaterial3: true,
      ),
      home: const BarangPage(),
    );
  }
}

// Model data barang
class Barang {
  final int id;
  final String kode;
  final String nama;
  final int stok;

  Barang({
    required this.id,
    required this.kode,
    required this.nama,
    required this.stok,
  });

  factory Barang.fromJson(Map<String, dynamic> json) {
    return Barang(
      id: int.parse(json['id'].toString()),
      kode: json['kode'].toString(),
      nama: json['nama'].toString(),
      stok: int.parse(json['stok'].toString()),
    );
  }
}

// Halaman utama
class BarangPage extends StatefulWidget {
  const BarangPage({super.key});

  @override
  State<BarangPage> createState() => _BarangPageState();
}

class _BarangPageState extends State<BarangPage> {
  List<Barang> daftarBarang = [];
  bool sedangMemuat = false;
  String? pesanError;

  @override
  void initState() {
    super.initState();
    ambilDataBarang();
  }

  // GET: mengambil semua data barang
  Future<void> ambilDataBarang() async {
    setState(() {
      sedangMemuat = true;
      pesanError = null;
    });

    try {
      final response = await http.get(
        Uri.parse(apiUrl),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final dynamic hasil = jsonDecode(response.body);

        if (hasil is! List) {
          throw Exception('Format data dari API bukan daftar barang.');
        }

        setState(() {
          daftarBarang = hasil
              .map((item) => Barang.fromJson(item))
              .toList();
        });
      } else {
        throw Exception(
          'Gagal mengambil data. HTTP ${response.statusCode}',
        );
      }
    } catch (e) {
      setState(() {
        pesanError = e.toString();
      });
    } finally {
      setState(() {
        sedangMemuat = false;
      });
    }
  }

  // POST: menambahkan barang
  Future<void> tambahBarang(
    String kode,
    String nama,
    int stok,
  ) async {
    final response = await http.post(
      Uri.parse(apiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'kode': kode,
        'nama': nama,
        'stok': stok,
      }),
    );

    if (response.statusCode == 201) {
      await ambilDataBarang();
      tampilkanPesan('Barang berhasil ditambahkan');
    } else {
      throw Exception('Gagal menambahkan barang: ${response.body}');
    }
  }

  // PUT: mengubah seluruh data barang
  Future<void> ubahBarang(
    int id,
    String kode,
    String nama,
    int stok,
  ) async {
    final uri = Uri.parse(apiUrl).replace(
      queryParameters: {'id': id.toString()},
    );

    final response = await http.put(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'kode': kode,
        'nama': nama,
        'stok': stok,
      }),
    );

    if (response.statusCode == 200) {
      await ambilDataBarang();
      tampilkanPesan('Barang berhasil diubah');
    } else {
      throw Exception('Gagal mengubah barang: ${response.body}');
    }
  }

  // DELETE: menghapus barang
  Future<void> hapusBarang(int id) async {
    final uri = Uri.parse(apiUrl).replace(
      queryParameters: {'id': id.toString()},
    );

    final response = await http.delete(uri);

    if (response.statusCode == 204) {
      await ambilDataBarang();
      tampilkanPesan('Barang berhasil dihapus');
    } else {
      throw Exception('Gagal menghapus barang: ${response.body}');
    }
  }

  void tampilkanPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  // Form tambah dan edit barang
  Future<void> tampilkanForm({Barang? barang}) async {
    final formKey = GlobalKey<FormState>();

    final kodeController = TextEditingController(
      text: barang?.kode ?? '',
    );
    final namaController = TextEditingController(
      text: barang?.nama ?? '',
    );
    final stokController = TextEditingController(
      text: barang?.stok.toString() ?? '',
    );

    final bool modeEdit = barang != null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool sedangMenyimpan = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                modeEdit ? 'Ubah Barang' : 'Tambah Barang',
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: kodeController,
                      decoration: const InputDecoration(
                        labelText: 'Kode Barang',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Kode barang harus diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: namaController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Barang',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama barang harus diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: stokController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stok',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final stok = int.tryParse(value ?? '');

                        if (stok == null || stok < 0) {
                          return 'Masukkan stok berupa angka 0 atau lebih';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: sedangMenyimpan
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: sedangMenyimpan
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          setDialogState(() {
                            sedangMenyimpan = true;
                          });

                          try {
                            final kode = kodeController.text.trim();
                            final nama = namaController.text.trim();
                            final stok = int.parse(
                              stokController.text.trim(),
                            );

                            if (modeEdit) {
                              await ubahBarang(
                                barang.id,
                                kode,
                                nama,
                                stok,
                              );
                            } else {
                              await tambahBarang(
                                kode,
                                nama,
                                stok,
                              );
                            }

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                          } catch (e) {
                            tampilkanPesan(e.toString());
                            setDialogState(() {
                              sedangMenyimpan = false;
                            });
                          }
                        },
                  child: Text(
                    sedangMenyimpan ? 'Menyimpan...' : 'Simpan',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    kodeController.dispose();
    namaController.dispose();
    stokController.dispose();
  }

  // Konfirmasi sebelum menghapus
  Future<void> konfirmasiHapus(Barang barang) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Barang'),
        content: Text(
          'Apakah kamu yakin ingin menghapus ${barang.nama}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      try {
        await hapusBarang(barang.id);
      } catch (e) {
        tampilkanPesan(e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Inventaris Barang',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF173B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: sedangMemuat ? null : ambilDataBarang,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: sedangMemuat && daftarBarang.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : pesanError != null && daftarBarang.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Gagal memuat data',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          pesanError!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: ambilDataBarang,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : daftarBarang.isEmpty
                  ? const Center(
                      child: Text('Belum ada data barang'),
                    )
                  : RefreshIndicator(
                      onRefresh: ambilDataBarang,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: daftarBarang.length,
                        itemBuilder: (context, index) {
                          final barang = daftarBarang[index];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          barang.nama,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text('Kode: ${barang.kode}'),
                                        Text('Stok: ${barang.stok}'),
                                        Text('ID: ${barang.id}'),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      tampilkanForm(barang: barang);
                                    },
                                    icon: const Icon(Icons.edit),
                                    tooltip: 'Ubah',
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      konfirmasiHapus(barang);
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    tooltip: 'Hapus',
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => tampilkanForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Barang'),
      ),
    );
  }
}
