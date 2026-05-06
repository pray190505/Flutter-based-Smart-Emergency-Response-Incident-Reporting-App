/// ============================================================
/// Smart Emergency Response & Incident Reporting App
/// Single-file Flutter app – runs on DartPad / any Flutter runner
/// Author : Generated for College Project
/// ============================================================
///
/// NOTE: This is the SINGLE-FILE version for online runners.
/// The full modular project is in the lib/ folder alongside this file.
///
/// Dependencies needed in pubspec.yaml:
///   provider: ^6.1.1
///   uuid: ^4.3.3
///   intl: ^0.19.0
///
/// For a real device build, also add:
///   hive: ^2.2.3
///   hive_flutter: ^1.1.0
/// ============================================================

import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:convert';
import 'package:provider/provider.dart'; // Added this import for ChangeNotifierProvider

// --------------- ENTRY POINT ---------------
void main() {
  runApp(const EmergencyApp());
}

// =========================================================
// 1. MODELS
// =========================================================

enum IncidentCategory { medical, fire, security, accident, other }

enum IncidentPriority { low, medium, high, critical }

enum IncidentStatus { reported, inProgress, resolved }

class Incident {
  final String id;
  String title;
  String description;
  IncidentCategory category;
  IncidentPriority priority;
  IncidentStatus status;
  String location;
  DateTime reportedAt;
  String? assignedResponder;
  bool pendingSync;

  Incident({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.location,
    required this.reportedAt,
    this.status = IncidentStatus.reported,
    this.assignedResponder,
    this.pendingSync = true,
  });

  // Priority sort weight: higher = more urgent
  int get priorityWeight {
    switch (priority) {
      case IncidentPriority.critical:
        return 4;
      case IncidentPriority.high:
        return 3;
      case IncidentPriority.medium:
        return 2;
      case IncidentPriority.low:
        return 1;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.index,
        'priority': priority.index,
        'status': status.index,
        'location': location,
        'reportedAt': reportedAt.toIso8601String(),
        'assignedResponder': assignedResponder,
        'pendingSync': pendingSync,
      };

  factory Incident.fromJson(Map<String, dynamic> json) => Incident(
        id: json['id'],
        title: json['title'],
        description: json['description'],
        category: IncidentCategory.values[json['category']],
        priority: IncidentPriority.values[json['priority']],
        location: json['location'],
        reportedAt: DateTime.parse(json['reportedAt']),
        status: IncidentStatus.values[json['status']],
        assignedResponder: json['assignedResponder'],
        pendingSync: json['pendingSync'] ?? true,
      );
}

// =========================================================
// 2. UTILS
// =========================================================

class AppColors {
  static const Color background = Color(0xFF0D1117);
  static const Color surface = Color(0xFF161B22);
  static const Color surfaceLight = Color(0xFF21262D);
  static const Color accent = Color(0xFF58A6FF);
  static const Color accentGreen = Color(0xFF3FB950);
  static const Color textPrimary = Color(0xFFE6EDF3);
  static const Color textSecondary = Color(0xFF8B949E);
  static const Color border = Color(0xFF30363D);

  static const Color critical = Color(0xFFFF4444);
  static const Color high = Color(0xFFFF8800);
  static const Color medium = Color(0xFFFFCC00);
  static const Color low = Color(0xFF44BB44);

  static Color priorityColor(IncidentPriority p) {
    switch (p) {
      case IncidentPriority.critical:
        return critical;
      case IncidentPriority.high:
        return high;
      case IncidentPriority.medium:
        return medium;
      case IncidentPriority.low:
        return low;
    }
  }

  static Color statusColor(IncidentStatus s) {
    switch (s) {
      case IncidentStatus.reported:
        return accent;
      case IncidentStatus.inProgress:
        return high;
      case IncidentStatus.resolved:
        return accentGreen;
    }
  }
}

String categoryLabel(IncidentCategory c) {
  switch (c) {
    case IncidentCategory.medical:
      return 'Medical';
    case IncidentCategory.fire:
      return 'Fire';
    case IncidentCategory.security:
      return 'Security';
    case IncidentCategory.accident:
      return 'Accident';
    case IncidentCategory.other:
      return 'Other';
  }
}

IconData categoryIcon(IncidentCategory c) {
  switch (c) {
    case IncidentCategory.medical:
      return Icons.medical_services;
    case IncidentCategory.fire:
      return Icons.local_fire_department;
    case IncidentCategory.security:
      return Icons.security;
    case IncidentCategory.accident:
      return Icons.car_crash;
    case IncidentCategory.other:
      return Icons.warning_amber;
  }
}

String priorityLabel(IncidentPriority p) {
  switch (p) {
    case IncidentPriority.critical:
      return 'Critical';
    case IncidentPriority.high:
      return 'High';
    case IncidentPriority.medium:
      return 'Medium';
    case IncidentPriority.low:
      return 'Low';
  }
}

String statusLabel(IncidentStatus s) {
  switch (s) {
    case IncidentStatus.reported:
      return 'Reported';
    case IncidentStatus.inProgress:
      return 'In Progress';
    case IncidentStatus.resolved:
      return 'Resolved';
  }
}

String generateIncidentId() {
  final rand = Random();
  final ts = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
  final suffix = String.fromCharCodes(
    List.generate(4, (_) => rand.nextInt(26) + 65),
  );
  return 'INC-$ts-$suffix';
}

String formatDateTime(DateTime dt) {
  final months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '${months[dt.month - 1]} ${dt.day}, ${dt.year}  $h:$m';
}

// =========================================================
// 3. LOCAL STORAGE SERVICE (In-memory for DartPad)
// =========================================================

/// In a real app, replace this with Hive or SQLite.
/// This service is "sync-ready" – just swap _store with real DB calls.
class LocalStorageService {
  static final LocalStorageService _instance = LocalStorageService._();
  factory LocalStorageService() => _instance;
  LocalStorageService._();

  final List<Incident> _store = [];

  Future<List<Incident>> loadIncidents() async {
    return List.from(_store);
  }

  Future<void> saveIncident(Incident incident) async {
    final idx = _store.indexWhere((i) => i.id == incident.id);
    if (idx >= 0) {
      _store[idx] = incident;
    } else {
      _store.add(incident);
    }
  }

  Future<void> deleteIncident(String id) async {
    _store.removeWhere((i) => i.id == id);
  }

  // Simulates marking all as synced after backend call
  Future<void> markAllSynced() async {
    for (final i in _store) {
      i.pendingSync = false;
    }
  }
}

// =========================================================
// 4. SYNC SERVICE (Ready for Firebase / REST)
// =========================================================

class SyncService {
  final LocalStorageService _local;
  SyncService(this._local);

  /// Call this when internet is available.
  /// Replace the body with real API/Firebase calls.
  Future<bool> syncPendingIncidents(List<Incident> incidents) async {
    try {
      // TODO: POST /api/incidents for each pendingSync==true item
      // final pending = incidents.where((i) => i.pendingSync).toList();
      // await Future.forEach(pending, (i) => apiClient.post('/incidents', i.toJson()));
      await Future.delayed(const Duration(milliseconds: 500)); // simulate
      await _local.markAllSynced();
      return true;
    } catch (_) {
      return false;
    }
  }
}

// =========================================================
// 5. PROVIDER (State Management)
// =========================================================

class IncidentProvider extends ChangeNotifier {
  final LocalStorageService _storage = LocalStorageService();
  final SyncService _sync = SyncService(LocalStorageService());

  List<Incident> _incidents = [];
  bool _isLoading = false;
  String _searchQuery = '';
  IncidentStatus? _filterStatus;
  IncidentPriority? _filterPriority;
  IncidentCategory? _filterCategory;

  List<Incident> get incidents => _sorted(_filtered(_incidents));
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  IncidentStatus? get filterStatus => _filterStatus;
  IncidentPriority? get filterPriority => _filterPriority;
  IncidentCategory? get filterCategory => _filterCategory;

  int get totalIncidents => _incidents.length;
  int get activeIncidents =>
      _incidents.where((i) => i.status != IncidentStatus.resolved).length;
  int get resolvedIncidents =>
      _incidents.where((i) => i.status == IncidentStatus.resolved).length;
  int get pendingSyncCount =>
      _incidents.where((i) => i.pendingSync).length;

  Map<IncidentPriority, int> get priorityDistribution => {
        for (final p in IncidentPriority.values)
          p: _incidents.where((i) => i.priority == p).length
      };

  Future<void> loadIncidents() async {
    _isLoading = true;
    notifyListeners();
    _incidents = await _storage.loadIncidents();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addIncident(Incident incident) async {
    await _storage.saveIncident(incident);
    _incidents.add(incident);
    notifyListeners();
  }

  Future<void> updateIncident(Incident incident) async {
    await _storage.saveIncident(incident);
    final idx = _incidents.indexWhere((i) => i.id == incident.id);
    if (idx >= 0) _incidents[idx] = incident;
    notifyListeners();
  }

  Future<void> deleteIncident(String id) async {
    await _storage.deleteIncident(id);
    _incidents.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  Future<bool> syncAll() async {
    final result = await _sync.syncPendingIncidents(_incidents);
    notifyListeners();
    return result;
  }

  void setSearch(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setFilterStatus(IncidentStatus? s) {
    _filterStatus = s;
    notifyListeners();
  }

  void setFilterPriority(IncidentPriority? p) {
    _filterPriority = p;
    notifyListeners();
  }

  void setFilterCategory(IncidentCategory? c) {
    _filterCategory = c;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _filterStatus = null;
    _filterPriority = null;
    _filterCategory = null;
    notifyListeners();
  }

  List<Incident> _filtered(List<Incident> list) {
    return list.where((i) {
      final q = _searchQuery.toLowerCase();
      final matchSearch = q.isEmpty ||
          i.id.toLowerCase().contains(q) ||
          i.title.toLowerCase().contains(q) ||
          i.description.toLowerCase().contains(q);
      final matchStatus = _filterStatus == null || i.status == _filterStatus;
      final matchPriority =
          _filterPriority == null || i.priority == _filterPriority;
      final matchCat = _filterCategory == null || i.category == _filterCategory;
      return matchSearch && matchStatus && matchPriority && matchCat;
    }).toList();
  }

  List<Incident> _sorted(List<Incident> list) {
    final copy = List<Incident>.from(list);
    copy.sort((a, b) {
      final pw = b.priorityWeight.compareTo(a.priorityWeight);
      if (pw != 0) return pw;
      return b.reportedAt.compareTo(a.reportedAt);
    });
    return copy;
  }

  Incident? findById(String id) {
    try {
      return _incidents.firstWhere((i) => i.id == id);
    } catch (_) {
      return null;
    }
  }
}

// =========================================================
// 6. APP ROOT
// =========================================================

class EmergencyApp extends StatelessWidget {
  const EmergencyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => IncidentProvider()..loadIncidents(),
      child: MaterialApp(
        title: 'Smart Emergency Response',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.background,
          cardColor: AppColors.surface,
          colorScheme: const ColorScheme.dark(
            primary: AppColors.accent,
            surface: AppColors.surface,
            onSurface: AppColors.textPrimary,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            elevation: 0,
            centerTitle: true,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: AppColors.surfaceLight,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.accent, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.critical),
            ),
            labelStyle: const TextStyle(color: AppColors.textSecondary),
            hintStyle: const TextStyle(color: AppColors.textSecondary),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
              textStyle: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}

// =========================================================
// 7. SCREENS
// =========================================================

// ---- 7.1 SPLASH / HOME SCREEN ----
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _scale = Tween<double>(begin: 0.7, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _ctrl.forward();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.critical.withOpacity(0.15),
                    border: Border.all(
                        color: AppColors.critical.withOpacity(0.6), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.critical.withOpacity(0.3),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.emergency,
                      size: 56, color: AppColors.critical),
                ),
                const SizedBox(height: 28),
                const Text(
                  'SMART EMERGENCY',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Response & Incident Reporting',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 50),
                const SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.critical),
                    strokeWidth: 2.5,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Initializing system…',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---- 7.2 HOME SCREEN (Main Hub) ----
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emergency, color: AppColors.critical, size: 22),
            SizedBox(width: 8),
            Text('SMART EMERGENCY',
                style: TextStyle(
                    fontWeight: FontWeight.w900, letterSpacing: 1.5,
                    fontSize: 16)),
          ],
        ),
        actions: [
          Consumer<IncidentProvider>(
            builder: (_, p, __) => p.pendingSyncCount > 0
                ? Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Chip(
                      label: Text('${p.pendingSyncCount} Pending',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black)),
                      backgroundColor: AppColors.high,
                      padding: EdgeInsets.zero,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: Consumer<IncidentProvider>(
        builder: (ctx, provider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Stats row
                _StatsRow(provider: provider),
                const SizedBox(height: 20),
                // Quick action grid
                const Text('Quick Actions',
                    style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        letterSpacing: 1.5)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    _QuickActionCard(
                      icon: Icons.add_alert,
                      label: 'Report Incident',
                      color: AppColors.critical,
                      onTap: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => const ReportIncidentScreen()),
                      ),
                    ),
                    _QuickActionCard(
                      icon: Icons.list_alt,
                      label: 'Incident List',
                      color: AppColors.accent,
                      onTap: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => const IncidentListScreen()),
                      ),
                    ),
                    _QuickActionCard(
                      icon: Icons.admin_panel_settings,
                      label: 'Admin Dashboard',
                      color: AppColors.high,
                      onTap: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => const AdminDashboardScreen()),
                      ),
                    ),
                    _QuickActionCard(
                      icon: Icons.search,
                      label: 'Search & Filter',
                      color: AppColors.accentGreen,
                      onTap: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => const SearchFilterScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Recent critical incidents
                if (provider.incidents
                    .any((i) => i.priority == IncidentPriority.critical))
                  _CriticalAlert(incidents: provider.incidents
                      .where(
                          (i) => i.priority == IncidentPriority.critical)
                      .take(3)
                      .toList()),
                const SizedBox(height: 20),
                // Sync button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await provider.syncAll();
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? '✓ All incidents synced'
                                : '✗ Sync failed'),
                            backgroundColor:
                                ok ? AppColors.accentGreen : AppColors.critical,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.sync,
                        color: AppColors.accent),
                    label: Text(
                        'Sync ${provider.pendingSyncCount} Pending Reports',
                        style:
                            const TextStyle(color: AppColors.accent)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final IncidentProvider provider;
  const _StatsRow({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
            label: 'Total', value: provider.totalIncidents, color: AppColors.accent),
        const SizedBox(width: 10),
        _StatCard(
            label: 'Active', value: provider.activeIncidents, color: AppColors.high),
        const SizedBox(width: 10),
        _StatCard(
            label: 'Resolved',
            value: provider.resolvedIncidents,
            color: AppColors.accentGreen),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _StatCard(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text('$value',
                style: TextStyle(
                    color: color,
                    fontSize: 26,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickActionCard(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 12,
                spreadRadius: 1),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.15),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _CriticalAlert extends StatelessWidget {
  final List<Incident> incidents;
  const _CriticalAlert({required this.incidents});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.warning_amber, color: AppColors.critical, size: 16),
            SizedBox(width: 6),
            Text('CRITICAL ALERTS',
                style: TextStyle(
                    color: AppColors.critical,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5)),
          ],
        ),
        const SizedBox(height: 8),
        ...incidents.map((i) => _CriticalTile(incident: i)),
      ],
    );
  }
}

class _CriticalTile extends StatelessWidget {
  final Incident incident;
  const _CriticalTile({required this.incident});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.critical.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.critical.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(categoryIcon(incident.category),
              color: AppColors.critical, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(incident.title,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
                Text(incident.location,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
              ],
            ),
          ),
          PriorityBadge(priority: incident.priority),
        ],
      ),
    );
  }
}

// =========================================================
// 8. REPORT INCIDENT SCREEN
// =========================================================

class ReportIncidentScreen extends StatefulWidget {
  const ReportIncidentScreen({super.key});

  @override
  State<ReportIncidentScreen> createState() => _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends State<ReportIncidentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locCtrl = TextEditingController();

  IncidentCategory? _category;
  IncidentPriority? _priority;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locCtrl.dispose();
    super.dispose();
  }

  void _simulateGPS() {
    final locations = [
      'Building A, Block 3, Room 204',
      'Campus Main Gate, North Wing',
      'Lab Complex, Floor 2',
      'Hostel Block B, Room 118',
      'Parking Lot C, Zone 5',
    ];
    final random = Random();
    setState(() {
      _locCtrl.text = locations[random.nextInt(locations.length)];
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a Category'),
            backgroundColor: AppColors.critical),
      );
      return;
    }
    if (_priority == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a Priority level'),
            backgroundColor: AppColors.critical),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 600));

    final incident = Incident(
      id: generateIncidentId(),
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      category: _category!,
      priority: _priority!,
      location: _locCtrl.text.trim(),
      reportedAt: DateTime.now(),
    );

    if (!mounted) return;
    await context.read<IncidentProvider>().addIncident(incident);

    setState(() => _isSubmitting = false);

    if (!mounted) return;
    _showSuccessDialog(incident.id);
  }

  void _showSuccessDialog(String id) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.accentGreen),
            SizedBox(width: 8),
            Text('Incident Reported',
                style: TextStyle(color: AppColors.textPrimary)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your incident has been recorded successfully.',
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Text('Incident ID: ',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                  Expanded(
                    child: Text(id,
                        style: const TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Chip(
              label: Text('Status: Reported',
                  style: TextStyle(fontSize: 12)),
              backgroundColor: AppColors.surfaceLight,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('OK', style: TextStyle(color: AppColors.accent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Incident'),
        leading: const BackButton(),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section label
              _SectionLabel(label: 'Incident Details'),
              const SizedBox(height: 10),
              // Title
              TextFormField(
                controller: _titleCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Incident Title *',
                  prefixIcon: Icon(Icons.title, color: AppColors.textSecondary),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Title is required' : null,
              ),
              const SizedBox(height: 12),
              // Description
              TextFormField(
                controller: _descCtrl,
                maxLines: 4,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Description *',
                  alignLabelWithHint: true,
                  prefixIcon:
                      Icon(Icons.description, color: AppColors.textSecondary),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? 'Description is required'
                        : null,
              ),
              const SizedBox(height: 16),
              _SectionLabel(label: 'Classification'),
              const SizedBox(height: 10),
              // Category
              _DropdownField<IncidentCategory>(
                label: 'Category *',
                icon: Icons.category,
                value: _category,
                items: IncidentCategory.values
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Row(
                            children: [
                              Icon(categoryIcon(c),
                                  size: 18,
                                  color: AppColors.textSecondary),
                              const SizedBox(width: 8),
                              Text(categoryLabel(c),
                                  style: const TextStyle(
                                      color: AppColors.textPrimary)),
                            ],
                          ),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _category = v),
              ),
              const SizedBox(height: 12),
              // Priority
              const Text('Priority Level *',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 8),
              Row(
                children: IncidentPriority.values
                    .map((p) => Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _priority = p),
                            child: Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _priority == p
                                    ? AppColors.priorityColor(p)
                                        .withOpacity(0.25)
                                    : AppColors.surfaceLight,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _priority == p
                                      ? AppColors.priorityColor(p)
                                      : AppColors.border,
                                  width: _priority == p ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.priorityColor(p),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(priorityLabel(p),
                                      style: TextStyle(
                                        color: _priority == p
                                            ? AppColors.priorityColor(p)
                                            : AppColors.textSecondary,
                                        fontSize: 10,
                                        fontWeight: _priority == p
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      )),
                                ],
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
              _SectionLabel(label: 'Location'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _locCtrl,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Location *',
                        prefixIcon: Icon(Icons.location_on,
                            color: AppColors.textSecondary),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'Location is required'
                              : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _simulateGPS,
                    icon: const Icon(Icons.gps_fixed, size: 16),
                    label: const Text('GPS'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surfaceLight,
                      foregroundColor: AppColors.accent,
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black),
                        )
                      : const Icon(Icons.send),
                  label: Text(_isSubmitting ? 'Submitting…' : 'Submit Report'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.critical,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) => Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
      );
}

class _DropdownField<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  const _DropdownField(
      {required this.label,
      required this.icon,
      required this.value,
      required this.items,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      dropdownColor: AppColors.surface,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.textSecondary),
      ),
    );
  }
}

// =========================================================
// 9. INCIDENT LIST SCREEN
// =========================================================

class IncidentListScreen extends StatelessWidget {
  const IncidentListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Incident List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchFilterScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ReportIncidentScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Report'),
        backgroundColor: AppColors.critical,
        foregroundColor: Colors.white,
      ),
      body: Consumer<IncidentProvider>(
        builder: (ctx, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final incidents = provider.incidents;
          if (incidents.isEmpty) {
            return const _EmptyState(
              icon: Icons.inbox,
              message: 'No incidents reported yet.\nTap + to report one.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: incidents.length,
            itemBuilder: (_, i) => _IncidentCard(
              incident: incidents[i],
              onTap: () => Navigator.push(
                ctx,
                MaterialPageRoute(
                  builder: (_) =>
                      IncidentDetailScreen(incidentId: incidents[i].id),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _IncidentCard extends StatelessWidget {
  final Incident incident;
  final VoidCallback onTap;
  const _IncidentCard({required this.incident, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final priorityColor = AppColors.priorityColor(incident.priority);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: priorityColor.withOpacity(0.35)),
          boxShadow: [
            BoxShadow(
                color: priorityColor.withOpacity(0.08),
                blurRadius: 10,
                spreadRadius: 1),
          ],
        ),
        child: Column(
          children: [
            // Color bar at top
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: priorityColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(categoryIcon(incident.category),
                          color: priorityColor, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(incident.title,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      PriorityBadge(priority: incident.priority),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(incident.description,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: AppColors.textSecondary, size: 12),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(incident.location,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      StatusBadge(status: incident.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          color: AppColors.textSecondary, size: 12),
                      const SizedBox(width: 4),
                      Text(formatDateTime(incident.reportedAt),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 11)),
                      const Spacer(),
                      Text(incident.id,
                          style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 10,
                              fontFamily: 'monospace')),
                      if (incident.pendingSync) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.high.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                                color: AppColors.high.withOpacity(0.5)),
                          ),
                          child: const Text('Pending Sync',
                              style: TextStyle(
                                  color: AppColors.high, fontSize: 9)),
                        ),
                      ]
                    ],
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

// =========================================================
// 10. INCIDENT DETAIL SCREEN
// =========================================================

class IncidentDetailScreen extends StatelessWidget {
  final String incidentId;
  const IncidentDetailScreen({super.key, required this.incidentId});

  @override
  Widget build(BuildContext context) {
    return Consumer<IncidentProvider>(
      builder: (ctx, provider, _) {
        final incident = provider.findById(incidentId);
        if (incident == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Incident Detail')),
            body: const Center(child: Text('Incident not found')),
          );
        }
        final pc = AppColors.priorityColor(incident.priority);
        return Scaffold(
          appBar: AppBar(
            title: Text(incident.id,
                style: const TextStyle(
                    fontSize: 13,
                    fontFamily: 'monospace',
                    color: AppColors.accent)),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: pc.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pc.withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(categoryIcon(incident.category),
                              color: pc, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(incident.title,
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          PriorityBadge(priority: incident.priority),
                          const SizedBox(width: 8),
                          StatusBadge(status: incident.status),
                          const SizedBox(width: 8),
                          Chip(
                            label: Text(categoryLabel(incident.category),
                                style: const TextStyle(fontSize: 11)),
                            backgroundColor: AppColors.surfaceLight,
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DetailSection(title: 'Description', content: incident.description),
                _DetailSection(title: 'Location', content: incident.location,
                    icon: Icons.location_on),
                _DetailSection(
                    title: 'Reported At',
                    content: formatDateTime(incident.reportedAt),
                    icon: Icons.access_time),
                _DetailSection(
                    title: 'Assigned Responder',
                    content: incident.assignedResponder ?? 'Not assigned yet',
                    icon: Icons.person),
                const SizedBox(height: 8),
                if (incident.pendingSync)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.high.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.high.withOpacity(0.4)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.cloud_off,
                            color: AppColors.high, size: 16),
                        SizedBox(width: 8),
                        Text('Pending Sync – will upload when online',
                            style: TextStyle(
                                color: AppColors.high, fontSize: 12)),
                      ],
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

class _DetailSection extends StatelessWidget {
  final String title;
  final String content;
  final IconData? icon;
  const _DetailSection(
      {required this.title, required this.content, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: AppColors.textSecondary, size: 14),
                const SizedBox(width: 6),
              ],
              Text(title,
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 6),
          Text(content,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// =========================================================
// 11. ADMIN DASHBOARD SCREEN
// =========================================================

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.admin_panel_settings,
                color: AppColors.high, size: 20),
            SizedBox(width: 8),
            Text('Admin Dashboard'),
          ],
        ),
      ),
      body: Consumer<IncidentProvider>(
        builder: (ctx, provider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary
                Row(
                  children: [
                    _AdminStat(
                        label: 'Total',
                        value: provider.totalIncidents,
                        color: AppColors.accent),
                    const SizedBox(width: 10),
                    _AdminStat(
                        label: 'Active',
                        value: provider.activeIncidents,
                        color: AppColors.high),
                    const SizedBox(width: 10),
                    _AdminStat(
                        label: 'Resolved',
                        value: provider.resolvedIncidents,
                        color: AppColors.accentGreen),
                  ],
                ),
                const SizedBox(height: 16),
                // Priority distribution
                const _SectionLabel(label: 'Priority Distribution'),
                const SizedBox(height: 10),
                ...IncidentPriority.values.reversed.map((p) {
                  final count = provider.priorityDistribution[p] ?? 0;
                  final total = provider.incidents.length; // Use _incidents length for total
                  final frac = total > 0 ? count / total : 0.0;
                  return _PriorityBar(
                      priority: p, count: count, fraction: frac);
                }),
                const SizedBox(height: 16),
                const _SectionLabel(label: 'Manage Incidents'),
                const SizedBox(height: 10),
                if (provider.incidents.isEmpty)
                  const _EmptyState(
                      icon: Icons.inbox,
                      message: 'No incidents to manage'),
                ...provider.incidents.map((i) => _AdminIncidentCard(
                      incident: i,
                      provider: provider,
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AdminStat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _AdminStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Column(
          children: [
            Text('$value',
                style: TextStyle(
                    color: color,
                    fontSize: 24,
                    fontWeight: FontWeight.w900)),
            Text(label,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _PriorityBar extends StatelessWidget {
  final IncidentPriority priority;
  final int count;
  final double fraction;
  const _PriorityBar(
      {required this.priority,
      required this.count,
      required this.fraction});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.priorityColor(priority);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(priorityLabel(priority),
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                backgroundColor: AppColors.surfaceLight,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 10,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 24,
            child: Text('$count',
                textAlign: TextAlign.right,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _AdminIncidentCard extends StatelessWidget {
  final Incident incident;
  final IncidentProvider provider;
  const _AdminIncidentCard(
      {required this.incident, required this.provider});

  void _changeStatus(BuildContext ctx, IncidentStatus s) {
    incident.status = s;
    provider.updateIncident(incident);
  }

  void _assignResponder(BuildContext ctx) {
    final responders = [
      'Dr. Ravi Kumar',
      'Security Team Alpha',
      'Fire Brigade Unit 3',
      'Medical Response Team',
      'Campus Security Officer',
    ];
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Assign Responder',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: responders
              .map((r) => ListTile(
                    title: Text(r,
                        style:
                            const TextStyle(color: AppColors.textPrimary)),
                    leading: const Icon(Icons.person,
                        color: AppColors.accent),
                    onTap: () {
                      incident.assignedResponder = r;
                      provider.updateIncident(incident);
                      Navigator.pop(ctx);
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pc = AppColors.priorityColor(incident.priority);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pc.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: pc,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(incident.title,
                          style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700)),
                    ),
                    PriorityBadge(priority: incident.priority),
                  ],
                ),
                const SizedBox(height: 4),
                Text(incident.id,
                    style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 11,
                        fontFamily: 'monospace')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.person,
                        color: AppColors.textSecondary, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      incident.assignedResponder ?? 'Unassigned',
                      style: TextStyle(
                          color: incident.assignedResponder != null
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Status picker
                Row(
                  children: IncidentStatus.values
                      .map((s) => Expanded(
                            child: GestureDetector(
                              onTap: () => _changeStatus(context, s),
                              child: Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                decoration: BoxDecoration(
                                  color: incident.status == s
                                      ? AppColors.statusColor(s)
                                          .withOpacity(0.2)
                                      : AppColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: incident.status == s
                                        ? AppColors.statusColor(s)
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(statusLabel(s),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: incident.status == s
                                          ? AppColors.statusColor(s)
                                          : AppColors.textSecondary,
                                      fontSize: 10,
                                      fontWeight: incident.status == s
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    )),
                              ),
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _assignResponder(context),
                    icon: const Icon(Icons.person_add, size: 14),
                    label: const Text('Assign Responder',
                        style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.accent,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================
// 12. SEARCH & FILTER SCREEN
// =========================================================

class SearchFilterScreen extends StatefulWidget {
  const SearchFilterScreen({super.key});

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search & Filter')),
      body: Consumer<IncidentProvider>(
        builder: (ctx, provider, _) {
          return Column(
            children: [
              // Search bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: provider.setSearch,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Search by ID or keyword…',
                    prefixIcon: const Icon(Icons.search,
                        color: AppColors.textSecondary),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear,
                                color: AppColors.textSecondary),
                            onPressed: () {
                              _searchCtrl.clear();
                              provider.setSearch('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    const Text('Filter:',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 12)),
                    const SizedBox(width: 8),
                    // Status filters
                    ...IncidentStatus.values.map((s) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(statusLabel(s),
                                style: TextStyle(
                                    color: provider.filterStatus == s
                                        ? Colors.black
                                        : AppColors.textPrimary,
                                    fontSize: 11)),
                            selected: provider.filterStatus == s,
                            selectedColor: AppColors.statusColor(s),
                            backgroundColor: AppColors.surfaceLight,
                            checkmarkColor: Colors.black,
                            onSelected: (sel) {
                              provider
                                  .setFilterStatus(sel ? s : null);
                            },
                          ),
                        )),
                    const SizedBox(width: 6),
                    // Priority filters
                    ...IncidentPriority.values.map((p) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(priorityLabel(p),
                                style: TextStyle(
                                    color: provider.filterPriority == p
                                        ? Colors.black
                                        : AppColors.textPrimary,
                                    fontSize: 11)),
                            selected: provider.filterPriority == p,
                            selectedColor: AppColors.priorityColor(p),
                            backgroundColor: AppColors.surfaceLight,
                            checkmarkColor: Colors.black,
                            onSelected: (sel) =>
                                provider.setFilterPriority(sel ? p : null),
                          ),
                        )),
                    const SizedBox(width: 6),
                    // Category filters
                    ...IncidentCategory.values.map((c) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            avatar: Icon(categoryIcon(c),
                                size: 14,
                                color: provider.filterCategory == c
                                    ? Colors.black
                                    : AppColors.textSecondary),
                            label: Text(categoryLabel(c),
                                style: TextStyle(
                                    color: provider.filterCategory == c
                                        ? Colors.black
                                        : AppColors.textPrimary,
                                    fontSize: 11)),
                            selected: provider.filterCategory == c,
                            selectedColor: AppColors.accent,
                            backgroundColor: AppColors.surfaceLight,
                            checkmarkColor: Colors.black,
                            onSelected: (sel) =>
                                provider.setFilterCategory(sel ? c : null),
                          ),
                        )),
                    if (provider.filterStatus != null ||
                        provider.filterPriority != null ||
                        provider.filterCategory != null ||
                        provider.searchQuery.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {
                          _searchCtrl.clear();
                          provider.clearFilters();
                        },
                        icon: const Icon(Icons.clear,
                            size: 14, color: AppColors.critical),
                        label: const Text('Clear',
                            style: TextStyle(
                                color: AppColors.critical, fontSize: 12)),
                      ),
                  ],
                ),
              ),
              // Results count
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      '${provider.incidents.length} result(s)',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.border, height: 1),
              // Results
              Expanded(
                child: provider.incidents.isEmpty
                    ? const _EmptyState(
                        icon: Icons.search_off,
                        message: 'No incidents match your filters')
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: provider.incidents.length,
                        itemBuilder: (_, i) {
                          final incident = provider.incidents[i];
                          return _IncidentCard(
                            incident: incident,
                            onTap: () => Navigator.push(
                              ctx,
                              MaterialPageRoute(
                                builder: (_) => IncidentDetailScreen(
                                    incidentId: incident.id),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// =========================================================
// 13. SHARED WIDGETS
// =========================================================

/// Priority badge widget – reused across screens
class PriorityBadge extends StatelessWidget {
  final IncidentPriority priority;
  const PriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.priorityColor(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 4),
          Text(
            priorityLabel(priority),
            style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Status badge widget
class StatusBadge extends StatelessWidget {
  final IncidentStatus status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Empty state widget
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 56),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// REMOVED SECTION:
// The custom `ProviderContextExt` and related helpers are removed
// because `package:provider/provider.dart` is already imported and
// provides the `read` method on `BuildContext` directly.
// Original content removed from lines 1003-1023.