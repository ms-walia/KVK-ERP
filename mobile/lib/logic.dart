// Rules shared with the web ERP (src/shared/backend.js), kept free of Firebase so they are easy to
// test. A change to a rule there has to be made here too.
typedef Rec = Map<String, dynamic>;

class ApiError implements Exception {
  ApiError(this.message);
  final String message;
  @override
  String toString() => message;
}

const offlineMessage = 'No internet connection. Please try again.';

// ---------- dates: KVKs run on Indian time, stored as YYYY-MM-DD ----------
String isoDate(DateTime d) => d.toIso8601String().substring(0, 10);
String todayIST() => isoDate(DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)));
DateTime _utc(String d) => DateTime.parse('${d}T00:00:00Z');
String addDays(String date, int n) => isoDate(_utc(date).add(Duration(days: n)));
int daysInclusive(String a, String b) => _utc(b).difference(_utc(a)).inDays + 1;

/// Same format as JavaScript's toISOString(), which the web ERP stores.
String nowIso() {
  final n = DateTime.now().toUtc();
  return DateTime.fromMillisecondsSinceEpoch(n.millisecondsSinceEpoch, isUtc: true).toIso8601String();
}

/// 5.0 as 5, so whole numbers are shown and stored as whole numbers.
num tidy(num n) => n == n.roundToDouble() ? n.toInt() : n;

/// A number from a form. Null if it is empty or not a number.
num? parseNum(Object? v) {
  if (v is num) return tidy(v);
  final n = num.tryParse('${v ?? ''}'.trim());
  return n == null || !n.isFinite ? null : tidy(n);
}

// ---------- capacity: holds = {bookingId: {qty, s, e}} for approved and issued bookings ----------
typedef DayUse = ({String date, int used, int available});

List<DayUse> usage(Rec equipment, String start, String end, [String? excludeId]) {
  final holds = [
    for (final h in ((equipment['holds'] as Map?) ?? {}).entries)
      if (h.key != excludeId) h.value as Map,
  ];
  final total = equipment['total_qty'] as num;
  return [
    for (var i = 0; i < daysInclusive(start, end); i++)
      () {
        final day = addDays(start, i);
        num used = 0;
        for (final h in holds) {
          if ((h['s'] as String).compareTo(day) <= 0 && (h['e'] as String).compareTo(day) >= 0) used += h['qty'] as num;
        }
        final left = total - used;
        return (date: day, used: used.toInt(), available: left < 0 ? 0 : left.toInt());
      }(),
  ];
}

int minAvail(Rec e, String start, String end, [String? excludeId]) =>
    usage(e, start, end, excludeId).map((d) => d.available).reduce((a, b) => a < b ? a : b);

String stockLevel(Rec s) {
  final q = s['quantity'] as num;
  return q <= 0 ? 'out' : q <= (s['reorder_level'] as num) ? 'low' : 'in';
}

// ---------- form checks ----------
void numOk(Object? v, String name, {bool whole = false, num min = 0}) {
  final n = parseNum(v);
  if (n == null || n < min || (whole && n is! int)) {
    throw ApiError('$name must be ${whole ? 'a whole number' : 'a number'} of at least $min');
  }
}

bool isDate(Object? v) => v is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) && DateTime.tryParse(v) != null && isoDate(_utc(v)) == v;

String? blankToNull(Object? v) {
  final s = '${v ?? ''}'.trim();
  return s.isEmpty ? null : s;
}

/// A picked file, ready to be stored as base64.
typedef FormFile = ({String name, String type, String data, int size});
final _formExt = RegExp(r'\.(pdf|docx?|jpe?g|png)$', caseSensitive: false);

String kb(num bytes) => '${(bytes / 1024).round().clamp(1, 1 << 31)} KB';

void checkFormFile(String name, int size, int max) {
  if (!_formExt.hasMatch(name)) throw ApiError('Upload the form as PDF, Word (DOC/DOCX) or an image (JPG/PNG)');
  if (size > max) {
    throw ApiError('The form must be ${kb(max)} or smaller (this one is ${kb(size)}). Compress the PDF, or paste a link instead.');
  }
}

Rec checkFormLink(String url, String? name) {
  if (!RegExp(r'^(https?://|/)\S+$').hasMatch(url)) throw ApiError('The form link must start with https://');
  final last = url.split('/').last.split('?').first;
  return {'url': url, 'name': blankToNull(name) ?? (last.isEmpty ? 'Application form' : last)};
}

/// Checks a training form and returns the fields to store.
Rec trainingData(Rec f, List<dynamic> categories) {
  final title = '${f['title'] ?? ''}'.trim();
  if (title.length < 3) throw ApiError('Please enter a training title');
  if (!categories.contains(f['category'])) throw ApiError('Choose a category');
  final start = f['start_date'], end = blankToNull(f['end_date']) ?? f['start_date'], last = blankToNull(f['last_date']);
  if (!isDate(start)) throw ApiError('Start date must be a date like 2026-12-01');
  if (!isDate(end)) throw ApiError('End date must be a date like 2026-12-01');
  if ((end as String).compareTo(start as String) < 0) throw ApiError('End date must be on or after the start date');
  if (last != null) {
    if (!isDate(last)) throw ApiError('Last date to apply must be a date like 2026-12-01');
    if (last.compareTo(end) > 0) throw ApiError('Last date to apply must be before the training ends');
  }
  final seats = blankToNull(f['seats']), fee = blankToNull(f['fee']);
  if (seats != null) numOk(seats, 'Seats', whole: true);
  if (fee != null) numOk(fee, 'Fee');
  List<String> lines(Object? v) =>
      '${v ?? ''}'.split('\n').map((x) => x.trim()).where((x) => x.isNotEmpty).take(30).toList();
  return {
    'title': title, 'category': f['category'], 'audience': f['audience'] ?? '', 'description': f['description'] ?? '',
    'start_date': start, 'end_date': end, 'last_date': last, 'timing': f['timing'] ?? '', 'venue': f['venue'] ?? '',
    'contact': f['contact'] ?? '', 'seats': parseNum(seats), 'fee': parseNum(fee) ?? 0,
    'documents': lines(f['documents']), 'steps': lines(f['steps']), 'active': f['active'] == true,
  };
}

// ---------- sorting ----------
int byStart(Rec a, Rec b) {
  final c = (a['start_date'] as String).compareTo(b['start_date'] as String);
  return c != 0 ? c : '${a['title']}'.compareTo('${b['title']}');
}

int byCatName(Rec a, Rec b) {
  final c = '${a['category'] ?? a['type'] ?? ''}'.compareTo('${b['category'] ?? b['type'] ?? ''}');
  return c != 0 ? c : '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase());
}

int activeFirst(Rec a, Rec b) {
  final c = (b['active'] == true ? 1 : 0) - (a['active'] == true ? 1 : 0);
  return c != 0 ? c : byCatName(a, b);
}

int byPlace(Rec a, Rec b) {
  for (final k in ['state', 'district', 'name']) {
    final c = '${a[k]}'.compareTo('${b[k]}');
    if (c != 0) return c;
  }
  return 0;
}
