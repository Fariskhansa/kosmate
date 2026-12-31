import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';
import 'complaints_page.dart';
import 'login_page.dart';
import 'owner_bills_page.dart';
import 'property_detail_page.dart';
import 'room_form_dialog.dart';
import 'room_detail_page.dart';
import 'tenant_bills_page.dart';
import '../widgets/tenant_residence_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.user});

  final Map<String, dynamic> user;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final bool _isOwner = widget.user['role'] == 'pemilik';
  int _selectedIndex = 0;
  bool _isLoading = true;
  String? _loadError;
  List<Map<String, dynamic>> _properties = [];
  List<Map<String, dynamic>> _rooms = [];
  String? _selectedPropertyId;

  @override
  void initState() {
    super.initState();
    if (_isOwner) _loadOwnerData();
  }

  Future<void> _loadOwnerData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final token = await AuthService.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Sesi login berakhir. Silakan masuk kembali.');
      }

      final response = await ApiService.get('/properties/', token: token);
      final properties = _readRecords(response, 'data');
      final previousSelection = _selectedPropertyId;
      final selected = properties.cast<Map<String, dynamic>?>().firstWhere(
        (property) => property?['id']?.toString() == previousSelection,
        orElse: () => properties.isEmpty ? null : properties.first,
      );

      List<Map<String, dynamic>> rooms = [];
      final propertyId = selected?['id']?.toString();
      if (propertyId != null) {
        final roomsResponse = await ApiService.get(
          '/rooms/property/$propertyId',
          token: token,
        );
        rooms = _readRecords(roomsResponse, 'data');
      }

      if (!mounted) return;
      setState(() {
        _properties = properties;
        _selectedPropertyId = propertyId;
        _rooms = rooms;
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _loadError = error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectProperty(String? propertyId) async {
    if (propertyId == null || propertyId == _selectedPropertyId) return;

    setState(() {
      _selectedPropertyId = propertyId;
      _isLoading = true;
      _loadError = null;
    });
    try {
      final token = await AuthService.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Sesi login berakhir. Silakan masuk kembali.');
      }
      final response = await ApiService.get(
        '/rooms/property/$propertyId',
        token: token,
      );
      final rooms = _readRecords(response, 'data');
      if (!mounted) return;
      setState(() => _rooms = rooms);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _loadError = error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _createProperty() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _CreatePropertyDialog(
        onSubmit: (name, address, description) async {
          final token = await AuthService.getToken();
          if (token == null || token.isEmpty) {
            throw Exception('Sesi login berakhir. Silakan masuk kembali.');
          }
          await ApiService.post(
            '/properties/',
            token: token,
            body: {
              'name': name,
              'address': address,
              'description': description,
            },
          );
        },
      ),
    );
    if (created == true && mounted) await _loadOwnerData();
  }

  Future<void> _showRoomDetail(String id) async {
    final updated = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => RoomDetailPage(roomId: id)));

    if (updated == true && mounted) {
      await _loadOwnerData();
    }
  }

  Future<void> _createRoom() async {
    final propertyId = _selectedPropertyId;

    if (propertyId == null) return;

    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RoomFormDialog(
        onSubmit: (body) async {
          final token = await AuthService.getToken();

          if (token == null || token.isEmpty) {
            throw Exception('Sesi login berakhir');
          }

          await ApiService.post(
            '/rooms/property/$propertyId',
            token: token,
            body: body,
          );
        },
      ),
    );

    if (created == true && mounted) {
      await _loadOwnerData();
    }
  }

  Future<void> _showPropertyDetail(String id) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PropertyDetailPage(propertyId: id)),
    );

    if (updated == true && mounted) {
      await _loadOwnerData();
    }
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  void _showOwnerBills() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const OwnerBillsPage()),
    );
  }

  List<Map<String, dynamic>> _readRecords(
    Map<String, dynamic> response,
    String key,
  ) {
    final data = response[key];
    if (data is! List) {
      throw Exception('Format data dari server tidak valid');
    }
    return data
        .whereType<Map>()
        .map((record) => Map<String, dynamic>.from(record))
        .toList();
  }

  Map<String, dynamic>? get _selectedProperty {
    for (final property in _properties) {
      if (property['id']?.toString() == _selectedPropertyId) return property;
    }
    return null;
  }

  List<NavigationDestination> get _destinations => _isOwner
      ? const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.apartment_rounded),
            label: 'Properti',
          ),
          NavigationDestination(
            icon: Icon(Icons.door_front_door_outlined),
            label: 'Kamar',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Aktivitas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profil',
          ),
        ]
      : const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Tagihan',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            label: 'Keluhan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profil',
          ),
        ];

  @override
  Widget build(BuildContext context) {
    final name = widget.user['name']?.toString().trim();
    return Scaffold(
      appBar: AppBar(
        title: const BrandMark(size: 34),
        actions: [
          if (_isOwner)
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _isLoading ? null : _loadOwnerData,
              icon: const Icon(Icons.refresh_rounded),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
              child: Text(
                name == null || name.isEmpty
                    ? 'K'
                    : name.characters.first.toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isOwner && _isLoading
          ? const Center(child: CircularProgressIndicator())
          // Aktivitas dan Profil tidak bergantung pada data properti.
          : _isOwner && _loadError != null && _selectedIndex < 3
          ? _LoadErrorView(message: _loadError!, onRetry: _loadOwnerData)
          : _buildSelectedPage(name ?? 'Pengguna'),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: _destinations,
      ),
    );
  }

  Widget _buildSelectedPage(String name) {
    if (_isOwner) {
      switch (_selectedIndex) {
        case 0:
          return _OwnerDashboard(
            name: name,
            property: _selectedProperty,
            properties: _properties,
            rooms: _rooms,
            onSelectProperty: _selectProperty,
            onCreateProperty: _createProperty,
            onShowRooms: () => setState(() => _selectedIndex = 2),
            onShowBills: _showOwnerBills,
          );
        case 1:
          return _PropertyListPage(
            properties: _properties,
            selectedPropertyId: _selectedPropertyId,
            onSelectProperty: (id) async {
              await _selectProperty(id);
              if (mounted) setState(() => _selectedIndex = 0);
            },
            onCreateProperty: _createProperty,
            onShowDetail: _showPropertyDetail,
          );
        case 2:
          return _RoomListPage(
            property: _selectedProperty,
            rooms: _rooms,
            onShowProperties: () => setState(() => _selectedIndex = 1),
            onCreateRoom: _createRoom,
            onShowDetail: _showRoomDetail,
          );
        case 3:
          return const ComplaintsPage(isOwner: true);
        default:
          return _ProfilePage(user: widget.user, onLogout: _logout);
      }
    }

    switch (_selectedIndex) {
      case 0:
        return _TenantDashboard(
          name: name,
          onShowBills: () => setState(() => _selectedIndex = 1),
          onShowComplaints: () => setState(() => _selectedIndex = 2),
        );
      case 1:
        return const TenantBillsPage();
      case 2:
        return const ComplaintsPage(isOwner: false);
      default:
        return _ProfilePage(user: widget.user, onLogout: _logout);
    }
  }
}

class _OwnerDashboard extends StatelessWidget {
  const _OwnerDashboard({
    required this.name,
    required this.property,
    required this.properties,
    required this.rooms,
    required this.onSelectProperty,
    required this.onCreateProperty,
    required this.onShowRooms,
    required this.onShowBills,
  });

  final String name;
  final Map<String, dynamic>? property;
  final List<Map<String, dynamic>> properties;
  final List<Map<String, dynamic>> rooms;
  final ValueChanged<String?> onSelectProperty;
  final VoidCallback onCreateProperty;
  final VoidCallback onShowRooms;
  final VoidCallback onShowBills;

  @override
  Widget build(BuildContext context) {
    final available = rooms
        .where((room) => room['status'] == 'tersedia')
        .length;
    final occupied = rooms.where((room) => room['status'] == 'terisi').length;
    final maintenance = rooms
        .where((room) => room['status'] == 'perbaikan')
        .length;
    return _PageScroll(
      children: [
        Text(
          'Halo, $name 👋',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Ringkasan pengelolaan kosmu hari ini.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 22),
        if (properties.isEmpty)
          EmptyStateCard(
            icon: Icons.apartment_rounded,
            title: 'Mulai dari properti pertamamu',
            message: 'Tambahkan properti kos untuk melihat ringkasan kamar dan mengelolanya di satu tempat.',
            actionLabel: 'Tambah properti',
            onAction: onCreateProperty,
          )
        else ...[
          _PropertySelector(
            properties: properties,
            selectedId: property?['id']?.toString(),
            onChanged: onSelectProperty,
          ),
          const SizedBox(height: 18),
          const SectionHeading(title: 'Ringkasan kamar'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.28,
            children: [
              StatCard(
                label: 'Total kamar',
                value: '${rooms.length}',
                icon: Icons.door_front_door_outlined,
                tint: AppTheme.primary,
              ),
              StatCard(
                label: 'Kamar tersedia',
                value: '$available',
                icon: Icons.check_circle_outline_rounded,
                tint: const Color(0xFF3A9A75),
              ),
              StatCard(
                label: 'Kamar terisi',
                value: '$occupied',
                icon: Icons.person_outline_rounded,
                tint: const Color(0xFF5779C7),
              ),
              StatCard(
                label: 'Perbaikan',
                value: '$maintenance',
                icon: Icons.handyman_outlined,
                tint: const Color(0xFFD59034),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SectionHeading(
            title: 'Kamar di ${property?['name'] ?? 'properti ini'}',
            actionLabel: 'Lihat semua',
            onAction: onShowRooms,
          ),
          if (rooms.isEmpty)
            const EmptyStateCard(
              icon: Icons.door_front_door_outlined,
              title: 'Belum ada kamar',
              message:
                  'Kamar akan tampil di sini setelah ditambahkan ke properti.',
            )
          else
            ...rooms.take(3).map((room) => _RoomTile(room: room)),
        ],
        const SizedBox(height: 22),
        const SectionHeading(title: 'Akses cepat'),
        _QuickActionTile(
          icon: Icons.receipt_long_outlined,
          title: 'Tagihan & Pembayaran',
          subtitle: 'Kelola tagihan dan konfirmasi pembayaran penghuni',
          onTap: onShowBills,
        ),
      ],
    );
  }
}

class _PropertySelector extends StatelessWidget {
  const _PropertySelector({
    required this.properties,
    required this.selectedId,
    required this.onChanged,
  });

  final List<Map<String, dynamic>> properties;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'PROPERTI AKTIF',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            DropdownButtonFormField<String>(
              initialValue: selectedId,
              isExpanded: true,
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
              items: properties
                  .map(
                    (property) => DropdownMenuItem<String>(
                      value: property['id']?.toString(),
                      child: Text(
                        property['name']?.toString() ?? 'Properti',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
            if ((properties
                        .where((item) => item['id']?.toString() == selectedId)
                        .firstOrNull?['address']
                        ?.toString() ??
                    '')
                .isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: AppTheme.textSecondary,
                      size: 16,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        properties
                                .where(
                                  (item) =>
                                      item['id']?.toString() == selectedId,
                                )
                                .firstOrNull?['address']
                                ?.toString() ??
                            '',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PropertyListPage extends StatelessWidget {
  const _PropertyListPage({
    required this.properties,
    required this.selectedPropertyId,
    required this.onSelectProperty,
    required this.onCreateProperty,
    required this.onShowDetail,
  });

  final List<Map<String, dynamic>> properties;
  final String? selectedPropertyId;
  final ValueChanged<String> onSelectProperty;
  final VoidCallback onCreateProperty;
  final ValueChanged<String> onShowDetail;

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      children: [
        const _PageTitle(
          title: 'Properti saya',
          subtitle: 'Semua properti yang terhubung ke akunmu.',
        ),
        const SizedBox(height: 20),
        if (properties.isEmpty)
          EmptyStateCard(
            icon: Icons.apartment_rounded,
            title: 'Belum ada properti',
            message: 'Tambahkan properti kos untuk mulai mengatur kamar dan penghuni.',
            actionLabel: 'Tambah properti',
            onAction: onCreateProperty,
          )
        else
          ...properties.map((property) {
            final id = property['id']?.toString() ?? '';
            final isSelected = id == selectedPropertyId;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: id.isEmpty ? null : () => onSelectProperty(id),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        height: 48,
                        width: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              property['name']?.toString() ?? 'Properti',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              property['address']?.toString() ??
                                  'Alamat belum diisi',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.primary,
                        ),

                      IconButton(
                        tooltip: 'Detail properti',
                        icon: const Icon(Icons.info_outline),
                        onPressed: id.isEmpty ? null : () => onShowDetail(id),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        if (properties.isNotEmpty) ...[
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: onCreateProperty,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah properti'),
          ),
        ],
      ],
    );
  }
}

class _RoomListPage extends StatelessWidget {
  const _RoomListPage({
    required this.property,
    required this.rooms,
    required this.onShowProperties,
    required this.onCreateRoom,
    required this.onShowDetail,
  });

  final Map<String, dynamic>? property;
  final List<Map<String, dynamic>> rooms;
  final VoidCallback onShowProperties;
  final VoidCallback onCreateRoom;
  final ValueChanged<String> onShowDetail;

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      children: [
        _PageTitle(
          title: 'Daftar kamar',
          subtitle: property == null
              ? 'Pilih properti untuk melihat daftar kamar.'
              : 'Kamar di ${property?['name'] ?? 'properti aktif'}.',
        ),
        const SizedBox(height: 20),
        if (property != null) ...[
          FilledButton.icon(
            onPressed: onCreateRoom,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah Kamar'),
          ),
          const SizedBox(height: 20),
        ],
        if (property == null)
          EmptyStateCard(
            icon: Icons.apartment_rounded,
            title: 'Pilih properti terlebih dahulu',
            message: 'Daftar kamar akan ditampilkan sesuai properti yang kamu pilih.',
            actionLabel: 'Lihat properti',
            onAction: onShowProperties,
          )
        else if (rooms.isEmpty)
          const EmptyStateCard(
            icon: Icons.door_front_door_outlined,
            title: 'Belum ada kamar',
            message: 'Properti ini belum memiliki data kamar. Pengelolaan kamar dapat ditambahkan melalui modul kamar.',
          )
        else
          ...rooms.map((room) {
            final id = room['id']?.toString() ?? '';

            return InkWell(
              onTap: id.isEmpty ? null : () => onShowDetail(id),
              child: _RoomTile(room: room),
            );
          }),
      ],
    );
  }
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({required this.room});

  final Map<String, dynamic> room;

  @override
  Widget build(BuildContext context) {
    final status = room['status']?.toString() ?? 'status tidak diketahui';
    final statusColor = switch (status) {
      'tersedia' => const Color(0xFF348B69),
      'terisi' => const Color(0xFF5779C7),
      'perbaikan' => const Color(0xFFD59034),
      _ => AppTheme.textSecondary,
    };
    final price = num.tryParse(room['price']?.toString() ?? '');
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.door_front_door_outlined,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room['room_name']?.toString() ?? 'Kamar',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    room['room_type']?.toString().isNotEmpty == true
                        ? room['room_type'].toString()
                        : price == null
                        ? 'Harga belum tersedia'
                        : 'Rp ${_formatNumber(price)} / bulan',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _statusLabel(status),
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TenantDashboard extends StatelessWidget {
  const _TenantDashboard({
    required this.name,
    required this.onShowBills,
    required this.onShowComplaints,
  });

  final String name;
  final VoidCallback onShowBills;
  final VoidCallback onShowComplaints;

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      children: [
        Text(
          'Hai, $name 👋',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Semua informasi kosmu, lebih mudah dijangkau.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 20),

        const TenantResidenceCard(),

        const SizedBox(height: 22),
        const SectionHeading(title: 'Akses cepat'),

        _QuickActionTile(
          icon: Icons.receipt_long_outlined,
          title: 'Tagihan',
          subtitle: 'Lihat tagihan dan status pembayaran',
          onTap: onShowBills,
        ),

        _QuickActionTile(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Keluhan',
          subtitle: 'Pantau laporan dan tindak lanjut',
          onTap: onShowComplaints,
        ),
      ],
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({required this.user, required this.onLogout});

  final Map<String, dynamic> user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final name = user['name']?.toString() ?? 'Pengguna';
    return _PageScroll(
      children: [
        const _PageTitle(
          title: 'Profil',
          subtitle: 'Informasi akun KosMate kamu.',
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                  child: Text(
                    name.isEmpty ? 'K' : name.characters.first.toUpperCase(),
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user['email']?.toString() ?? '',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.badge_outlined, color: AppTheme.primary),
            title: const Text('Jenis akun'),
            subtitle: Text(
              user['role'] == 'pemilik' ? 'Pemilik kos' : 'Penghuni',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.notifications_outlined,
              color: AppTheme.primary,
            ),
            title: const Text('Notifikasi pengingat'),
            subtitle: const Text('Kirim notifikasi uji ke perangkat'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final sent = await NotificationService.showBillReminder(
                id: 0,
                title: 'Pengingat KosMate',
                body:
                    'Notifikasi pengingat lokal KosMate aktif di perangkat ini.',
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    sent
                        ? 'Notifikasi uji dikirim'
                        : 'Izin notifikasi ditolak atau perangkat tidak mendukung notifikasi lokal.',
                  ),
                  backgroundColor: sent ? null : AppTheme.error,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Keluar dari akun'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.error,
            side: BorderSide(color: AppTheme.error.withValues(alpha: 0.45)),
            minimumSize: const Size.fromHeight(50),
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
        leading: Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 21),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _PageTitle extends StatelessWidget {
  const _PageTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _PageScroll extends StatelessWidget {
  const _PageScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: EmptyStateCard(
            icon: Icons.cloud_off_rounded,
            title: 'Data belum dapat dimuat',
            message: message,
            actionLabel: 'Coba lagi',
            onAction: onRetry,
          ),
        ),
      ),
    );
  }
}

class _CreatePropertyDialog extends StatefulWidget {
  const _CreatePropertyDialog({required this.onSubmit});

  final Future<void> Function(String name, String address, String description)
  onSubmit;

  @override
  State<_CreatePropertyDialog> createState() => _CreatePropertyDialogState();
}

class _CreatePropertyDialogState extends State<_CreatePropertyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isSaving = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await widget.onSubmit(
        _nameController.text.trim(),
        _addressController.text.trim(),
        _descriptionController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah properti'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama properti'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama properti wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Alamat'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Alamat wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

String _statusLabel(String status) => switch (status) {
  'tersedia' => 'Tersedia',
  'terisi' => 'Terisi',
  'perbaikan' => 'Perbaikan',
  _ => status,
};

String _formatNumber(num value) {
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write('.');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}
