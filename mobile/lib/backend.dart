// The app's side of the shared backend. It reads and writes the same Firestore collections as the
// web ERP (src/shared/backend.js) with the same checks; firestore.rules is the real access control.
//
// Lists are live: a change made on the web ERP or by a colleague shows up without a refresh.
// Every write runs in a transaction, because a transaction fails straight away without internet,
// while a plain write would wait silently and could go through much later.
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'i18n.dart' show shared;
import 'logic.dart';

/// `--dart-define=EMULATOR=10.0.2.2` uses the local Firebase emulators and sample data.
const emulatorHost = String.fromEnvironment('EMULATOR');

// The same public Firebase project as the web ERP (src/shared/firebase.js).
const _prod = FirebaseOptions(
  apiKey: 'AIzaSyD-B6mVcYtrFJo4RaGcUPgSgueP-NYSpII',
  authDomain: 'kvk-management-system.firebaseapp.com',
  projectId: 'kvk-management-system',
  appId: '1:413218415734:web:bd6d089d2b2bdd17b9ab57',
  messagingSenderId: '413218415734',
);
const _emulator = FirebaseOptions(
  apiKey: 'demo-key',
  authDomain: 'demo-kvk.firebaseapp.com',
  projectId: 'demo-kvk',
  appId: '1:413218415734:web:bd6d089d2b2bdd17b9ab57',
  messagingSenderId: '413218415734',
);

/// True while the lists on screen are not being updated because there is no internet.
final offline = ValueNotifier<bool>(false);

/// The English text of any error; show it with msg().
String errorText(Object e) {
  if (e is ApiError) return e.message;
  if (e is TimeoutException) return offlineMessage;
  if (e is FirebaseAuthException) {
    if (RegExp('invalid-credential|wrong-password|user-not-found|invalid-login').hasMatch(e.code)) return 'Wrong email or password';
    return (shared['authCodes'] as Map)[e.code] as String? ?? e.message ?? e.code;
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') return 'You do not have permission to do that';
    if (e.code == 'unavailable' || e.code == 'deadline-exceeded') return offlineMessage;
    return e.message ?? e.code;
  }
  return '$e';
}

typedef Write = Future<void> Function(Transaction tx);

class Backend {
  Backend._(this.app, this.auth, this.db);
  final FirebaseApp app;
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  static Future<Backend> connect() async {
    final app = await Firebase.initializeApp(options: emulatorHost.isEmpty ? _prod : _emulator);
    final db = FirebaseFirestore.instanceFor(app: app);
    // Nothing is kept on the phone, so staff never act on old stock or bookings.
    db.settings = const Settings(persistenceEnabled: false);
    final auth = FirebaseAuth.instanceFor(app: app);
    if (emulatorHost.isNotEmpty) {
      db.useFirestoreEmulator(emulatorHost, 8080);
      await auth.useAuthEmulator(emulatorHost, 9099);
    }
    return Backend._(app, auth, db);
  }

  // ======================= who is signed in =======================
  Rec me = {};
  Rec? myKvk;

  /// The KVK a national admin has opened; null shows all of India.
  String? adminKvk;

  bool get isAdmin => me['role'] == 'admin';
  bool get canEdit => me['role'] == 'admin' || me['role'] == 'manager';
  String? get kvkId => isAdmin ? adminKvk : me['kvk_id'] as String?;
  String get _kvk => kvkId ?? (throw ApiError('Choose a KVK first'));
  void _managerUp() {
    if (!canEdit) throw ApiError('Only KVK managers can do this');
  }

  void _adminOnly() {
    if (!isAdmin) throw ApiError('Only national admins can do this');
  }

  Future<void> signIn(String email, String password) => auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() async {
    me = {};
    myKvk = null;
    adminKvk = null;
    await auth.signOut();
  }

  Future<void>? _claiming; // first-time setup signs in before the staff account exists

  Future<void> loadMe() async {
    await _claiming;
    final user = auth.currentUser ?? (throw ApiError('Please sign in'));
    final s = await _one('staff', user.uid);
    if (s == null || s['active'] != true) throw ApiError('This account is not an active KVK staff account');
    myKvk = s['kvk_id'] == null ? null : await _one('kvks', s['kvk_id'] as String);
    me = s;
  }

  // ======================= reading =======================
  CollectionReference<Rec> _c(String name) => db.collection(name);
  DocumentReference<Rec> _d(String name, String id) => _c(name).doc(id);
  static Rec? _row(DocumentSnapshot<Rec> s) => s.exists ? {...s.data()!, 'id': s.id} : null;

  Future<Rec?> _one(String name, String id) async =>
      _row(await _d(name, id).get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 20)));
  Future<List<Rec>> _list(Query<Rec> q) async => [
        for (final d in (await q.get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 20))).docs) _row(d)!,
      ];
  Future<int> _count(Query<Rec> q) async => (await q.count().get().timeout(const Duration(seconds: 20))).count ?? 0;

  Query<Rec> _mine(String name) => _c(name).where('kvk_id', isEqualTo: _kvk);

  /// Live rows of a query. Copies held only on the phone are never shown as if they were current.
  Stream<List<Rec>> _watch(Query<Rec> q) {
    late StreamController<List<Rec>> out;
    StreamSubscription<QuerySnapshot<Rec>>? sub;
    Timer? slow;
    out = StreamController(
      onListen: () {
        slow = Timer(const Duration(seconds: 15), () => out.addError(ApiError(offlineMessage)));
        sub = q.snapshots(includeMetadataChanges: true).listen((s) {
          final fromServer = !s.metadata.isFromCache;
          if (fromServer) {
            slow?.cancel();
            slow = null;
          }
          if (slow == null) offline.value = !fromServer;
          if (fromServer) out.add([for (final d in s.docs) _row(d)!]);
        }, onError: (Object e) {
          slow?.cancel();
          out.addError(e);
        });
      },
      onCancel: () {
        slow?.cancel();
        return sub?.cancel();
      },
    );
    return out.stream;
  }

  /// Joins live lists; gives a value once each has arrived and again whenever one changes.
  Stream<T> _join<T>(List<Stream<List<Rec>>> sources, T Function(List<List<Rec>> v) build) {
    late StreamController<T> out;
    final last = List<List<Rec>?>.filled(sources.length, null);
    final subs = <StreamSubscription<List<Rec>>>[];
    out = StreamController(
      onListen: () {
        for (final (i, s) in sources.indexed) {
          subs.add(s.listen((v) {
            last[i] = v;
            if (!last.contains(null)) out.add(build([for (final x in last) x!]));
          }, onError: out.addError));
        }
      },
      onCancel: () => Future.wait([for (final s in subs) s.cancel()]),
    );
    return out.stream;
  }

  // ======================= writing =======================
  Future<void> _write(Write body) async {
    Object? own; // our own message, which the plugins may wrap in a platform error
    try {
      await db.runTransaction((tx) async {
        own = null;
        try {
          await body(tx);
        } on ApiError catch (e) {
          own = e;
          rethrow;
        }
      });
    } catch (e) {
      throw own ?? e;
    }
  }

  Future<Rec> _owned(Transaction tx, String name, String id) async {
    final r = _row(await tx.get(_d(name, id))) ?? (throw ApiError('Not found'));
    if (r['kvk_id'] != _kvk) throw ApiError('That belongs to another KVK');
    return r;
  }

  // ======================= dashboard =======================
  static const _open = ['requested', 'approved', 'issued'];
  String get _monthStart => '${todayIST().substring(0, 8)}01';

  Future<Rec> nationalDashboard() async {
    final bookings = _c('bookings'), farmers = _c('farmers');
    final kvks = await _list(_c('kvks').where('active', isEqualTo: true));
    final counts = await Future.wait([
      _count(farmers.where('status', isEqualTo: 'verified')),
      _count(farmers.where('status', isEqualTo: 'pending')),
      _count(bookings.where('status', isEqualTo: 'requested')),
    ]);
    final rows = await Future.wait([
      _list(bookings.where('status', isEqualTo: 'issued')),
      _list(bookings.where('status', whereIn: ['issued', 'returned']).where('start_date', isGreaterThanOrEqualTo: _monthStart)),
    ]);
    final byState = <String, int>{};
    for (final k in kvks) {
      byState.update(k['state'] as String, (n) => n + 1, ifAbsent: () => 1);
    }
    return {
      'kvks': kvks.length, 'farmers_verified': counts[0], 'farmers_pending': counts[1], 'bookings_requested': counts[2],
      'equipment_out': _sum(rows[0], 'qty'), 'revenue_month': _sum(rows[1], 'amount'),
      'by_state': byState.entries.toList()..sort((a, b) => b.value - a.value),
    };
  }

  static num _sum(Iterable<Rec> rows, String field) => rows.fold<num>(0, (n, r) => n + (r[field] as num));

  /// Bookings, stock and income are live; the three counts are read when the page opens.
  Stream<Rec> kvkDashboard() async* {
    final farmers = _mine('farmers');
    final counts = await Future.wait([
      _count(farmers.where('status', isEqualTo: 'verified')),
      _count(farmers.where('status', isEqualTo: 'pending')),
      _count(_mine('trainings').where('status', isEqualTo: 'proposed')),
    ]);
    yield* _join([
      _watch(_mine('bookings').where('status', whereIn: _open)),
      _watch(_mine('stock_items').where('active', isEqualTo: true)),
      _watch(_mine('bookings').where('status', whereIn: ['issued', 'returned']).where('start_date', isGreaterThanOrEqualTo: _monthStart)),
    ], (v) {
      final [open, stock, month] = v;
      final today = todayIST();
      List<Rec> due(String status, String date) => open
          .where((b) => b['status'] == status && (b[date] as String).compareTo(today) <= 0)
          .toList()
        ..sort((a, b) => (a[date] as String).compareTo(b[date] as String));
      final out = open.where((b) => b['status'] == 'issued');
      return {
        'farmers_verified': counts[0], 'farmers_pending': counts[1], 'trainings_proposed': counts[2],
        'bookings_requested': open.where((b) => b['status'] == 'requested').length,
        'equipment_out': _sum(out, 'qty'),
        'overdue': out.where((b) => (b['end_date'] as String).compareTo(today) < 0).length,
        'revenue_month': _sum(month, 'amount'),
        'low_stock': stock.where((s) => stockLevel(s) != 'in').toList()
          ..sort((a, b) => (a['quantity'] as num).compareTo(b['quantity'] as num)),
        'pickups': due('approved', 'start_date'), 'returns': due('issued', 'end_date'),
      };
    });
  }

  // ======================= KVKs and staff =======================
  Stream<List<Rec>> kvks() => _watch(_c('kvks')).map((r) => r..sort(byPlace));

  Future<void> saveKvk(String? id, Rec f) async {
    _adminOnly();
    final b = {
      for (final k in ['name', 'state', 'district', 'address', 'phone', 'host_institution']) k: '${f[k] ?? ''}'.trim(),
      'active': f['active'] == true,
    };
    final code = id ?? '${f['code'] ?? ''}'.trim().toUpperCase();
    if (code.isEmpty) throw ApiError('code is required');
    for (final k in ['name', 'state', 'district']) {
      if (b[k] == '') throw ApiError('$k is required');
    }
    if (id == null && !RegExp(r'^[A-Z0-9-]{2,20}$').hasMatch(code)) throw ApiError('Code may use letters, numbers and dashes only');
    await _write((tx) async {
      if (id != null) {
        tx.update(_d('kvks', id), b);
        return;
      }
      if ((await tx.get(_d('kvks', code))).exists) throw ApiError('A KVK with this code already exists');
      tx.set(_d('kvks', code), {...b, 'code': code, 'created_at': nowIso()});
    });
  }

  Stream<List<Rec>> staff() {
    _managerUp();
    final q = kvkId == null ? _c('staff').where('role', isEqualTo: 'admin') : _mine('staff');
    return _watch(q).map((rows) => rows
      ..sort((a, b) {
        final c = '${a['role']}'.compareTo('${b['role']}');
        return c != 0 ? c : '${a['name']}'.compareTo('${b['name']}');
      }));
  }

  Future<void> addStaff(Rec f) async {
    _managerUp();
    final name = '${f['name'] ?? ''}'.trim(), email = '${f['email'] ?? ''}'.trim().toLowerCase(), password = '${f['password'] ?? ''}';
    final role = f['role'];
    if (name.isEmpty || email.isEmpty || password.isEmpty) throw ApiError('Name, email and password are required');
    if (password.length < 8) throw ApiError('Password must be at least 8 characters');
    if (role != 'staff' && !isAdmin) throw ApiError('Only national admins can create managers or admins');
    final kvk = role == 'admin' ? null : _kvk;
    // Create the login on a second connection so the current person stays signed in.
    const second = 'staff-creator';
    final secondApp = Firebase.apps.where((a) => a.name == second).firstOrNull ??
        await Firebase.initializeApp(name: second, options: app.options);
    final secondAuth = FirebaseAuth.instanceFor(app: secondApp);
    if (emulatorHost.isNotEmpty) await secondAuth.useAuthEmulator(emulatorHost, 9099);
    if (kIsWeb) await secondAuth.setPersistence(Persistence.NONE);
    final user = (await secondAuth.createUserWithEmailAndPassword(email: email, password: password)).user!;
    await secondAuth.signOut();
    await _write((tx) async => tx.set(_d('staff', user.uid), {
          'name': name, 'email': email, 'role': role, 'kvk_id': kvk, 'active': true, 'created_at': nowIso(), 'created_by': me['id'],
        }));
  }

  Future<void> setStaffActive(Rec u, bool active) async {
    _managerUp();
    if (u['id'] == me['id'] && !active) throw ApiError('You cannot deactivate yourself');
    await _write((tx) async => tx.update(_d('staff', u['id'] as String), {'active': active}));
  }

  // ======================= equipment =======================
  Stream<List<Rec>> equipment() => _join([
        _watch(_mine('equipment')),
        _watch(_mine('bookings').where('status', whereIn: ['requested', 'issued'])),
      ], (v) {
        final today = todayIST();
        Iterable<Rec> of(Rec e, String status) => v[1].where((b) => b['equipment_id'] == e['id'] && b['status'] == status);
        return [
          for (final e in v[0].toList()..sort(activeFirst))
            {
              ...e,
              'out_now': _sum(of(e, 'issued'), 'qty'),
              'available_today': usage(e, today, today).first.available,
              'pending_requests': of(e, 'requested').length,
            },
        ];
      });

  Future<void> saveEquipment(String? id, Rec f) async {
    _managerUp();
    final name = '${f['name'] ?? ''}'.trim();
    if (name.isEmpty || blankToNull(f['category']) == null) throw ApiError('Name and category are required');
    numOk(f['daily_rate'], 'Daily rate');
    numOk(f['total_qty'], 'Quantity', whole: true);
    numOk(f['max_days'], 'Max days', whole: true, min: 1);
    final b = {
      'name': name, 'category': f['category'], 'description': '${f['description'] ?? ''}'.trim(),
      'daily_rate': parseNum(f['daily_rate']), 'total_qty': parseNum(f['total_qty']), 'max_days': parseNum(f['max_days']),
      'active': f['active'] == true,
    };
    final kvk = _kvk;
    await _write((tx) async {
      if (id == null) {
        tx.set(_c('equipment').doc(), {...b, 'kvk_id': kvk, 'holds': <String, dynamic>{}, 'created_at': nowIso()});
        return;
      }
      final e = await _owned(tx, 'equipment', id);
      final today = todayIST();
      var last = today;
      for (final h in ((e['holds'] as Map?) ?? {}).values) {
        if (((h as Map)['e'] as String).compareTo(last) > 0) last = h['e'] as String;
      }
      final most = usage(e, today, last).map((d) => d.used).reduce((a, x) => a > x ? a : x);
      if ((b['total_qty'] as num) < most) {
        throw ApiError('$most units are already booked on some upcoming day; quantity cannot go below that');
      }
      tx.update(_d('equipment', id), b);
    });
  }

  /// Bookings that touch the next 14 days of one machine.
  Stream<List<Rec>> equipmentBookings(String id) {
    final start = todayIST(), end = addDays(start, 13);
    return _watch(_mine('bookings').where('equipment_id', isEqualTo: id).where('status', whereIn: _open)).map((rows) => rows
        .where((b) => (b['start_date'] as String).compareTo(end) <= 0 && (b['end_date'] as String).compareTo(start) >= 0)
        .toList()
      ..sort((a, b) => (a['start_date'] as String).compareTo(b['start_date'] as String)));
  }

  // ======================= stock =======================
  Stream<List<Rec>> stock() => _watch(_mine('stock_items')).map((r) => r..sort(activeFirst));

  Rec _movement(String itemId, num change, String reason, String? note, {String? kvk}) => {
        'item_id': itemId, 'kvk_id': kvk ?? _kvk, 'change': change, 'reason': reason, 'note': note,
        'user_id': me['id'], 'user_name': me['name'], 'created_at': nowIso(),
      };

  Future<void> saveStock(String? id, Rec f) async {
    _managerUp();
    final name = '${f['name'] ?? ''}'.trim(), unit = '${f['unit'] ?? ''}'.trim();
    if (name.isEmpty || blankToNull(f['type']) == null) throw ApiError('Name and type are required');
    num amount(String key, String label) {
      final v = blankToNull(f[key]) ?? 0;
      numOk(v, label);
      return parseNum(v)!;
    }

    final b = {
      'type': f['type'], 'name': name, 'unit': unit.isEmpty ? 'kg' : unit,
      'price_per_unit': amount('price_per_unit', 'Price'), 'reorder_level': amount('reorder_level', 'Reorder level'),
      'certified': f['certified'] == true, 'active': f['active'] == true, 'updated_at': nowIso(),
    };
    final kvk = _kvk;
    await _write((tx) async {
      if (id != null) {
        await _owned(tx, 'stock_items', id);
        tx.update(_d('stock_items', id), b);
        return;
      }
      final quantity = amount('quantity', 'Quantity');
      final ref = _c('stock_items').doc();
      tx.set(ref, {...b, 'quantity': quantity, 'kvk_id': kvk});
      if (quantity > 0) tx.set(_c('stock_movements').doc(), _movement(ref.id, quantity, 'opening', null));
    });
  }

  static const stockReasons = ['received', 'sold', 'issued', 'damaged', 'correction'];

  /// Adds (positive) or removes (negative) stock and records who did it and why.
  Future<void> adjustStock(String id, num change, String reason, String? note) async {
    if (change == 0) throw ApiError('Enter a quantity');
    if (!stockReasons.contains(reason)) throw ApiError('Choose a reason');
    await _write((tx) async {
      final it = await _owned(tx, 'stock_items', id);
      final quantity = it['quantity'] as num, unit = it['unit'];
      if (quantity + change < 0) throw ApiError('Only ${tidy(quantity)} $unit in stock');
      tx.update(_d('stock_items', id), {'quantity': tidy(((quantity + change) * 1000).round() / 1000), 'updated_at': nowIso()});
      tx.set(_c('stock_movements').doc(), _movement(id, tidy(change), reason, blankToNull(note)));
    });
  }

  Stream<List<Rec>> movements(String itemId) => _watch(_mine('stock_movements').where('item_id', isEqualTo: itemId))
      .map((r) => (r..sort((a, b) => (b['created_at'] as String).compareTo(a['created_at'] as String))).take(200).toList());

  // ======================= farmers =======================
  Stream<List<Rec>> farmers(String status) async* {
    final q = status.isEmpty ? _mine('farmers') : _mine('farmers').where('status', isEqualTo: status);
    final bookings = <String, int>{};
    for (final b in await _list(_mine('bookings'))) {
      bookings.update(b['farmer_id'] as String, (n) => n + 1, ifAbsent: () => 1);
    }
    yield* _watch(q).map((rows) => [for (final f in rows) {...f, 'bookings': bookings[f['id']] ?? 0}]
      ..sort((a, b) {
        int rank(Rec f) => f['status'] == 'pending' ? 0 : 1;
        final c = rank(a) - rank(b);
        return c != 0 ? c : '${b['created_at'] ?? ''}'.compareTo('${a['created_at'] ?? ''}');
      }));
  }

  Future<void> verifyFarmer(String id, String decision, [String? note]) async {
    if (decision == 'rejected' && blankToNull(note) == null) throw ApiError('Please give a reason so the farmer knows what to fix');
    await _write((tx) async {
      await _owned(tx, 'farmers', id);
      tx.update(_d('farmers', id), {'status': decision, 'status_note': blankToNull(note), 'verified_by': me['id'], 'verified_at': nowIso()});
    });
  }

  // ======================= bookings =======================
  Stream<List<Rec>> bookings(String tab) {
    final q = _mine('bookings').where('status', whereIn: tab == 'active' ? _open : [tab]);
    int rank(Rec b) => _open.indexOf(b['status'] as String);
    return _watch(q).asyncMap((rows) async {
      rows.sort((a, b) {
        final c = rank(a) - rank(b);
        return c != 0 ? c : (a['start_date'] as String).compareTo(b['start_date'] as String);
      });
      // How many are free is only needed for requests; approving re-checks it in the transaction.
      final ids = {for (final b in rows) if (b['status'] == 'requested') b['equipment_id'] as String};
      final found = await Future.wait(ids.map((id) => _one('equipment', id)));
      final machines = {for (final e in found.nonNulls) e['id']: e};
      return [
        for (final b in rows.take(500))
          if (b['status'] == 'requested' && machines[b['equipment_id']] != null)
            {...b, 'available': minAvail(machines[b['equipment_id']]!, b['start_date'] as String, b['end_date'] as String)}
          else
            b,
      ];
    });
  }

  /// Changes a booking and the machine's holds together, so two people approving the same machine
  /// at once cannot both succeed.
  Future<void> _transition(String id, List<String> from, String to,
          Future<({Rec booking, Map<String, Object?> holds})> Function(Rec b, Rec e, Transaction tx) apply) =>
      _write((tx) async {
        final b = await _owned(tx, 'bookings', id);
        if (!from.contains(b['status'])) throw ApiError('Booking is ${b['status']}; cannot change it to $to');
        final e = await _owned(tx, 'equipment', b['equipment_id'] as String);
        final change = await apply(b, e, tx);
        final today = todayIST();
        tx.update(_d('bookings', id), {'status': to, ...change.booking});
        tx.update(_d('equipment', e['id'] as String), {
          for (final h in ((e['holds'] as Map?) ?? {}).entries)
            if (((h.value as Map)['e'] as String).compareTo(today) < 0) 'holds.${h.key}': FieldValue.delete(),
          ...change.holds,
          'booking_rev': FieldValue.increment(1),
        });
      });

  Future<void> approveBooking(String id) => _transition(id, ['requested'], 'approved', (b, e, tx) async {
        final start = b['start_date'] as String, end = b['end_date'] as String, qty = b['qty'] as num;
        final f = _row(await tx.get(_d('farmers', b['farmer_id'] as String)));
        if (f?['status'] != 'verified') throw ApiError('Farmer is not verified');
        final left = minAvail(e, start, end, id);
        if (left < qty) throw ApiError('Only $left available on these dates; reject or ask the farmer to pick other dates');
        return (
          booking: <String, dynamic>{
            'staff_note': null, 'decided_by': me['id'], 'decided_at': nowIso(),
            'amount': tidy((e['daily_rate'] as num) * qty * daysInclusive(start, end)),
          },
          holds: <String, Object?>{'holds.$id': {'qty': qty, 's': start, 'e': end}},
        );
      });

  Future<void> rejectBooking(String id, String? note) async {
    if (blankToNull(note) == null) throw ApiError('Please give a reason for the farmer');
    await _transition(id, ['requested', 'approved'], 'rejected', (b, e, tx) async => (
          booking: <String, dynamic>{'staff_note': note!.trim(), 'decided_by': me['id'], 'decided_at': nowIso()},
          holds: <String, Object?>{'holds.$id': FieldValue.delete()},
        ));
  }

  Future<void> issueBooking(String id) => _transition(id, ['approved'], 'issued', (b, e, tx) async => (
        booking: <String, dynamic>{'issued_at': nowIso(), 'issued_by': me['id']},
        holds: <String, Object?>{},
      ));

  Future<void> returnBooking(String id, String condition, String? note) =>
      _transition(id, ['issued'], 'returned', (b, e, tx) async {
        final today = todayIST(), start = b['start_date'] as String, end = b['end_date'] as String;
        return (
          booking: <String, dynamic>{
            'returned_at': nowIso(), 'return_condition': condition, 'received_by': me['id'],
            'end_date': end.compareTo(today) > 0 && start.compareTo(today) <= 0 ? today : end, // early return frees the remaining days
            'staff_note': blankToNull(note) ?? b['staff_note'],
          },
          holds: <String, Object?>{'holds.$id': FieldValue.delete()},
        );
      });

  // ======================= trainings =======================
  Stream<List<Rec>> trainings() => _watch(_mine('trainings'));

  /// [form] is a FormFile, a link ({url, name}), 'remove', or null to leave the form as it is.
  Future<void> saveTraining(String? id, Rec f, Object? form) async {
    final data = trainingData(f, shared['trainingCategories'] as List);
    final kvk = _kvk;
    await _write((tx) async {
      final cur = id == null ? null : await _owned(tx, 'trainings', id);
      if (cur != null && !canEdit && cur['status'] == 'published') throw ApiError('Only a KVK manager can change a published training');
      final ref = id == null ? _c('trainings').doc() : _d('trainings', id);
      final file = _d('training_forms', ref.id);
      final old = cur?['form'] as Map?;
      final Rec formField;
      if (form is FormFile) {
        tx.set(file, {'kvk_id': kvk, 'name': form.name, 'type': form.type, 'data': form.data, 'size': form.size, 'updated_at': nowIso()});
        formField = {'form': {'name': form.name, 'type': form.type, 'size': form.size}};
      } else if (form != null) {
        if (old != null && old['url'] == null) tx.delete(file);
        formField = {'form': form == 'remove' ? null : form};
      } else {
        formField = {};
      }
      if (cur == null) {
        tx.set(ref, {
          ...data, 'form': null, ...formField, 'kvk_id': kvk, 'created_by': me['id'], 'created_by_name': me['name'],
          'created_at': nowIso(), 'updated_at': nowIso(), 'status': canEdit ? 'published' : 'proposed', 'review_note': null,
        });
      } else {
        // A staff member editing a proposal that was sent back sends it for approval again.
        final resubmit = !canEdit && cur['status'] == 'rejected';
        tx.update(ref, {...data, ...formField, if (resubmit) ...{'status': 'proposed', 'review_note': null}, 'updated_at': nowIso()});
      }
    });
  }

  static FormFile formFile(String name, Uint8List bytes) {
    checkFormFile(name, bytes.length, (shared['maxFormBytes'] as num).toInt());
    const types = {
      'pdf': 'application/pdf', 'doc': 'application/msword', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    };
    return (
      name: name.length > 120 ? name.substring(name.length - 120) : name,
      type: types[name.split('.').last.toLowerCase()]!, data: base64Encode(bytes), size: bytes.length,
    );
  }

  Future<void> deleteTraining(String id) => _write((tx) async {
        final cur = await _owned(tx, 'trainings', id);
        if (!canEdit && cur['status'] == 'published') throw ApiError('Only a KVK manager can delete a published training');
        final form = cur['form'] as Map?;
        if (form != null && form['url'] == null) tx.delete(_d('training_forms', id));
        tx.delete(_d('trainings', id));
      });

  Future<void> reviewTraining(String id, {required bool approve, String? note}) async {
    _managerUp();
    if (!approve && blankToNull(note) == null) throw ApiError('Please say what needs to change, so the staff member can fix it');
    await _write((tx) async {
      final cur = await _owned(tx, 'trainings', id);
      if (approve && cur['status'] == 'published') throw ApiError('This training is already published');
      if (!approve && cur['status'] != 'proposed') throw ApiError('Only proposals waiting for approval can be sent back');
      tx.update(_d('trainings', id), {
        'status': approve ? 'published' : 'rejected', 'review_note': approve ? null : note!.trim(),
        'decided_by': me['id'], 'decided_at': nowIso(), 'updated_at': nowIso(),
      });
    });
  }

  // ======================= first-time setup and sample data =======================
  Future<bool> setupDone() async => await _one('config', 'setup') != null;

  Future<void> claimAdmin(String name, String email, String password) =>
      (_claiming = _claimAdmin(name, email, password)).whenComplete(() => _claiming = null);

  Future<void> _claimAdmin(String name, String email, String password) async {
    if (password.length < 8) throw ApiError('Password must be at least 8 characters');
    try {
      await auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;
      await signIn(email, password);
    }
    final u = auth.currentUser!;
    try {
      await _write((tx) async {
        tx.set(_d('staff', u.uid), {'name': name.trim(), 'email': u.email, 'role': 'admin', 'kvk_id': null, 'active': true, 'created_at': nowIso()});
        tx.set(_d('config', 'setup'), {'admin_uid': u.uid, 'at': nowIso()});
      });
    } on FirebaseException catch (e) {
      throw e.code == 'permission-denied' ? ApiError('Setup has already been completed') : e;
    }
  }

  /// Adds the sample KVKs that do not exist yet. Returns how many were added.
  Future<int> loadSamples() async {
    _adminOnly();
    final demo = shared['demo'] as Map;
    var made = 0;
    for (final (i, k) in (demo['kvks'] as List).indexed) {
      final code = k[0] as String;
      if (await _one('kvks', code) == null) {
        final at = nowIso();
        await _write((tx) async {
          tx.set(_d('kvks', code), {
            'code': code, 'name': k[1], 'state': k[2], 'district': k[3], 'address': k[4], 'phone': k[5], 'host_institution': k[6],
            'active': true, 'created_at': at,
          });
          for (final (j, e) in (demo['equipment'] as List).indexed) {
            if ((i + j) % 5 == 4 && i != 0) continue;
            tx.set(_d('equipment', '$code-${e[0]}'), {
              'kvk_id': code, 'name': e[1], 'category': e[2], 'description': e[3], 'daily_rate': e[4], 'total_qty': e[5],
              'max_days': e[6], 'active': true, 'holds': <String, dynamic>{}, 'created_at': at,
            });
          }
          for (final (j, s) in (demo['stock'] as List).indexed) {
            final quantity = i == 0 ? s[3] as num : ((s[3] as num) * ((i + j) % 4) / 2).round();
            final ref = _c('stock_items').doc();
            tx.set(ref, {
              'kvk_id': code, 'type': s[0], 'name': s[1], 'unit': s[2], 'quantity': quantity, 'price_per_unit': s[4],
              'reorder_level': s[5], 'certified': true, 'active': true, 'updated_at': at,
            });
            if (quantity > 0) tx.set(_c('stock_movements').doc(), _movement(ref.id, quantity, 'opening', null, kvk: code));
          }
        });
        made++;
      }
      await _sampleTrainings(code, demo);
    }
    return made;
  }

  Future<void> _sampleTrainings(String code, Map<dynamic, dynamic> demo) async {
    final rows = demo['trainings'] as List;
    if (await _one('trainings', '$code-tr-${rows.first[0]}') != null) return;
    await _write((tx) async {
      for (final r in rows) {
        final start = addDays(todayIST(), r[4] as int);
        tx.set(_d('trainings', '$code-tr-${r[0]}'), {
          'kvk_id': code, 'title': r[1], 'category': r[2], 'audience': r[3], 'description': r[9], 'timing': r[6], 'seats': r[7], 'fee': r[8],
          'start_date': start, 'end_date': addDays(start, (r[5] as int) - 1), 'last_date': addDays(start, -2),
          'venue': 'KVK training hall', 'contact': null, 'documents': demo['documents'], 'steps': demo['steps'],
          'active': true, 'status': 'published', 'review_note': null,
          'form': {'name': 'KVK training application form (PDF)', 'url': '/forms/kvk-training-application-form.pdf'},
          'created_by': me['id'], 'created_at': nowIso(), 'updated_at': nowIso(),
        });
      }
    });
  }
}
