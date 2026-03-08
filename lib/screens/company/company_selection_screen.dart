import 'package:flutter/material.dart';
import '../../services/mock_db_service.dart';
import '../../services/auth_service.dart';
import '../../models/company.dart';
import '../../models/staff.dart' as models;
import '../auth/staff_login_screen.dart';
import '../auth/login_screen.dart';

class CompanySelectionScreen extends StatefulWidget {
  final String userEmail;
  const CompanySelectionScreen({super.key, required this.userEmail});

  @override
  State<CompanySelectionScreen> createState() => _CompanySelectionScreenState();
}

class _CompanySelectionScreenState extends State<CompanySelectionScreen> {
  final MockDbService _dbService = MockDbService();
  final AuthService _authService = AuthService();
  List<Company> _companies = [];
  bool _isInitialLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  Future<void> _loadCompanies() async {
    // Check if we already have companies loaded (e.g. from _AppStartup)
    final existingCompanies = _dbService.getCompaniesForUser(widget.userEmail);
    if (existingCompanies.isNotEmpty) {
      if (mounted) {
        setState(() {
          _companies = existingCompanies;
          _isInitialLoading = false;
        });
      }
      return;
    }

    setState(() => _isInitialLoading = true);
    try {
      await _dbService.loadCloudData(widget.userEmail);
    } catch (e) {
      // Quietly continue if cloud data fails to load (e.g. offline)
    }
    
    if (mounted) {
      setState(() {
        _companies = _dbService.getCompaniesForUser(widget.userEmail);
        _isInitialLoading = false;
      });
    }
  }

  /// Multi-step dialog: Step 1 = Company Name, Step 2 = Profile Name + Role, Step 3 = Set PIN
  void _createCompany() {
    // Step 1: Company Name
    final companyNameCtrl = TextEditingController();
    final profileNameCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    final confirmPinCtrl = TextEditingController();
    final authPinCtrl = TextEditingController();
    String selectedRole = 'Owner';
    int step = _companies.isEmpty ? 0 : -1; // -1 = Verification Step

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Widget stepContent;
            bool localLoading = false;

            if (localLoading) {
              stepContent = const SizedBox(
                height: 200,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Creating your workspace...', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              );
            } else if (step == -1) {
              // --- STEP -1: Verify Existing Admin PIN ---
              stepContent = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Creating a new company requires authorization.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: authPinCtrl,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Enter an Existing Owner/Admin PIN',
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              );
            } else if (step == 0) {
              // --- STEP 1: Company Name ---
              stepContent = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Give your business a name.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: companyNameCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Company / Business Name',
                      prefixIcon: Icon(Icons.business),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              );
            } else if (step == 1) {
              // --- STEP 2: Owner Profile Name + Role ---
              stepContent = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Setting up "${companyNameCtrl.text}"', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Create the first admin profile for this company.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: profileNameCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Your Full Name',
                      prefixIcon: Icon(Icons.person),
                      hintText: 'e.g. Tanmay Mishra',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Role', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: ['Owner', 'Admin', 'Manager'].map((role) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(role),
                          selected: selectedRole == role,
                          onSelected: (_) => setDialogState(() => selectedRole = role),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              );
            } else {
              // --- STEP 3: Set PIN ---
              stepContent = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Welcome, ${profileNameCtrl.text}!', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Set a secure PIN for your profile. You\'ll use this to login.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: pinCtrl,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: 'Set PIN Code',
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: confirmPinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: 'Confirm PIN Code',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              );
            }

            return AlertDialog(
              title: Row(
                children: [
                  // Step indicator dots
                  ...List.generate(_companies.isEmpty ? 3 : 4, (i) => Container(
                    margin: const EdgeInsets.only(right: 6),
                    width: 10, height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (i + (_companies.isEmpty ? 0 : -1)) == step
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                    ),
                  )),
                  const SizedBox(width: 8),
                  Text(
                    step == -1 ? 'Verify Authorization' : step == 0 ? 'New Company' : step == 1 ? 'Create Profile' : 'Set Your PIN',
                    style: const TextStyle(fontSize: 18),
                  ),
                ],
              ),
              content: SizedBox(width: 400, child: stepContent),
              actions: [
                if (step > (_companies.isEmpty ? 0 : -1))
                  TextButton(
                    onPressed: () => setDialogState(() => step--),
                    child: const Text('Back'),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (step == -1) {
                      // Verify PIN of any Admin in this user's companies
                      bool verified = false;
                      for (var company in _companies) {
                        final staffs = _dbService.getStaffForCompany(company.id);
                        if (staffs.any((s) => (s.role == 'Admin' || s.role == 'Owner') && s.pin == authPinCtrl.text)) {
                          verified = true;
                          break;
                        }
                      }
                      if (verified) {
                        setDialogState(() => step = 0);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Invalid PIN. Authorization failed.'), backgroundColor: Colors.red),
                        );
                      }
                    } else if (step == 0) {
                      if (companyNameCtrl.text.trim().isEmpty) return;
                      setDialogState(() => step = 1);
                    } else if (step == 1) {
                      if (profileNameCtrl.text.trim().isEmpty) return;
                      setDialogState(() => step = 2);
                    } else {
                      // Step 3 — validate PIN and save
                      if (pinCtrl.text.length < 4) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('PIN must be at least 4 digits.')),
                        );
                        return;
                      }
                      if (pinCtrl.text != confirmPinCtrl.text) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('PINs do not match. Please try again.')),
                        );
                        return;
                      }
                      
                      setDialogState(() => localLoading = true);
                      
                      try {
                        debugPrint('[Flow] 1. Creating Company document...');
                        // Create company first
                        final company = await _dbService.createCompany(
                          companyNameCtrl.text.trim(),
                          widget.userEmail,
                        );
                        
                        debugPrint('[Flow] 2. Creating Staff profile...');
                        // Then create the owner's profile
                        await _dbService.addStaff(
                          models.Staff(
                            id: 's${DateTime.now().millisecondsSinceEpoch}',
                            companyId: company.id,
                            name: profileNameCtrl.text.trim(),
                            role: selectedRole.toLowerCase(),
                            pin: pinCtrl.text,
                            ownerUid: company.ownerUid, // Fix: pass the owner ID for security rules
                          ),
                          pinCtrl.text,
                        );
                        
                        debugPrint('[Flow] 3. Reloading workspaces...');
                        await _loadCompanies();
                        
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('✅ "${company.name}" created! You can now log in.')),
                          );
                        }
                      } catch (e) {
                        debugPrint('--- ERROR DURING COMPANY CREATION FLOW ---');
                        debugPrint('Details: $e');
                        String errorMessage = e.toString();
                        if (errorMessage.contains('permission-denied')) {
                          errorMessage = 'Access Denied: Please apply the NEW rules and try again. Technical code: $e';
                        }
                        
                        if (context.mounted) {
                          setDialogState(() => localLoading = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(errorMessage), 
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 10),
                              action: SnackBarAction(label: 'Details', textColor: Colors.white, onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: const Text('Error Details'),
                                    content: SingleChildScrollView(child: Text(e.toString())),
                                    actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
                                  ),
                                );
                              }),
                            ),
                          );
                        }
                      }
                    }
                  },
                  child: localLoading ? const SizedBox.shrink() : Text(step < 2 ? 'Next →' : 'Create Company'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _selectCompany(Company company) async {
    // Check if staff data is already pre-fetched (warm cache)
    final hasStaff = _dbService.getStaffForCompany(company.id).isNotEmpty;
    
    if (!hasStaff) {
      // Show loading spinner ONLY if data isn't ready (should be rare now)
      showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
      await _dbService.loadCompanyData(company.id, isLazy: true);
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
    } else {
      // Instant switch: Data is already here!
      _dbService.loadCompanyData(company.id, isLazy: true);
    }

    _dbService.activeCompany = company;
    await _dbService.saveSession();
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StaffLoginScreen(company: company),
      ),
    ).then((_) => _loadCompanies()); // Refresh after returning
  }

  void _logout() async {
    await _dbService.clearSession();
    await _authService.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Company Workspace'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              const SizedBox(height: 32),
              Text('Welcome, ${widget.userEmail}', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text('Select a workspace to continue'),
              const SizedBox(height: 24),
              Expanded(
                child: _isInitialLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _companies.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.business_center_outlined, size: 64, color: Theme.of(context).colorScheme.primary.withAlpha(128)),
                                const SizedBox(height: 16),
                                const Text('No companies yet. Tap + New Company to get started!'),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _companies.length,
                            itemBuilder: (context, index) {
                              final company = _companies[index];
                              return Card(
                                elevation: 2,
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                    child: const Icon(Icons.business),
                                  ),
                                  title: Text(company.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text('Owner: ${widget.userEmail}'),
                                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                  onTap: () => _selectCompany(company),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createCompany,
        icon: const Icon(Icons.add_business),
        label: const Text('New Company'),
      ),
    );
  }
}
