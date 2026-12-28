import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../backend.dart' show Backend, errorText;
import '../i18n.dart';
import '../logic.dart' as l;
import '../main.dart' show backend;
import '../ui.dart';

class Trainings extends StatefulWidget {
  const Trainings({super.key});
  @override
  State<Trainings> createState() => _TrainingsState();
}

class _TrainingsState extends State<Trainings> {
  String _when = 'upcoming';

  @override
  Widget build(BuildContext context) => Live<List<l.Rec>>(
        id: 'trainings',
        open: backend.trainings,
        builder: (context, all, reload) {
          final today = l.todayIST();
          bool over(l.Rec tr) => (tr['end_date'] as String).compareTo(today) < 0;
          final proposals = [for (final tr in all) if (!over(tr) && tr['status'] != 'published') tr];
          final waiting = proposals.where((tr) => tr['status'] == 'proposed').length;
          final rows = switch (_when) {
            'proposals' => proposals,
            'past' => all.where(over).toList(),
            _ => [for (final tr in all) if (!over(tr)) tr],
          }
            ..sort(_when == 'past' ? (a, b) => l.byStart(b, a) : l.byStart);
          return CardList(
            reload: reload,
            header: [
              PageTitle(t('Trainings'), button: t(backend.canEdit ? 'Add training' : 'Propose a training'), onPressed: () => _edit(null)),
              Text(
                  t(backend.canEdit
                      ? 'Trainings you add are published straight away; staff proposals wait for your approval.'
                      : 'Your proposals are published once a KVK manager approves them.'),
                  style: muted),
              Tabs(value: _when, onChange: (v) => setState(() => _when = v), options: [
                ('upcoming', t('Upcoming and running')),
                ('proposals', '${t('Proposals')}${waiting > 0 ? ' ($waiting)' : ''}'),
                ('past', t('Past')),
              ]),
            ],
            count: rows.length,
            card: (i) => _card(rows[i], today),
            empty: t(switch (_when) {
              'past' => 'No past trainings.',
              'proposals' => 'No proposals waiting.',
              _ => 'No upcoming trainings. Add one so farmers can see it.',
            }),
          );
        },
      );

  Widget _card(l.Rec tr, String today) {
    final id = tr['id'] as String, status = tr['status'], start = tr['start_date'] as String, end = tr['end_date'] as String;
    final form = tr['form'] as Map?, fee = (tr['fee'] as num?) ?? 0;
    return Panel(
      faded: tr['active'] != true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(val(tr['title']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        Text([val(tr['category']), val(tr['audience'])].where((x) => x.isNotEmpty).join(' · '), style: muted),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          if (status == 'proposed') Tag(t('Waiting for approval'), C.amber, C.amberL),
          if (status == 'rejected') Tag(t('Sent back'), C.red, C.redL),
          if (start.compareTo(today) <= 0 && end.compareTo(today) >= 0) Tag(t('Running'), C.purple, C.purpleL),
          if (tr['active'] != true) Tag(t('Hidden'), C.grey, C.greyL),
          form == null ? Tag(t('No form'), C.amber, C.amberL) : Tag('✓ ${t('Form')}', C.greenD, C.greenL),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 22, runSpacing: 6, children: [
          Fact(t('Dates'), '${fmtDate(start)}${end == start ? '' : ' – ${fmtDate(end)}'}'),
          Fact(t('Apply by'), tr['last_date'] == null ? '—' : fmtDate(tr['last_date'])),
          Fact(t('Seats'), '${tr['seats'] ?? '—'}'),
          Fact(t('Fee (₹, 0 = free)').split(' (').first, fee == 0 ? t('Free') : inr(fee)),
        ]),
        if (l.blankToNull(tr['timing']) != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${tr['timing']}', style: muted)),
        if (status != 'published' && tr['created_by_name'] != null) Text(t('Proposed by {name}', {'name': tr['created_by_name']}), style: muted),
        if (status == 'rejected' && tr['review_note'] != null)
          Text(t('Manager: {note}', {'note': tr['review_note']}), style: const TextStyle(color: C.red)),
        ButtonRow([
          if (backend.canEdit && status == 'proposed') ...[
            ActionButton(t('Approve'), () => backend.reviewTraining(id, approve: true), primary: true),
            OutlinedButton(onPressed: () => _sendBack(tr), child: Text(t('Send back'))),
          ],
          if (backend.canEdit || status != 'published')
            OutlinedButton(onPressed: () => _edit(tr), child: Text(t(!backend.canEdit && status == 'rejected' ? 'Fix and resubmit' : 'Edit'))),
        ]),
      ]),
    );
  }

  void _sendBack(l.Rec tr) => formSheet(
        context,
        t('Send back: {name}', {'name': val(tr['title'])}),
        danger: true,
        submit: t('Send back to staff'),
        items: [
          F('note', t('What needs to change?'), kind: Kind.lines, required: true, hint: t('e.g. Please change the dates to after the wheat sowing season')),
        ],
        onSubmit: (v) => backend.reviewTraining(tr['id'] as String, approve: false, note: v['note'] as String),
      );

  void _edit(l.Rec? existing) {
    final demo = shared['demo'] as Map;
    final tr = existing ??
        {
          'category': 'Agriculture', 'audience': 'Farmers', 'active': true, 'fee': 0, 'venue': 'KVK training hall',
          'documents': demo['documents'], 'steps': demo['steps'],
        };
    final id = tr['id'] as String?, status = tr['status'], edit = backend.canEdit;
    final form = _FormChoice();
    final max = l.kb(shared['maxFormBytes'] as num);
    String lines(String key) => ((tr[key] as List?) ?? []).join('\n');
    formSheet(
      context,
      t(id != null ? 'Edit training' : edit ? 'Add training' : 'Propose a training'),
      submit: t(edit
          ? (id == null ? 'Publish training' : 'Save training')
          : status == 'rejected'
              ? 'Resubmit for approval'
              : id != null
                  ? 'Save proposal'
                  : 'Send for approval'),
      items: [
        if (!edit) Text(t('A KVK manager will review this before farmers can see it.'), style: muted),
        if (status == 'rejected' && tr['review_note'] != null) ErrorNote(t("Manager's note: {note}", {'note': tr['review_note']})),
        F('title', t('Training title'), initial: tr['title'], required: true, hint: t('e.g. Mushroom cultivation')),
        F('category', t('Category'), kind: Kind.pick, initial: tr['category'], required: true, options: [
          for (final c in shared['trainingCategories'] as List) (c as String, val(c)),
        ]),
        F('audience', t('Who can apply'), initial: tr['audience'], suggestions: (shared['audiences'] as List).cast<String>()),
        F('description', t('About the training'), kind: Kind.lines, initial: tr['description'], hint: t('What farmers will learn, practicals, field visits…')),
        F('start_date', t('Starts on'), kind: Kind.date, initial: tr['start_date'], required: true),
        F('end_date', t('Ends on'), kind: Kind.date, initial: tr['end_date']),
        F('last_date', t('Last date to apply'), kind: Kind.date, initial: tr['last_date']),
        F('timing', t('Daily timing'), initial: tr['timing'], hint: '10:00 AM – 4:00 PM'),
        F('seats', t('Seats'), kind: Kind.whole, initial: tr['seats']),
        F('fee', t('Fee (₹, 0 = free)'), kind: Kind.number, initial: tr['fee']),
        F('venue', t('Venue'), initial: tr['venue']),
        F('contact', t('Contact person / phone'), initial: tr['contact'], hint: t('Dr. Kaur, 98xxxxxx10')),
        F('steps', t('How to apply (one step per line)'), kind: Kind.lines, initial: lines('steps')),
        F('documents', t('Documents to bring (one per line)'), kind: Kind.lines, initial: lines('documents')),
        Text(t('Standard steps and documents are shown to farmers in their own language. Lines you change or add are shown as you type them.'), style: muted),
        _FormPicker(choice: form, current: tr['form'] as Map?, max: max),
        F('form_url', t('…or paste a link to the form'), hint: 'https://drive.google.com/…'),
        F('form_name', t('Link name'), hint: t('Application form (PDF)')),
        F('active', t('Show to farmers'), kind: Kind.check, initial: tr['active']),
      ],
      onSubmit: (v) {
        final url = l.blankToNull(v['form_url']);
        final Object? change = form.file ?? (url != null ? l.checkFormLink(url, v['form_name'] as String?) : form.remove ? 'remove' : null);
        return backend.saveTraining(id, v, change);
      },
      footer: id == null ? null : _Delete(id),
    );
  }
}

class _FormChoice {
  l.FormFile? file;
  bool remove = false;
}

/// The application form that farmers download.
class _FormPicker extends StatefulWidget {
  const _FormPicker({required this.choice, required this.current, required this.max});
  final _FormChoice choice;
  final Map<dynamic, dynamic>? current;
  final String max;
  @override
  State<_FormPicker> createState() => _FormPickerState();
}

class _FormPickerState extends State<_FormPicker> {
  Future<void> _pick() async {
    final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png']);
    if (f == null) return;
    final file = Backend.formFile(f.name, await f.readAsBytes());
    if (mounted) setState(() => widget.choice.file = file);
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.current, file = widget.choice.file;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t('Application form for farmers to download'), style: bold),
        const SizedBox(height: 4),
        if (now != null) Text('${t('Current:')} ${now['name']} (${now['url'] != null ? t('Link') : l.kb((now['size'] as num?) ?? 0)})', style: muted),
        Text(t(now == null ? 'Upload file (PDF, Word or photo, up to {size})' : 'Replace with a file (PDF, Word or photo, up to {size})', {'size': widget.max}),
            style: muted),
        const SizedBox(height: 10),
        ActionButton(t('Choose a file'), _pick),
        if (file != null)
          Row(children: [
            const Icon(Icons.check_circle, color: C.green, size: 20),
            const SizedBox(width: 6),
            Expanded(child: Text('${file.name} (${l.kb(file.size)})')),
            IconButton(icon: const Icon(Icons.close), tooltip: t('Clear'), onPressed: () => setState(() => widget.choice.file = null)),
          ]),
        if (now != null)
          CheckboxListTile(
            value: widget.choice.remove,
            onChanged: (v) => setState(() => widget.choice.remove = v == true),
            title: Text(t('Remove the current form')),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
      ]),
    );
  }
}

class _Delete extends StatefulWidget {
  const _Delete(this.id);
  final String id;
  @override
  State<_Delete> createState() => _DeleteState();
}

class _DeleteState extends State<_Delete> {
  bool _sure = false;
  String? _error;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(children: [
          if (_error != null) ErrorNote(_error!),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: C.red, minimumSize: const Size(64, 44)),
            onPressed: () async {
              if (!_sure) return setState(() => _sure = true);
              try {
                await backend.deleteTraining(widget.id);
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (mounted) setState(() => _error = errorText(e));
              }
            },
            child: Text(t(_sure ? 'Click again to delete for good' : 'Delete training')),
          ),
        ]),
      );
}
