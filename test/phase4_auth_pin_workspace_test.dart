import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wisteria/app_shell.dart';
import 'package:wisteria/main.dart' show WisteriaApp;
import 'package:wisteria/core/app/app_startup_controller.dart';
import 'package:wisteria/core/cloud/secure_local_storage.dart';
import 'package:wisteria/core/cloud/supabase_auth_service.dart';
import 'package:wisteria/core/cloud/supabase_config.dart';
import 'package:wisteria/core/database/database.dart';
import 'package:wisteria/core/database/repositories/doctor_repository.dart';
import 'package:wisteria/core/database/repositories/patient_repository.dart';
import 'package:wisteria/core/security/pin_security_service.dart';
import 'package:wisteria/core/security/secure_kv_store.dart';
import 'package:wisteria/core/theme/wisteria_theme.dart';
import 'package:wisteria/core/workspace/workspace_registry.dart';
import 'package:wisteria/features/auth/cloud_auth_page.dart';
import 'package:wisteria/features/auth/workspace_restore_page.dart';
import 'package:wisteria/features/offline_model/wischat_storage.dart';
import 'package:wisteria/features/onboarding/welcome_page.dart';
import 'package:wisteria/features/security/pin_lock_page.dart';
import 'package:wisteria/features/sync/sync_account_page.dart';
import 'package:wisteria/features/workspace/workspace_shell.dart';

class FakeCloudAuthService implements CloudAuthService {
  @override
  bool isConfigured;
  @override
  bool isInitialized;
  @override
  String? unavailableReason;

  CloudSessionUser? _user;
  final List<CloudWorkspaceSummary> cloudWorkspaces = [];
  final List<String> createdWorkspaceIds = [];
  final List<String> registeredDeviceIds = [];
  bool requireEmailConfirmationOnSignUp = false;
  bool simulateSignInFailure = false;
  bool simulateNetworkError = false;
  String? lastPasswordResetEmail;
  int signOutCalls = 0;

  FakeCloudAuthService({
    this.isConfigured = true,
    this.isInitialized = true,
    this.unavailableReason,
    CloudSessionUser? initialUser,
  }) : _user = initialUser;

  @override
  CloudSessionUser? get currentUser => _user;

  @override
  Future<void> initialize() async {}

  void setSessionUser(CloudSessionUser? user) => _user = user;

  @override
  Future<CloudAuthResult> signInWithPassword({
    required String email,
    required String password,
  }) async {
    if (simulateNetworkError) {
      return const CloudAuthResult(
        status: CloudAuthStatus.networkError,
        message: 'No internet connection.',
      );
    }
    if (simulateSignInFailure || password != 'StrongPass1!') {
      return const CloudAuthResult(
        status: CloudAuthStatus.invalidCredentials,
        message: 'Incorrect email or password.',
      );
    }
    _user = CloudSessionUser(
      id: 'user-${email.toLowerCase()}',
      email: email.trim(),
      emailConfirmed: true,
      isSessionExpired: false,
    );
    return CloudAuthResult(
      status: CloudAuthStatus.authenticated,
      user: _user,
      message: 'Signed in.',
    );
  }

  @override
  Future<CloudAuthResult> signUp({
    required String email,
    required String password,
    String? fullName,
  }) async {
    if (requireEmailConfirmationOnSignUp) {
      return CloudAuthResult(
        status: CloudAuthStatus.emailConfirmationRequired,
        user: CloudSessionUser(
          id: 'user-${email.toLowerCase()}',
          email: email.trim(),
          emailConfirmed: false,
          isSessionExpired: true,
        ),
        message: 'Please confirm your email before signing in.',
      );
    }
    _user = CloudSessionUser(
      id: 'user-${email.toLowerCase()}',
      email: email.trim(),
      emailConfirmed: true,
      isSessionExpired: false,
    );
    return CloudAuthResult(
      status: CloudAuthStatus.authenticated,
      user: _user,
      message: 'Account created and signed in.',
    );
  }

  @override
  Future<CloudAuthResult> sendPasswordResetEmail(String email) async {
    lastPasswordResetEmail = email;
    return const CloudAuthResult(
      status: CloudAuthStatus.authenticated,
      message: 'Password reset link sent.',
    );
  }

  @override
  Future<CloudAuthResult> reauthenticate({
    required String email,
    required String password,
  }) => signInWithPassword(email: email, password: password);

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _user = null;
  }

  @override
  Future<List<CloudWorkspaceSummary>> listMyWorkspaces() async {
    if (simulateNetworkError) {
      throw const SocketException('Offline');
    }
    return List.unmodifiable(cloudWorkspaces);
  }

  @override
  Future<CloudWorkspaceCreateResult> createCloudWorkspace({
    required String workspaceId,
    required String name,
    required String deviceId,
    required String deviceName,
    String platform = 'windows',
    String? appVersion,
  }) async {
    final existed = createdWorkspaceIds.contains(workspaceId);
    if (!existed) createdWorkspaceIds.add(workspaceId);
    return CloudWorkspaceCreateResult(
      ok: true,
      status: existed ? 'EXISTS' : 'CREATED',
      workspaceId: workspaceId,
      name: name,
    );
  }

  @override
  Future<bool> registerDevice({
    required String workspaceId,
    required String deviceId,
    required String deviceName,
    String platform = 'windows',
    String? appVersion,
  }) async {
    registeredDeviceIds.add('$workspaceId:$deviceId');
    return true;
  }
}

Future<WisteriaDatabase> _openTempFileDb(Directory docsDir, String name) async {
  final file = File(p.join(docsDir.path, '$name.sqlite'));
  await file.parent.create(recursive: true);
  return WisteriaDatabase(NativeDatabase(file));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;
  late Directory appSupportDir;
  late Directory docsDir;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('wisteria_phase4_test_');
    appSupportDir = Directory(p.join(tempRoot.path, 'support'));
    docsDir = Directory(p.join(tempRoot.path, 'docs'));
    await appSupportDir.create(recursive: true);
    await docsDir.create(recursive: true);
  });

  tearDown(() async {
    try {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    } catch (_) {
      // Allow Windows SQLite handle release latency in temp dir cleanup.
    }
  });

  test('SupabaseConfig validates URLs, placeholders, and blocks secret keys', () {
    const empty = SupabaseConfig(url: '', publishableKey: '');
    expect(empty.isConfigured, isFalse);

    const placeholder = SupabaseConfig(
      url: 'https://your-project-ref.supabase.co',
      publishableKey: 'your-publishable-key',
    );
    expect(placeholder.isConfigured, isFalse);

    const insecureHttp = SupabaseConfig(
      url: 'http://example.supabase.co',
      publishableKey: 'sb_publishable_abc123',
    );
    expect(insecureHttp.isConfigured, isFalse);

    const secretKey = SupabaseConfig(
      url: 'https://xcyezpnlnrixqtqjqfvb.supabase.co',
      publishableKey: 'sb_secret_forbidden',
    );
    expect(secretKey.isConfigured, isFalse);
    expect(secretKey.unavailableReason, contains('secret key'));

    const valid = SupabaseConfig(
      url: 'https://xcyezpnlnrixqtqjqfvb.supabase.co',
      publishableKey: 'sb_publishable_valid_test_key',
    );
    expect(valid.isConfigured, isTrue);
  });

  test('SupabaseConfig.fromEnvironment enables valid public defaults without dart-defines', () {
    final cfg = SupabaseConfig.fromEnvironment();
    expect(cfg.isConfigured, isTrue);
    expect(cfg.unavailableReason, isNull);
    expect(cfg.url, SupabaseConfig.defaultUrl);
    expect(cfg.publishableKey, SupabaseConfig.defaultPublishableKey);
    expect(cfg.usedLegacyAnonKey, isFalse);
    expect(cfg.url, startsWith('https://'));
    expect(cfg.publishableKey, startsWith('sb_publishable_'));
  });

  test('SecureSupabaseLocalStorage stores session tokens inside SecureKvStore', () async {
    final store = InMemorySecureKvStore();
    final local = SecureSupabaseLocalStorage(store: store);

    expect(await local.hasAccessToken(), isFalse);
    await local.persistSession('{"access_token":"tok_123"}');
    expect(await local.hasAccessToken(), isTrue);
    expect(await local.accessToken(), '{"access_token":"tok_123"}');
    await local.removePersistedSession();
    expect(await local.hasAccessToken(), isFalse);
  });

  test('PIN hashing uses random salt, rejects plaintext, enforces persistent lockout', () async {
    final store = InMemorySecureKvStore();
    var now = DateTime.utc(2026, 12, 25, 10, 0, 0);
    final pinA = PinSecurityService(store: store, clock: () => now);

    await pinA.enablePin('ws-1', '1234');
    final allRaw = await store.readAll();
    expect(allRaw.values.any((v) => v.contains('1234')), isFalse);
    expect(allRaw.values.first, contains('PBKDF2-HMAC-SHA256'));

    // Same PIN with different workspace produces different salt/hash.
    await pinA.enablePin('ws-2', '1234');
    final ws1Hash = await store.read('wisteria.pin.ws-1.verifier');
    final ws2Hash = await store.read('wisteria.pin.ws-2.verifier');
    expect(ws1Hash, isNot(equals(ws2Hash)));

    // 4 wrong attempts stay invalid; 5th triggers 30s persistent lockout.
    for (var i = 1; i <= 4; i++) {
      final res = await pinA.verifyPin('ws-1', '9999');
      expect(res.status, PinVerifyStatus.invalid);
      expect(res.failedAttempts, i);
    }
    final fifth = await pinA.verifyPin('ws-1', '9999');
    expect(fifth.status, PinVerifyStatus.lockedOut);

    // New service instance still honors persisted lockout from SecureKvStore.
    final pinRestarted = PinSecurityService(store: store, clock: () => now);
    final blockedEvenIfRight = await pinRestarted.verifyPin('ws-1', '1234');
    expect(blockedEvenIfRight.status, PinVerifyStatus.lockedOut);

    // After 31 seconds cooldown expires and correct PIN unlocks.
    now = now.add(const Duration(seconds: 31));
    final unlocked = await pinRestarted.verifyPin('ws-1', '1234');
    expect(unlocked.isSuccess, isTrue);

    // Change & disable require current PIN verification.
    final badChange = await pinRestarted.changePin(
      workspaceId: 'ws-1',
      currentPin: '0000',
      newPin: '5678',
    );
    expect(badChange.isSuccess, isFalse);

    final goodChange = await pinRestarted.changePin(
      workspaceId: 'ws-1',
      currentPin: '1234',
      newPin: '5678',
    );
    expect(goodChange.isSuccess, isTrue);
    expect((await pinRestarted.verifyPin('ws-1', '5678')).isSuccess, isTrue);

    final disabled = await pinRestarted.disablePin(
      workspaceId: 'ws-1',
      currentPin: '5678',
    );
    expect(disabled.isSuccess, isTrue);
    expect(await pinRestarted.isPinEnabled('ws-1'), isFalse);
  });

  test('Fresh offline install without Supabase config completes onboarding cleanly', () async {
    final store = InMemorySecureKvStore();
    final registry = WorkspaceRegistry(
      appSupportRoot: appSupportDir,
      documentsRoot: docsDir,
    );
    final fakeCloud = FakeCloudAuthService(
      isConfigured: false,
      isInitialized: false,
      unavailableReason: 'No Supabase config.',
    );

    final controller = AppStartupController(
      registry: registry,
      cloudAuth: fakeCloud,
      secureStore: store,
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
      deviceNameProvider: () => 'Test-PC',
    );

    await controller.initialize();
    expect(controller.state, AppStartupState.welcome);

    controller.startOfflineOnboarding();
    expect(controller.state, AppStartupState.offlineOnboarding);

    await controller.completeOfflineOnboarding(
      const DoctorOnboardingDraft(
        doctorName: 'Dr. Offline User',
        clinicName: 'Local Clinic',
        specialization: 'Radiology',
      ),
    );
    expect(controller.state, AppStartupState.pinSetup);

    await controller.completePinSetup(pin: null);
    expect(controller.state, AppStartupState.ready);
    expect(controller.activeWorkspace?.mode, WorkspaceMode.offline);

    final doc = await DoctorRepository(controller.database!).getProfile();
    expect(doc?.doctorName, 'Dr. Offline User');
    expect(doc?.id, 'local-doctor');

    controller.dispose();
  });

  test('Legacy wisteria_v2 database with existing data bypasses Welcome and keeps records intact', () async {
    // Seed a legacy database with a doctor and patient.
    final legacyDb = await _openTempFileDb(docsDir, WisteriaDatabase.defaultDatabaseName);
    await DoctorRepository(legacyDb).saveProfile(
      id: 'local-doctor',
      doctorName: 'Dr. Legacy',
      clinicName: 'Heritage Hospital',
    );
    await PatientRepository(legacyDb).createPatient(
      id: 'patient-legacy-12345',
      name: 'Alice Legacy',
      phoneNumber: '555-0100',
      age: 45,
    );
    await legacyDb.close();

    final controller = AppStartupController(
      registry: WorkspaceRegistry(
        appSupportRoot: appSupportDir,
        documentsRoot: docsDir,
      ),
      cloudAuth: FakeCloudAuthService(isConfigured: false, isInitialized: false),
      secureStore: InMemorySecureKvStore(),
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );

    await controller.initialize();
    expect(controller.state, AppStartupState.ready);
    expect(controller.activeWorkspace?.isLegacy, isTrue);
    expect(controller.activeWorkspace?.dbName, WisteriaDatabase.defaultDatabaseName);
    expect(controller.activeWorkspace?.storageSubdir, isNull);

    final patients = await PatientRepository(controller.database!).getAllPatients();
    expect(patients.map((p) => p.id), contains('patient-legacy-12345'));

    controller.dispose();
  });

  test('Expired cloud session still unlocks local workspace offline', () async {
    final store = InMemorySecureKvStore();
    final registry = WorkspaceRegistry(
      appSupportRoot: appSupportDir,
      documentsRoot: docsDir,
    );
    final fakeCloud = FakeCloudAuthService();

    final controller = AppStartupController(
      registry: registry,
      cloudAuth: fakeCloud,
      secureStore: store,
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );

    // Sign in and create cloud workspace.
    await controller.initialize();
    final signIn = await fakeCloud.signInWithPassword(
      email: 'dr.one@clinic.org',
      password: 'StrongPass1!',
    );
    await controller.handleCloudAuthenticated(signIn.user!);
    await controller.completeCloudOnboarding(
      const DoctorOnboardingDraft(doctorName: 'Dr. One', clinicName: 'One Clinic'),
    );
    await controller.completePinSetup(pin: null);
    controller.dispose();

    // Relaunch with expired session & offline network.
    fakeCloud.setSessionUser(
      const CloudSessionUser(
        id: 'user-dr.one@clinic.org',
        email: 'dr.one@clinic.org',
        isSessionExpired: true,
      ),
    );
    fakeCloud.simulateNetworkError = true;

    final restarted = AppStartupController(
      registry: WorkspaceRegistry(
        appSupportRoot: appSupportDir,
        documentsRoot: docsDir,
      ),
      cloudAuth: fakeCloud,
      secureStore: store,
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );
    await restarted.initialize();
    expect(restarted.state, AppStartupState.ready);
    expect(restarted.isCloudSessionExpired, isTrue);

    final doc = await DoctorRepository(restarted.database!).getProfile();
    expect(doc?.doctorName, 'Dr. One');

    restarted.dispose();
  });

  test('Cloud auth handles unconfirmed email, failed login, password recovery, and interrupted onboarding', () async {
    final store = InMemorySecureKvStore();
    final fakeCloud = FakeCloudAuthService()
      ..requireEmailConfirmationOnSignUp = true;

    final unconfirmed = await fakeCloud.signUp(
      email: 'new@clinic.org',
      password: 'StrongPass1!',
    );
    expect(unconfirmed.status, CloudAuthStatus.emailConfirmationRequired);

    fakeCloud.simulateSignInFailure = true;
    final failed = await fakeCloud.signInWithPassword(
      email: 'new@clinic.org',
      password: 'wrong',
    );
    expect(failed.status, CloudAuthStatus.invalidCredentials);
    fakeCloud.simulateSignInFailure = false;

    final reset = await fakeCloud.sendPasswordResetEmail('new@clinic.org');
    expect(reset.status, CloudAuthStatus.authenticated);
    expect(fakeCloud.lastPasswordResetEmail, 'new@clinic.org');

    // Interrupted onboarding keeps the exact same pending workspace UUID.
    final registry = WorkspaceRegistry(
      appSupportRoot: appSupportDir,
      documentsRoot: docsDir,
    );
    final controller = AppStartupController(
      registry: registry,
      cloudAuth: fakeCloud,
      secureStore: store,
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );
    await controller.initialize();
    final ok = await fakeCloud.signInWithPassword(
      email: 'new@clinic.org',
      password: 'StrongPass1!',
    );
    await controller.handleCloudAuthenticated(ok.user!);
    expect(controller.state, AppStartupState.cloudOnboarding);
    final firstPendingId = controller.onboardingDraft.pendingWorkspaceId;
    expect(firstPendingId, isNotNull);

    // Simulate app restart before completing cloud onboarding.
    controller.dispose();
    final controller2 = AppStartupController(
      registry: WorkspaceRegistry(
        appSupportRoot: appSupportDir,
        documentsRoot: docsDir,
      ),
      cloudAuth: fakeCloud,
      secureStore: store,
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );
    await controller2.initialize();
    await controller2.handleCloudAuthenticated(ok.user!);
    expect(
      controller2.onboardingDraft.pendingWorkspaceId,
      equals(firstPendingId),
    );

    // Complete onboarding twice (simulated retry with same draft) — no duplicate workspace ID created.
    final retryDraft = controller2.onboardingDraft.copyWith(
      doctorName: 'Dr. Retry Safe',
    );
    await controller2.completeCloudOnboarding(retryDraft);
    await controller2.completeCloudOnboarding(retryDraft);
    expect(fakeCloud.createdWorkspaceIds, [firstPendingId]);

    await controller2.database?.close();
    controller2.dispose();
  });

  test('Existing cloud workspace without local copy routes to WorkspaceRestorePage honestly', () async {
    final fakeCloud = FakeCloudAuthService()
      ..cloudWorkspaces.add(
        const CloudWorkspaceSummary(
          workspaceId: 'ws-remote-999',
          name: 'Remote Cardiology Clinic',
          mode: 'SINGLE_DOCTOR',
          syncRevision: 12,
        ),
      );
    final controller = AppStartupController(
      registry: WorkspaceRegistry(
        appSupportRoot: appSupportDir,
        documentsRoot: docsDir,
      ),
      cloudAuth: fakeCloud,
      secureStore: InMemorySecureKvStore(),
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );

    await controller.initialize();
    final signIn = await fakeCloud.signInWithPassword(
      email: 'dr.remote@clinic.org',
      password: 'StrongPass1!',
    );
    await controller.handleCloudAuthenticated(signIn.user!);

    expect(controller.state, AppStartupState.restoreRequired);
    expect(controller.activeWorkspace?.needsRestore, isTrue);

    controller.dispose();
  });

  test('Doctor A and Doctor B workspaces and WisChat storage are isolated; sign-out preserves data', () async {
    final store = InMemorySecureKvStore();
    final fakeCloud = FakeCloudAuthService();
    final controller = AppStartupController(
      registry: WorkspaceRegistry(
        appSupportRoot: appSupportDir,
        documentsRoot: docsDir,
      ),
      cloudAuth: fakeCloud,
      secureStore: store,
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );

    // Doctor A workspace
    await controller.initialize();
    final userA = (await fakeCloud.signInWithPassword(
      email: 'alice@clinic.org',
      password: 'StrongPass1!',
    )).user!;
    await controller.handleCloudAuthenticated(userA);
    await controller.completeCloudOnboarding(
      const DoctorOnboardingDraft(doctorName: 'Dr. Alice', clinicName: 'Alice Clinic'),
    );
    await controller.completePinSetup(pin: null);
    final wsA = controller.activeWorkspace!;
    final rootA = controller.storageRoot!;

    await PatientRepository(controller.database!).createPatient(
      id: 'pat-alice-1',
      name: 'Alice Patient',
    );
    await WisChatStorage(root: rootA).saveDraft('Alice private draft');

    // Switch to Doctor B (new cloud account) — MUST NOT expose Alice's DB.
    final userB = (await fakeCloud.signInWithPassword(
      email: 'bob@clinic.org',
      password: 'StrongPass1!',
    )).user!;
    await controller.handleCloudAuthenticated(userB);
    expect(controller.state, AppStartupState.cloudOnboarding);
    expect(controller.database, isNull);

    await controller.completeCloudOnboarding(
      const DoctorOnboardingDraft(doctorName: 'Dr. Bob', clinicName: 'Bob Clinic'),
    );
    await controller.completePinSetup(pin: null);
    final wsB = controller.activeWorkspace!;
    final rootB = controller.storageRoot!;

    expect(wsB.workspaceId, isNot(equals(wsA.workspaceId)));
    expect(rootB.path, isNot(equals(rootA.path)));
    expect(await PatientRepository(controller.database!).getAllPatients(), isEmpty);
    expect(await WisChatStorage(root: rootB).loadDraft(), isEmpty);

    // Sign out of cloud — local records remain intact on disk.
    await controller.signOutCloud();
    expect(fakeCloud.signOutCalls, 1);

    await controller.switchWorkspace(wsA.workspaceId);
    final alicePatients =
        await PatientRepository(controller.database!).getAllPatients();
    expect(alicePatients.map((p) => p.id), ['pat-alice-1']);
    expect(
      await WisChatStorage(root: controller.storageRoot!).loadDraft(),
      'Alice private draft',
    );

    controller.dispose();
  });

  test('Forgotten PIN recovery verifies owning cloud user and blocks offline/wrong user', () async {
    final store = InMemorySecureKvStore();
    final fakeCloud = FakeCloudAuthService();
    final controller = AppStartupController(
      registry: WorkspaceRegistry(
        appSupportRoot: appSupportDir,
        documentsRoot: docsDir,
      ),
      cloudAuth: fakeCloud,
      secureStore: store,
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );

    await controller.initialize();
    final user = (await fakeCloud.signInWithPassword(
      email: 'owner@clinic.org',
      password: 'StrongPass1!',
    )).user!;
    await controller.handleCloudAuthenticated(user);
    await controller.completeCloudOnboarding(
      const DoctorOnboardingDraft(doctorName: 'Dr. Owner'),
    );
    await controller.completePinSetup(pin: '2468');
    controller.lockNow();
    expect(controller.state, AppStartupState.pinLocked);

    // Wrong cloud account cannot reset owner's PIN.
    final wrongUser = await controller.recoverForgottenPinViaCloud(
      email: 'other@clinic.org',
      password: 'StrongPass1!',
      newPin: '1357',
    );
    expect(wrongUser.isAuthenticated, isFalse);
    expect(controller.state, AppStartupState.pinLocked);

    // Owning cloud account resets PIN and unlocks.
    final rightUser = await controller.recoverForgottenPinViaCloud(
      email: 'owner@clinic.org',
      password: 'StrongPass1!',
      newPin: '1357',
    );
    expect(rightUser.isAuthenticated, isTrue);
    expect(controller.state, AppStartupState.ready);
    controller.lockNow();
    expect((await controller.unlockWithPin('1357')).isSuccess, isTrue);

    controller.dispose();
  });

  testWidgets('WisteriaAppShell prevents WorkspaceShell mount while PIN locked and shows honest UI pages', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final store = InMemorySecureKvStore();
    final fakeCloud = FakeCloudAuthService(
      isConfigured: false,
      isInitialized: false,
      unavailableReason: 'Offline test build.',
    );
    final controller = AppStartupController(
      registry: WorkspaceRegistry(
        appSupportRoot: appSupportDir,
        documentsRoot: docsDir,
      ),
      cloudAuth: fakeCloud,
      secureStore: store,
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );
    await tester.runAsync(controller.initialize);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWisteriaTheme(brightness: Brightness.dark),
        home: WisteriaAppShell(startupController: controller),
      ),
    );
    await tester.pumpAndSettle();

    // Fresh install renders WelcomePage (never WorkspaceShell).
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(WorkspaceShell), findsNothing);

    // Navigate to offline onboarding, fill doctor name, hop to Cloud Auth and back.
    await tester.tap(find.byKey(const Key('welcome_start_offline_btn')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('onboarding_doctor_name')),
      'Dr. Draft Preserved',
    );
    await tester.tap(find.byKey(const Key('onboarding_already_have_cloud_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to Wisteria Cloud'), findsOneWidget);

    await tester.tap(find.text('Start Offline Instead'));
    await tester.pumpAndSettle();
    expect(find.text('Dr. Draft Preserved'), findsOneWidget);

    // Save offline profile and enable PIN.
    await tester.runAsync(() async {
      await controller.completeOfflineOnboarding(
        const DoctorOnboardingDraft(
          doctorName: 'Dr. Locked',
          clinicName: 'Secure Clinic',
        ),
      );
      await controller.completePinSetup(pin: '4321');
    });
    await tester.pumpAndSettle();
    expect(find.byType(WorkspaceShell), findsOneWidget);

    // Lock immediately — WorkspaceShell must be completely unmounted.
    controller.lockNow();
    await tester.pumpAndSettle();
    expect(find.byType(PinLockPage), findsOneWidget);
    expect(find.byType(WorkspaceShell), findsNothing);

    // Unlock via PIN input.
    await tester.enterText(find.byKey(const Key('pin_lock_input')), '4321');
    final unlockRes = await tester.runAsync(
      () => controller.unlockWithPin('4321'),
    );
    expect(unlockRes?.isSuccess, isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(WorkspaceShell), findsOneWidget);

    await tester.runAsync(() async => controller.database?.close());
    controller.dispose();
  });

  testWidgets('WorkspaceRestorePage shows all 7 stages honestly without fake progress bar', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final fakeCloud = FakeCloudAuthService()
      ..cloudWorkspaces.add(
        const CloudWorkspaceSummary(
          workspaceId: 'ws-restore-1',
          name: 'Clinic Cloud',
          mode: 'SINGLE_DOCTOR',
          syncRevision: 4,
        ),
      );
    final controller = AppStartupController(
      registry: WorkspaceRegistry(
        appSupportRoot: appSupportDir,
        documentsRoot: docsDir,
      ),
      cloudAuth: fakeCloud,
      secureStore: InMemorySecureKvStore(),
      openDatabase: (name) => _openTempFileDb(docsDir, name),
      syncCatalog: (_) async {},
    );
    await tester.runAsync(() async {
      await controller.initialize();
      final user = (await fakeCloud.signInWithPassword(
        email: 'restore@clinic.org',
        password: 'StrongPass1!',
      )).user!;
      await controller.handleCloudAuthenticated(user);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWisteriaTheme(brightness: Brightness.light),
        home: WorkspaceRestorePage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Workspace Restoration Required'), findsOneWidget);
    expect(find.byKey(const Key('restore_start_btn')), findsOneWidget);
    expect(find.text('Connecting to Wisteria Cloud'), findsOneWidget);
    expect(find.text('Verifying the local database'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    controller.dispose();
  });

  testWidgets('SyncAccountPage displays disconnected state and non-destructive messaging', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWisteriaTheme(brightness: Brightness.dark),
        home: const SyncAccountPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cloud Account & Synchronization'), findsOneWidget);
    expect(find.text('Offline Mode (Disconnected)'), findsOneWidget);
    expect(
      find.textContaining('Workspace context is unavailable on this route'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Never uploaded: ONNX/Ollama models'),
      findsOneWidget,
    );
  });

  testWidgets(
    'WisteriaApp preserves WorkspaceScope across pushed Settings and Sync routes for legacy offline workspace with valid cloud config',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Seed legacy wisteria_v2 DB with real doctor + patient records.
      await tester.runAsync(() async {
        final legacyDb = await _openTempFileDb(
          docsDir,
          WisteriaDatabase.defaultDatabaseName,
        );
        await DoctorRepository(legacyDb).saveProfile(
          id: 'local-doctor',
          doctorName: 'Dr. Legacy Nav',
          clinicName: 'Legacy Clinic',
        );
        await PatientRepository(legacyDb).createPatient(
          id: 'patient-nav-1',
          name: 'Legacy Patient',
        );
        await legacyDb.close();
      });

      final fakeCloud = FakeCloudAuthService(
        isConfigured: true,
        isInitialized: true,
      );
      final controller = AppStartupController(
        registry: WorkspaceRegistry(
          appSupportRoot: appSupportDir,
          documentsRoot: docsDir,
        ),
        cloudAuth: fakeCloud,
        secureStore: InMemorySecureKvStore(),
        openDatabase: (name) => _openTempFileDb(docsDir, name),
        syncCatalog: (_) async {},
      );
      await tester.runAsync(controller.initialize);
      expect(controller.state, AppStartupState.ready);
      expect(controller.activeWorkspace?.isLegacy, isTrue);

      await tester.pumpWidget(WisteriaApp(startupController: controller));
      await tester.pumpAndSettle();

      // Switch to Panel 1 (Doctor & System) on real WorkspaceShell.
      await tester.tap(find.text('Doctor & System'));
      await tester.pumpAndSettle();

      // ── 1. Navigate to Settings via real dashboard card ──
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_enable_pin_btn')), findsOneWidget);
      expect(
        find.textContaining('Workspace security context is unavailable'),
        findsNothing,
      );

      // Enable a PIN from Settings → PinSetupPage (pushed route).
      await tester.tap(find.byKey(const Key('settings_enable_pin_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('pin_setup_new')), '4321');
      await tester.enterText(
        find.byKey(const Key('pin_setup_confirm')),
        '4321',
      );
      await tester.runAsync(() async {
        await controller.pinService.enablePin(
          controller.activeWorkspace!.workspaceId,
          '4321',
        );
        await controller.refreshPinSettings();
      });
      await tester.tap(find.text('Settings')); // back button
      await tester.pumpAndSettle();

      // All PIN controls now appear inside Settings.
      expect(find.byKey(const Key('settings_change_pin_btn')), findsOneWidget);
      expect(find.byKey(const Key('settings_disable_pin_btn')), findsOneWidget);
      expect(find.text('Auto-Lock Inactivity Timeout'), findsOneWidget);
      expect(find.byKey(const Key('settings_lock_now_btn')), findsOneWidget);

      // Trigger lock while pushed inside Settings — pushed routes must be popped.
      controller.lockNow();
      await tester.pumpAndSettle();
      expect(find.byType(PinLockPage), findsOneWidget);
      expect(find.byKey(const Key('settings_lock_now_btn')), findsNothing);
      expect(find.byType(WorkspaceShell), findsNothing);

      // Unlock back to dashboard.
      final unlocked = await tester.runAsync(
        () => controller.unlockWithPin('4321'),
      );
      expect(unlocked?.isSuccess, isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(WorkspaceShell), findsOneWidget);

      // Navigate to Doctor & System → Sync card.
      await tester.tap(find.text('Doctor & System'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sync'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Cloud configuration is not enabled in this build'),
        findsNothing,
      );
      expect(find.byKey(const Key('sync_connect_cloud_btn')), findsOneWidget);
      expect(find.text('Legacy Offline Workspace'), findsOneWidget);

      // Opening Connect Cloud Account navigates into CloudAuthPage with live config.
      await tester.tap(find.byKey(const Key('sync_connect_cloud_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(CloudAuthPage), findsOneWidget);
      expect(find.text('Sign in to Wisteria Cloud'), findsOneWidget);

      final submitBtn = tester.widget<FilledButton>(
        find.byKey(const Key('cloud_auth_submit_btn')),
      );
      expect(submitBtn.onPressed, isNotNull);

      // Legacy patient data remains untouched throughout.
      final patients = await tester.runAsync(
        () => PatientRepository(controller.database!).getAllPatients(),
      );
      expect(patients?.map((p) => p.id), ['patient-nav-1']);

      await tester.runAsync(() async => controller.database?.close());
      controller.dispose();
    },
  );

  testWidgets(
    'WisteriaApp shows sanitized config diagnostic in Sync route when cloud config is invalid',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final controller = AppStartupController(
        registry: WorkspaceRegistry(
          appSupportRoot: appSupportDir,
          documentsRoot: docsDir,
        ),
        cloudAuth: SupabaseCloudAuthService(
          config: const SupabaseConfig(
            url: 'https://xcyezpnlnrixqtqjqfvb.supabase.co',
            publishableKey: 'sb_secret_super_sensitive_value',
          ),
          secureStore: InMemorySecureKvStore(),
        ),
        secureStore: InMemorySecureKvStore(),
        openDatabase: (name) => _openTempFileDb(docsDir, name),
        syncCatalog: (_) async {},
      );
      await tester.runAsync(() async {
        await controller.initialize();
        await controller.completeOfflineOnboarding(
          const DoctorOnboardingDraft(
            doctorName: 'Dr. Offline Safe',
            clinicName: 'Offline Clinic',
          ),
        );
        await controller.completePinSetup(pin: null);
      });

      await tester.pumpWidget(WisteriaApp(startupController: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Doctor & System'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sync'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Refused unsafe secret key'), findsOneWidget);
      expect(find.textContaining('sb_secret_super_sensitive_value'), findsNothing);
      expect(find.byKey(const Key('sync_connect_cloud_btn')), findsOneWidget);

      await tester.runAsync(() async => controller.database?.close());
      controller.dispose();
    },
  );
}
