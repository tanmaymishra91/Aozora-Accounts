import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'services/auth_service.dart';
import 'services/mock_db_service.dart';
import 'services/invoice_pdf_service.dart';
import 'firebase_options.dart';
import 'screens/auth/login_screen.dart';
import 'screens/accounting/chart_of_accounts_screen.dart';
import 'screens/company/clients_screen.dart';
import 'screens/inventory/inventory_screen.dart';
import 'screens/invoice/add_invoice_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/settings/profile_settings_screen.dart';
import 'screens/settings/company_settings_screen.dart';
import 'widgets/profile_avatar_widget.dart';
import 'models/invoice.dart';
import 'screens/company/company_selection_screen.dart';

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);

void main() async {
  debugPrint('--- APP STARTING ---');
  WidgetsFlutterBinding.ensureInitialized();
  try {
    debugPrint('Initializing Firebase...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    
    // Enable Firestore offline persistence for Web
    try {
      if (kIsWeb) {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      }
    } catch (e) {
      debugPrint('Firestore persistence init failed: $e');
    }

    debugPrint('Firebase initialized successfully.');
  } catch (e) {
    debugPrint('CRITICAL: Firebase init failed: $e');
  }
  debugPrint('Running runApp...');
  runApp(const AozoraAccountsApp());
}

class AozoraAccountsApp extends StatelessWidget {
  const AozoraAccountsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, ThemeMode currentMode, child) {
        return MaterialApp(
          title: 'Aozora Accounts',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E88E5),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            fontFamily: 'Roboto',
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E88E5),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          themeMode: currentMode,
          home: const _AppStartup(),
        );
      },
    );
  }
}

/// Handles startup: listens to Firebase Auth first, then restores company/staff session
class _AppStartup extends StatefulWidget {
  const _AppStartup();

  @override
  State<_AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<_AppStartup> {
  Future<bool>? _restoreFuture;
  String? _lastUserUid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = snapshot.data;
        if (user == null) {
          _lastUserUid = null;
          _restoreFuture = null;
          MockDbService().clearSession();
          return const LoginScreen();
        }

        // Only start restoration once per unique user session
        if (_lastUserUid != user.uid) {
          _lastUserUid = user.uid;
          final email = (user.email ?? 'unknown@user.com').toLowerCase();
          final db = MockDbService();
          db.setCurrentUser(email);
          _restoreFuture = db.restoreSession(email);
        }

        return FutureBuilder<bool>(
          future: _restoreFuture,
          builder: (context, restoreSnapshot) {
            if (restoreSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            final isFullyRestored = restoreSnapshot.data ?? false;
            final email = (user.email ?? 'unknown@user.com').toLowerCase();

            if (isFullyRestored) {
              return const MainShell();
            } else {
              return CompanySelectionScreen(userEmail: email);
            }
          },
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const DashboardPage(),
    const ClientsScreen(),
    const InventoryScreen(),
    const ChartOfAccountsScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final db = MockDbService();
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/Aozora.png', height: 32),
            const SizedBox(width: 12),
            const Text('Aozora Accounts', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        elevation: 2,
        centerTitle: true,
        actions: [
          ProfileAvatarWidget(
            onProfile: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()));
              if (mounted) setState(() {});
            },
            onCompanySettings: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const CompanySettingsScreen()));
              if (mounted) setState(() {});
            },
            onLogout: () async {
              await db.clearSession();
              await AuthService().signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (Route<dynamic> route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: Row(
        children: [
          if (MediaQuery.of(context).size.width >= 600)
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (int index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text('Invoices'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: Text('Clients'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: Text('Products'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.account_balance_outlined),
                  selectedIcon: Icon(Icons.account_balance),
                  label: Text('Ledger'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: Text('Settings'),
                ),
              ],
            ),
          if (MediaQuery.of(context).size.width >= 600)
            const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: _pages[_selectedIndex]),
        ],
      ),
      bottomNavigationBar: MediaQuery.of(context).size.width < 600
          ? NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (int index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Invoices',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: 'Clients',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory),
                  label: 'Products',
                ),
                NavigationDestination(
                  icon: Icon(Icons.account_balance_outlined),
                  selectedIcon: Icon(Icons.account_balance),
                  label: 'Ledger',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            )
          : null,
    );
  }
}

// Stub Pages

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final db = MockDbService();
  List<Invoice> _invoices = [];

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  void _loadInvoices() {
    if (db.activeCompany != null) {
      setState(() {
        _invoices = db.getInvoicesForCompany(db.activeCompany!.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoices Dashboard'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _invoices.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.dashboard, size: 80, color: Theme.of(context).colorScheme.primary.withAlpha(128)),
                  const SizedBox(height: 16),
                  Text('No invoices yet. Create one!', style: Theme.of(context).textTheme.headlineSmall),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _invoices.length,
              itemBuilder: (context, index) {
                final invoice = _invoices[index];
              final currencySymbol = db.activeCompany?.currencySymbol ?? '\$';
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.receipt)),
                  title: Text(invoice.customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${invoice.date.split('T').first} - ${invoice.description}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$currencySymbol${invoice.amount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                      ),
                      // All staff can generate a PDF
                      IconButton(
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        tooltip: 'Generate PDF',
                        onPressed: () => _showPdfOptions(context, invoice),
                      ),
                        if (db.isAdmin)
                          PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'delete') {
                                final error = await db.deleteInvoice(invoice.id);
                                if (error == null) {
                                  _loadInvoices();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invoice deleted.')));
                                  }
                                } else {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                                  }
                                }
                              } else if (value == 'edit') {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AddInvoiceScreen(invoice: invoice),
                                  ),
                                ).then((result) {
                                  if (result == true) {
                                    _loadInvoices();
                                  }
                                });
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')])),
                              const PopupMenuDivider(),
                              const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddInvoiceScreen()),
          );
          if (result == true) {
            _loadInvoices();
          }
        },
        label: const Text('Add Invoice'),
        icon: const Icon(Icons.add_chart),
      ),
    );
  }

  void _showPdfOptions(BuildContext context, Invoice invoice) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select PDF Format'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.file_copy),
              title: const Text('Original Copy'),
              onTap: () {
                Navigator.pop(ctx);
                InvoicePdfService.generateAndPrintPdf(invoice, copyType: 'Original Copy');
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Customer Copy'),
              onTap: () {
                Navigator.pop(ctx);
                InvoicePdfService.generateAndPrintPdf(invoice, copyType: 'Customer Copy');
              },
            ),
            ListTile(
              leading: const Icon(Icons.content_copy),
              title: const Text('Both (2 Pages)'),
              onTap: () {
                Navigator.pop(ctx);
                InvoicePdfService.generateAndPrintPdf(invoice, copyType: 'Both');
              },
            ),
          ],
        ),
      ),
    );
  }
}
