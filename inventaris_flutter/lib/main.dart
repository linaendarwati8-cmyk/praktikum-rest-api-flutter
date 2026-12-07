
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const InventarisApp());
}

// Alamat REST API
const String apiUrl = 'http://127.0.0.1:8080/barang.php';
const String mahasiswaApiUrl =
    'http://127.0.0.1:8080/mahasiswa.php';

class InventarisApp extends StatelessWidget {
  const InventarisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Inventaris dan Mahasiswa',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF173B70),
        ),
        useMaterial3: true,
      ),
      home: const MenuPage(),
    );
  }
}

// =====================================================
// MENU NAVIGASI
// =====================================================

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  int halamanAktif = 0;

  final List<Widget> halaman = const [
    BarangPage(),
    MahasiswaPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: halamanAktif,
        children: halaman,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: halamanAktif,
        onDestinationSelected: (index) {
          setState(() {
            halamanAktif = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Barang',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Mahasiswa',
          ),
        ],
      ),
    );
  }
}

// =====================================================
// MODEL BARANG
// =====================================================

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

// =====================================================
// HALAMAN BARANG
// =====================================================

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

  // GET BARANG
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
        final hasil = jsonDecode(response.body);

        if (hasil is! List) {
          throw Exception('Format data barang tidak valid.');
        }

        setState(() {
          daftarBarang = hasil
              .map<Barang>((item) => Barang.fromJson(item))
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

  // POST BARANG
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

  // PUT BARANG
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

  // DELETE BARANG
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

  // FORM BARANG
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
                              await tambahBarang(kode, nama, stok);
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

  // KONFIRMASI HAPUS BARANG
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

// =====================================================
// MODEL MAHASISWA
// =====================================================

class Mahasiswa {
  final int id;
  final String nim;
  final String nama;
  final String prodi;
  final int semester;
  final String fakultas;

  Mahasiswa({
    required this.id,
    required this.nim,
    required this.nama,
    required this.prodi,
    required this.semester,
    required this.fakultas,
  });

  factory Mahasiswa.fromJson(Map<String, dynamic> json) {
    return Mahasiswa(
      id: int.parse(json['id'].toString()),
      nim: json['nim'].toString(),
      nama: json['nama'].toString(),
      prodi: json['prodi'].toString(),
      semester: int.parse(json['semester'].toString()),
      fakultas: json['fakultas'].toString(),
    );
  }
}

// =====================================================
// HALAMAN MAHASISWA
// =====================================================

class MahasiswaPage extends StatefulWidget {
  const MahasiswaPage({super.key});

  @override
  State<MahasiswaPage> createState() => _MahasiswaPageState();
}

class _MahasiswaPageState extends State<MahasiswaPage> {
  List<Mahasiswa> daftarMahasiswa = [];
  bool sedangMemuat = false;
  String? pesanError;

  @override
  void initState() {
    super.initState();
    ambilDataMahasiswa();
  }

  // GET MAHASISWA
  Future<void> ambilDataMahasiswa() async {
    setState(() {
      sedangMemuat = true;
      pesanError = null;
    });

    try {
      final response = await http.get(
        Uri.parse(mahasiswaApiUrl),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final hasil = jsonDecode(response.body);

        if (hasil is! List) {
          throw Exception('Format data mahasiswa tidak valid.');
        }

        setState(() {
          daftarMahasiswa = hasil
              .map<Mahasiswa>(
                (item) => Mahasiswa.fromJson(item),
              )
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

  // POST MAHASISWA
  Future<void> tambahMahasiswa(
    String nim,
    String nama,
    String prodi,
    int semester,
    String fakultas,
  ) async {
    final response = await http.post(
      Uri.parse(mahasiswaApiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nim': nim,
        'nama': nama,
        'prodi': prodi,
        'semester': semester,
        'fakultas': fakultas,
      }),
    );

    if (response.statusCode == 201) {
      await ambilDataMahasiswa();
      tampilkanPesan('Mahasiswa berhasil ditambahkan');
    } else {
      throw Exception(
        'Gagal menambahkan mahasiswa: ${response.body}',
      );
    }
  }

  // PUT MAHASISWA
  Future<void> ubahMahasiswa(
    int id,
    String nim,
    String nama,
    String prodi,
    int semester,
    String fakultas,
  ) async {
    final response = await http.put(
      Uri.parse(mahasiswaApiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id': id,
        'nim': nim,
        'nama': nama,
        'prodi': prodi,
        'semester': semester,
        'fakultas': fakultas,
      }),
    );

    if (response.statusCode == 200) {
      await ambilDataMahasiswa();
      tampilkanPesan('Mahasiswa berhasil diubah');
    } else {
      throw Exception(
        'Gagal mengubah mahasiswa: ${response.body}',
      );
    }
  }

  // DELETE MAHASISWA
  Future<void> hapusMahasiswa(int id) async {
    final response = await http.delete(
      Uri.parse(mahasiswaApiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'id': id}),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 204) {
      await ambilDataMahasiswa();
      tampilkanPesan('Mahasiswa berhasil dihapus');
    } else {
      throw Exception(
        'Gagal menghapus mahasiswa: ${response.body}',
      );
    }
  }

  void tampilkanPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  // FORM MAHASISWA
  Future<void> tampilkanForm({Mahasiswa? mahasiswa}) async {
    final formKey = GlobalKey<FormState>();

    final nimController = TextEditingController(
      text: mahasiswa?.nim ?? '',
    );
    final namaController = TextEditingController(
      text: mahasiswa?.nama ?? '',
    );
    final prodiController = TextEditingController(
      text: mahasiswa?.prodi ?? 'Informatika',
    );
    final semesterController = TextEditingController(
      text: mahasiswa?.semester.toString() ?? '5',
    );
    final fakultasController = TextEditingController(
      text: mahasiswa?.fakultas ??
          'Fakultas Sains dan Teknologi',
    );

    final bool modeEdit = mahasiswa != null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool sedangMenyimpan = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                modeEdit ? 'Ubah Mahasiswa' : 'Tambah Mahasiswa',
              ),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        fieldMahasiswa(
                          nimController,
                          'NIM',
                          wajib: true,
                        ),
                        fieldMahasiswa(
                          namaController,
                          'Nama Mahasiswa',
                          wajib: true,
                        ),
                        fieldMahasiswa(
                          prodiController,
                          'Program Studi',
                          wajib: true,
                        ),
                        fieldMahasiswa(
                          semesterController,
                          'Semester',
                          angka: true,
                          wajib: true,
                        ),
                        fieldMahasiswa(
                          fakultasController,
                          'Fakultas',
                          wajib: true,
                        ),
                      ],
                    ),
                  ),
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
                            final nim = nimController.text.trim();
                            final nama = namaController.text.trim();
                            final prodi = prodiController.text.trim();
                            final semester = int.parse(
                              semesterController.text.trim(),
                            );
                            final fakultas =
                                fakultasController.text.trim();

                            if (modeEdit) {
                              await ubahMahasiswa(
                                mahasiswa.id,
                                nim,
                                nama,
                                prodi,
                                semester,
                                fakultas,
                              );
                            } else {
                              await tambahMahasiswa(
                                nim,
                                nama,
                                prodi,
                                semester,
                                fakultas,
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

    nimController.dispose();
    namaController.dispose();
    prodiController.dispose();
    semesterController.dispose();
    fakultasController.dispose();
  }

  Widget fieldMahasiswa(
    TextEditingController controller,
    String label, {
    bool angka = false,
    bool wajib = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType:
            angka ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (wajib &&
              (value == null || value.trim().isEmpty)) {
            return '$label harus diisi';
          }

          if (angka &&
              value != null &&
              int.tryParse(value.trim()) == null) {
            return '$label harus berupa angka';
          }

          if (label == 'Semester' &&
              value != null &&
              int.tryParse(value.trim()) != null &&
              int.parse(value.trim()) < 1) {
            return 'Semester minimal 1';
          }

          return null;
        },
      ),
    );
  }

  // KONFIRMASI HAPUS MAHASISWA
  Future<void> konfirmasiHapus(Mahasiswa mahasiswa) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Mahasiswa'),
        content: Text(
          'Apakah kamu yakin ingin menghapus ${mahasiswa.nama}?',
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
        await hapusMahasiswa(mahasiswa.id);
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
          'Data Mahasiswa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF173B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed:
                sedangMemuat ? null : ambilDataMahasiswa,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: sedangMemuat && daftarMahasiswa.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : pesanError != null && daftarMahasiswa.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Gagal memuat data mahasiswa',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          pesanError!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: ambilDataMahasiswa,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : daftarMahasiswa.isEmpty
                  ? const Center(
                      child: Text('Belum ada data mahasiswa'),
                    )
                  : RefreshIndicator(
                      onRefresh: ambilDataMahasiswa,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: daftarMahasiswa.length,
                        itemBuilder: (context, index) {
                          final mahasiswa = daftarMahasiswa[index];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          mahasiswa.nama,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text('NIM: ${mahasiswa.nim}'),
                                        Text('Prodi: ${mahasiswa.prodi}'),
                                        Text(
                                          'Semester: ${mahasiswa.semester}',
                                        ),
                                        Text(
                                          'Fakultas: ${mahasiswa.fakultas}',
                                        ),
                                        Text('ID: ${mahasiswa.id}'),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    children: [
                                      IconButton(
                                        onPressed: () {
                                          tampilkanForm(
                                            mahasiswa: mahasiswa,
                                          );
                                        },
                                        icon: const Icon(Icons.edit),
                                        tooltip: 'Ubah',
                                      ),
                                      IconButton(
                                        onPressed: () {
                                          konfirmasiHapus(mahasiswa);
                                        },
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                        ),
                                        tooltip: 'Hapus',
                                      ),
                                    ],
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
        label: const Text('Tambah Mahasiswa'),
      ),
    );
  }
}
