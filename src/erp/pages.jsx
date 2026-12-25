import React, { useState } from 'react';
import { api, inr } from './api.js';
import { t, val, msg, fmtDate, fmtWeekday } from './i18n.js';
import { useLoad, Badge, Modal, ActionForm, Field, ErrorBox, Loading, Empty, Tabs, ROLE_LABEL } from './ui.jsx';
import { TRAINING_CATEGORIES, MAX_FORM_BYTES } from '../shared/backend.js';
import { DEMO_TRAINING_DOCS, DEMO_TRAINING_STEPS } from '../shared/demo-data.js';

const Stat = ({ label, value, tone, onClick }) => (
  <button className={`stat ${tone || ''}`} onClick={onClick} disabled={!onClick}>
    <div className="stat-v">{value}</div><div className="stat-l">{label}</div>
  </button>
);

// ---------------- Dashboard ----------------
export function Dashboard({ go, kvkKey }) {
  const [d, err] = useLoad('/erp/dashboard', [kvkKey]);
  if (err) return <ErrorBox error={err} />;
  if (!d) return <Loading />;
  if (d.scope === 'national') {
    return (
      <>
        <h2>{t('National overview')}</h2>
        <div className="stats">
          <Stat label={t('Active KVKs')} value={d.kvks} onClick={() => go('kvks')} />
          <Stat label={t('Verified farmers')} value={d.farmers_verified} />
          <Stat label={t('Farmers awaiting verification')} value={d.farmers_pending} tone="warn" />
          <Stat label={t('Booking requests')} value={d.bookings_requested} tone="warn" />
          <Stat label={t('Equipment out now')} value={d.equipment_out} />
          <Stat label={t('Rental income this month')} value={inr(d.revenue_month)} />
        </div>
        <div className="card">
          <h3>{t('KVKs by state')}</h3>
          <table><tbody>{d.by_state.map((s) => <tr key={s.state}><td>{val(s.state)}</td><td className="num">{s.kvks}</td></tr>)}</tbody></table>
          <p className="muted">{t('Choose a KVK in the top bar to manage its inventory and bookings.')}</p>
        </div>
      </>
    );
  }
  return (
    <>
      <h2>{val(d.kvk.name)} <span className="muted small">{val(d.kvk.district)}, {val(d.kvk.state)}</span></h2>
      <div className="stats">
        <Stat label={t('Booking requests to review')} value={d.bookings_requested} tone={d.bookings_requested ? 'warn' : ''} onClick={() => go('bookings')} />
        <Stat label={t('Farmers to verify')} value={d.farmers_pending} tone={d.farmers_pending ? 'warn' : ''} onClick={() => go('farmers')} />
        {d.trainings_proposed > 0 && <Stat label={t('Training proposals to approve')} value={d.trainings_proposed} tone="warn" onClick={() => go('trainings')} />}
        <Stat label={t('Equipment out now')} value={d.equipment_out} onClick={() => go('equipment')} />
        <Stat label={t('Overdue returns')} value={d.overdue} tone={d.overdue ? 'bad' : ''} onClick={() => go('bookings')} />
        <Stat label={t('Verified farmers')} value={d.farmers_verified} />
        <Stat label={t('Rental income this month')} value={inr(d.revenue_month)} />
      </div>
      <div className="grid2">
        <div className="card">
          <h3>{t('Due for pickup')}</h3>
          {d.today_pickups.length ? <MiniList rows={d.today_pickups} date="start_date" /> : <Empty>{t('No pickups due.')}</Empty>}
        </div>
        <div className="card">
          <h3>{t('Due back')}</h3>
          {d.today_returns.length ? <MiniList rows={d.today_returns} date="end_date" /> : <Empty>{t('Nothing due back.')}</Empty>}
        </div>
        <div className="card">
          <h3>{t('Low or out of stock')}</h3>
          {d.low_stock.length ? (
            <table><tbody>{d.low_stock.map((s) => (
              <tr key={s.id}><td>{val(s.name)}</td><td className="num">{s.quantity} {val(s.unit)}</td><td><Badge s={s.quantity <= 0 ? 'out' : 'low'} /></td></tr>
            ))}</tbody></table>
          ) : <Empty>{t('All stock above reorder level.')}</Empty>}
        </div>
      </div>
    </>
  );
}
const MiniList = ({ rows, date }) => (
  <table><tbody>{rows.map((r) => (
    <tr key={r.id}><td>{val(r.equipment_name)}{r.qty > 1 ? ` ×${r.qty}` : ''}</td><td>{r.farmer_name}<div className="muted small">{r.phone}</div></td><td>{fmtDate(r[date])}</td></tr>
  ))}</tbody></table>
);

// ---------------- Bookings ----------------
export function Bookings({ kvkKey }) {
  const [tab, setTab] = useState('active');
  const [rows, err, reload] = useLoad(`/erp/bookings?status=${tab}`, [kvkKey]);
  const [dialog, setDialog] = useState(null);
  const [rowErr, setRowErr] = useState(null);
  const today = new Date(Date.now() + 5.5 * 3600000).toISOString().slice(0, 10);

  const act = async (b, action, body) => {
    setRowErr(null);
    try { await api(`/erp/bookings/${b.id}/${action}`, { method: 'POST', body }); setDialog(null); reload(); }
    catch (e) { if (dialog) throw e; setRowErr(t('Booking {ref}: {error}', { ref: b.ref, error: msg(e.message) })); }
  };

  return (
    <>
      <h2>{t('Equipment bookings')}</h2>
      <Tabs value={tab} onChange={setTab} options={[['active', t('Active')], ['requested', t('Requests')], ['issued', t('Out now')], ['returned', t('Returned')], ['rejected', t('Rejected')], ['cancelled', t('Cancelled')]]} />
      <ErrorBox error={err || rowErr} />
      {!rows ? <Loading /> : !rows.length ? <Empty>{t('No bookings here.')}</Empty> : (
        <div className="card flush"><table className="table">
          <thead><tr><th>#</th><th>{t('Farmer')}</th><th>{t('Equipment')}</th><th>{t('Dates')}</th><th className="num">{t('Amount')}</th><th>{t('Status')}</th><th></th></tr></thead>
          <tbody>{rows.map((b) => (
            <tr key={b.id}>
              <td className="muted small">{b.ref}</td>
              <td>{b.farmer_name}<div className="muted small">{b.phone} · {b.village}</div></td>
              <td>{val(b.equipment_name)}{b.qty > 1 ? ` ×${b.qty}` : ''}{b.farmer_note && <div className="muted small">“{b.farmer_note}”</div>}</td>
              <td>{fmtDate(b.start_date)} – {fmtDate(b.end_date)}
                {b.status === 'issued' && b.end_date < today && <div className="badge b-rejected">{t('Overdue')}</div>}
              </td>
              <td className="num">{inr(b.amount)}</td>
              <td><Badge s={b.status} />
                {b.status === 'requested' && <div className={`small ${b.available >= b.qty ? 'ok' : 'bad'}`}>{b.available >= b.qty ? t('{n} free on these dates', { n: b.available }) : t('Clashes with approved booking')}</div>}
                {b.staff_note && <div className="muted small">{b.staff_note}</div>}
              </td>
              <td className="actions">
                {b.status === 'requested' && <>
                  <button className="primary sm" onClick={() => act(b, 'approve')} disabled={b.available < b.qty}>{t('Approve')}</button>
                  <button className="sm" onClick={() => setDialog({ b, kind: 'reject' })}>{t('Reject')}</button>
                </>}
                {b.status === 'approved' && <>
                  <button className="primary sm" onClick={() => act(b, 'issue')}>{t('Hand over')}</button>
                  <button className="sm" onClick={() => setDialog({ b, kind: 'reject' })}>{t('Cancel')}</button>
                </>}
                {b.status === 'issued' && <button className="primary sm" onClick={() => setDialog({ b, kind: 'return' })}>{t('Mark returned')}</button>}
              </td>
            </tr>
          ))}</tbody>
        </table></div>
      )}
      {dialog?.kind === 'reject' && (
        <Modal title={t('Reject booking {ref}', { ref: dialog.b.ref })} onClose={() => setDialog(null)}>
          <ActionForm danger submitLabel={t('Reject booking')} onSubmit={(f) => act(dialog.b, 'reject', f)}>
            <Field label={t('Reason (shown to the farmer)')}><textarea name="note" required rows={3} placeholder={t('e.g. Machine under repair, please book after 5 Dec')} /></Field>
          </ActionForm>
        </Modal>
      )}
      {dialog?.kind === 'return' && (
        <Modal title={t('Return: {name}', { name: val(dialog.b.equipment_name) })} onClose={() => setDialog(null)}>
          <ActionForm submitLabel={t('Confirm return')} onSubmit={(f) => act(dialog.b, 'return', f)}>
            <Field label={t('Condition')}>
              <select name="condition" defaultValue="good"><option value="good">{t('Good')}</option><option value="minor_damage">{t('Minor damage')}</option><option value="damaged">{t('Damaged, needs repair')}</option></select>
            </Field>
            <Field label={t('Note (optional)')}><input name="note" /></Field>
          </ActionForm>
        </Modal>
      )}
    </>
  );
}

// ---------------- Equipment ----------------
const CATEGORIES = ['Tractor', 'Tillage', 'Sowing', 'Transplanting', 'Land preparation', 'Plant protection', 'Harvesting', 'Livestock', 'Irrigation', 'Testing', 'Other'];

export function Equipment({ kvkKey, canEdit }) {
  const [rows, err, reload] = useLoad('/erp/equipment', [kvkKey]);
  const [edit, setEdit] = useState(null);
  const [cal, setCal] = useState(null);
  const save = async (f) => {
    const body = { ...f, daily_rate: Number(f.daily_rate), total_qty: Number(f.total_qty), max_days: Number(f.max_days), active: f.active === 'on' };
    if (edit.id) await api(`/erp/equipment/${edit.id}`, { method: 'PUT', body });
    else await api('/erp/equipment', { method: 'POST', body });
    setEdit(null); reload();
  };
  return (
    <>
      <div className="row"><h2>{t('Rental equipment')}</h2>{canEdit && <button className="primary" onClick={() => setEdit({ active: 1, total_qty: 1, max_days: 3, daily_rate: 0 })}>+ {t('Add equipment')}</button>}</div>
      <ErrorBox error={err} />
      {!rows ? <Loading /> : !rows.length ? <Empty>{t('No equipment yet. Add the machines this KVK rents out.')}</Empty> : (
        <div className="card flush"><table className="table">
          <thead><tr><th>{t('Equipment')}</th><th>{t('Category')}</th><th className="num">{t('Rate / day')}</th><th className="num">{t('Units')}</th><th className="num">{t('Free today')}</th><th className="num">{t('Out')}</th><th></th></tr></thead>
          <tbody>{rows.map((e) => (
            <tr key={e.id} className={e.active ? '' : 'inactive'}>
              <td><b>{val(e.name)}</b>{!e.active && <span className="badge b-cancelled">{t('Hidden')}</span>}<div className="muted small">{val(e.description)}</div></td>
              <td>{val(e.category)}</td>
              <td className="num">{inr(e.daily_rate)}</td>
              <td className="num">{e.total_qty}</td>
              <td className="num"><b className={e.available_today ? 'ok' : 'bad'}>{e.available_today}</b></td>
              <td className="num">{e.out_now}{e.pending_requests > 0 && <div className="small warn">{t('{n} req.', { n: e.pending_requests })}</div>}</td>
              <td className="actions"><button className="sm" onClick={() => setCal(e)}>{t('Calendar')}</button>{canEdit && <button className="sm" onClick={() => setEdit(e)}>{t('Edit')}</button>}</td>
            </tr>
          ))}</tbody>
        </table></div>
      )}
      {edit && (
        <Modal title={edit.id ? t('Edit {name}', { name: val(edit.name) }) : t('Add equipment')} onClose={() => setEdit(null)}>
          <ActionForm onSubmit={save}>
            <Field label={t('Name')}><input name="name" defaultValue={edit.name} required /></Field>
            <Field label={t('Category')}><select name="category" defaultValue={edit.category || 'Tillage'}>{CATEGORIES.map((c) => <option key={c} value={c}>{val(c)}</option>)}</select></Field>
            <Field label={t('Description')}><input name="description" defaultValue={edit.description || ''} /></Field>
            <div className="grid3">
              <Field label={t('Rent per day (₹)')}><input name="daily_rate" type="number" min="0" step="1" defaultValue={edit.daily_rate} required /></Field>
              <Field label={t('Units owned')}><input name="total_qty" type="number" min="0" step="1" defaultValue={edit.total_qty} required /></Field>
              <Field label={t('Max days per booking')}><input name="max_days" type="number" min="1" step="1" defaultValue={edit.max_days} required /></Field>
            </div>
            <label className="check"><input type="checkbox" name="active" defaultChecked={!!edit.active} /> {t('Show to farmers')}</label>
          </ActionForm>
        </Modal>
      )}
      {cal && <CalendarModal equipment={cal} onClose={() => setCal(null)} />}
    </>
  );
}

function CalendarModal({ equipment, onClose }) {
  const [d, err] = useLoad(`/erp/equipment/${equipment.id}/calendar`);
  return (
    <Modal title={t('{name}: next 14 days', { name: val(equipment.name) })} onClose={onClose}>
      <ErrorBox error={err} />
      {!d ? <Loading /> : <>
        <div className="cal">{d.days.map((x) => (
          <div key={x.date} className={`cal-day ${x.available === 0 ? 'full' : x.used ? 'part' : ''}`}>
            <div className="small">{fmtWeekday(x.date)}</div>
            <b>{fmtDate(x.date)}</b>
            <div className="small">{t('{n}/{total} free', { n: x.available, total: d.equipment.total_qty })}</div>
          </div>
        ))}</div>
        <h4>{t('Bookings in this period')}</h4>
        {d.bookings.length ? <table><tbody>{d.bookings.map((b) => (
          <tr key={b.id}><td>{fmtDate(b.start_date)} – {fmtDate(b.end_date)}</td><td>{b.farmer_name}{b.qty > 1 ? ` ×${b.qty}` : ''}</td><td><Badge s={b.status} /></td></tr>
        ))}</tbody></table> : <Empty>{t('None.')}</Empty>}
      </>}
    </Modal>
  );
}

// ---------------- Stock ----------------
const TYPE_LABEL = { feed: 'Feed', fertilizer: 'Fertilizer', seed: 'Seed', other: 'Other' };

export function Stock({ kvkKey, canEdit }) {
  const [type, setType] = useState('');
  const [rows, err, reload] = useLoad(`/erp/stock${type ? `?type=${type}` : ''}`, [kvkKey]);
  const [edit, setEdit] = useState(null);
  const [adjust, setAdjust] = useState(null);
  const [history, setHistory] = useState(null);

  const save = async (f) => {
    const body = { ...f, price_per_unit: Number(f.price_per_unit), reorder_level: Number(f.reorder_level), certified: f.certified === 'on', active: f.active === 'on' };
    if (edit.id) { delete body.quantity; await api(`/erp/stock/${edit.id}`, { method: 'PUT', body }); }
    else await api('/erp/stock', { method: 'POST', body: { ...body, quantity: Number(f.quantity) } });
    setEdit(null); reload();
  };
  const doAdjust = async (f) => {
    const sign = ['received'].includes(f.reason) ? 1 : f.reason === 'correction' && f.direction === 'add' ? 1 : -1;
    await api(`/erp/stock/${adjust.item.id}/adjust`, { method: 'POST', body: { change: sign * Math.abs(Number(f.qty)), reason: f.reason, note: f.note } });
    setAdjust(null); reload();
  };

  return (
    <>
      <div className="row"><h2>{t('Feeds, fertilizers and seeds')}</h2>{canEdit && <button className="primary" onClick={() => setEdit({ type: type || 'feed', unit: 'kg', quantity: 0, price_per_unit: 0, reorder_level: 0, certified: 1, active: 1 })}>+ {t('Add item')}</button>}</div>
      <Tabs value={type} onChange={setType} options={[['', t('All')], ['feed', t('Feeds')], ['fertilizer', t('Fertilizers')], ['seed', t('Seeds')], ['other', t('Other')]]} />
      <ErrorBox error={err} />
      {!rows ? <Loading /> : !rows.length ? <Empty>{t('No items.')}</Empty> : (
        <div className="card flush"><table className="table">
          <thead><tr><th>{t('Item')}</th><th>{t('Type')}</th><th className="num">{t('In stock')}</th><th className="num">{t('Price')}</th><th>{t('Level')}</th><th></th></tr></thead>
          <tbody>{rows.map((s) => {
            const level = s.quantity <= 0 ? 'out' : s.quantity <= s.reorder_level ? 'low' : 'in';
            return (
              <tr key={s.id} className={s.active ? '' : 'inactive'}>
                <td><b>{val(s.name)}</b>{s.certified ? <span className="badge b-verified">{t('KVK certified')}</span> : null}</td>
                <td>{t(TYPE_LABEL[s.type])}</td>
                <td className="num"><b>{s.quantity}</b> {val(s.unit)}<div className="muted small">{t('reorder at {n}', { n: s.reorder_level })}</div></td>
                <td className="num">{inr(s.price_per_unit)}/{val(s.unit)}</td>
                <td><Badge s={level} /></td>
                <td className="actions">
                  <button className="primary sm" onClick={() => setAdjust({ item: s, mode: 'in' })}>+ {t('Receive')}</button>
                  <button className="sm" onClick={() => setAdjust({ item: s, mode: 'out' })}>− {t('Issue')}</button>
                  <button className="sm ghost" onClick={() => setHistory(s)}>{t('History')}</button>
                  {canEdit && <button className="sm ghost" onClick={() => setEdit(s)}>{t('Edit')}</button>}
                </td>
              </tr>
            );
          })}</tbody>
        </table></div>
      )}
      {edit && (
        <Modal title={edit.id ? t('Edit {name}', { name: val(edit.name) }) : t('Add stock item')} onClose={() => setEdit(null)}>
          <ActionForm onSubmit={save}>
            <Field label={t('Name')}><input name="name" defaultValue={edit.name} required /></Field>
            <div className="grid3">
              <Field label={t('Type')}><select name="type" defaultValue={edit.type}>{Object.entries(TYPE_LABEL).map(([v, l]) => <option key={v} value={v}>{t(l)}</option>)}</select></Field>
              <Field label={t('Unit')}><input name="unit" defaultValue={edit.unit} required placeholder={t('kg, packet, litre')} /></Field>
              {!edit.id && <Field label={t('Opening quantity')}><input name="quantity" type="number" min="0" step="any" defaultValue={0} /></Field>}
            </div>
            <div className="grid3">
              <Field label={t('Price per unit (₹)')}><input name="price_per_unit" type="number" min="0" step="any" defaultValue={edit.price_per_unit} /></Field>
              <Field label={t('Reorder level')}><input name="reorder_level" type="number" min="0" step="any" defaultValue={edit.reorder_level} /></Field>
            </div>
            <label className="check"><input type="checkbox" name="certified" defaultChecked={!!edit.certified} /> {t('KVK certified')}</label>
            <label className="check"><input type="checkbox" name="active" defaultChecked={!!edit.active} /> {t('Show to farmers')}</label>
          </ActionForm>
        </Modal>
      )}
      {adjust && (
        <Modal title={t(adjust.mode === 'in' ? 'Receive: {name}' : 'Issue: {name}', { name: val(adjust.item.name) })} onClose={() => setAdjust(null)}>
          <p className="muted">{t('Current stock: {n} {unit}', { n: adjust.item.quantity, unit: val(adjust.item.unit) })}</p>
          <ActionForm onSubmit={doAdjust} submitLabel={adjust.mode === 'in' ? t('Add to stock') : t('Remove from stock')}>
            <Field label={t('Quantity ({unit})', { unit: val(adjust.item.unit) })}><input name="qty" type="number" min="0.01" step="any" required autoFocus /></Field>
            <Field label={t('Reason')}>
              {adjust.mode === 'in'
                ? <select name="reason"><option value="received">{t('Received / produced')}</option></select>
                : <select name="reason"><option value="sold">{t('Sold to farmer')}</option><option value="issued">{t('Issued for demo / training')}</option><option value="damaged">{t('Damaged / expired')}</option><option value="correction">{t('Stock count correction')}</option></select>}
            </Field>
            <Field label={t('Note (optional)')}><input name="note" placeholder={t('e.g. invoice no., farmer name')} /></Field>
          </ActionForm>
        </Modal>
      )}
      {history && <HistoryModal item={history} onClose={() => setHistory(null)} />}
    </>
  );
}

const REASON_LABEL = {
  opening: 'Opening stock', received: 'Received / produced', sold: 'Sold to farmer', issued: 'Issued for demo / training',
  damaged: 'Damaged / expired', correction: 'Stock count correction',
};

function HistoryModal({ item, onClose }) {
  const [rows, err] = useLoad(`/erp/stock/${item.id}/movements`);
  return (
    <Modal title={t('Stock history: {name}', { name: val(item.name) })} onClose={onClose}>
      <ErrorBox error={err} />
      {!rows ? <Loading /> : !rows.length ? <Empty>{t('No movements yet.')}</Empty> : (
        <table><thead><tr><th>{t('When')}</th><th>{t('Change')}</th><th>{t('Reason')}</th><th>{t('By')}</th></tr></thead><tbody>{rows.map((m) => (
          <tr key={m.id}><td className="small">{m.created_at.slice(0, 16)}</td><td className={m.change > 0 ? 'ok' : 'bad'}>{m.change > 0 ? '+' : ''}{m.change} {val(item.unit)}</td><td>{t(REASON_LABEL[m.reason] || m.reason)}{m.note && <div className="muted small">{m.note}</div>}</td><td className="small">{m.user_name}</td></tr>
        ))}</tbody></table>
      )}
    </Modal>
  );
}

// ---------------- Farmers ----------------
export function Farmers({ kvkKey }) {
  const [tab, setTab] = useState('pending');
  const [q, setQ] = useState('');
  const [rows, err, reload] = useLoad(`/erp/farmers?status=${tab}&q=${encodeURIComponent(q)}`, [kvkKey]);
  const [reject, setReject] = useState(null);
  const [rowErr, setRowErr] = useState(null);
  const verify = async (f, decision, note) => {
    await api(`/erp/farmers/${f.id}/verify`, { method: 'POST', body: { decision, note } });
    setReject(null); reload();
  };
  return (
    <>
      <div className="row"><h2>{t('Farmers')}</h2><input className="search" placeholder={t('Search name, phone, village')} value={q} onChange={(e) => setQ(e.target.value)} /></div>
      <Tabs value={tab} onChange={setTab} options={[['pending', t('Needs verification')], ['verified', t('Verified')], ['rejected', t('Rejected')], ['', t('All')]]} />
      <ErrorBox error={err || rowErr} />
      {!rows ? <Loading /> : !rows.length ? <Empty>{t('No farmers here.')}</Empty> : (
        <div className="card flush"><table className="table">
          <thead><tr><th>{t('Farmer')}</th><th>{t('Village')}</th><th>{t('ID')}</th><th className="num">{t('Land')}</th><th className="num">{t('Bookings')}</th><th>{t('Status')}</th><th></th></tr></thead>
          <tbody>{rows.map((f) => (
            <tr key={f.id}>
              <td><b>{f.name || '—'}</b><div className="muted small">{f.phone}</div></td>
              <td>{f.village}</td>
              <td className="small">{f.id_type ? val(f.id_type) : t('ID')} ••••{f.id_last4 || '????'}</td>
              <td className="num">{f.land_acres != null ? t('{n} ac', { n: f.land_acres }) : '—'}</td>
              <td className="num">{f.bookings}</td>
              <td><Badge s={f.status} />{f.status_note && <div className="muted small">{f.status_note}</div>}</td>
              <td className="actions">
                {f.status !== 'verified' && f.status !== 'new' && <button className="primary sm" onClick={() => verify(f, 'verified').catch((e) => setRowErr(e.message))}>{t('Verify')}</button>}
                {f.status !== 'rejected' && f.status !== 'new' && <button className="sm" onClick={() => setReject(f)}>{f.status === 'verified' ? t('Revoke') : t('Reject')}</button>}
              </td>
            </tr>
          ))}</tbody>
        </table></div>
      )}
      <p className="muted small">{t("Check the farmer's Aadhaar or land record in person before verifying. Only verified farmers can book equipment.")}</p>
      {reject && (
        <Modal title={t('Reject {name}', { name: reject.name })} onClose={() => setReject(null)}>
          <ActionForm danger submitLabel={t('Reject')} onSubmit={(f) => verify(reject, 'rejected', f.note)}>
            <Field label={t('Reason (shown to the farmer)')}><textarea name="note" rows={3} required placeholder={t('e.g. Please visit the KVK with your Aadhaar card')} /></Field>
          </ActionForm>
        </Modal>
      )}
    </>
  );
}

// ---------------- KVKs (admin) ----------------
export function Kvks({ onPick }) {
  const [q, setQ] = useState('');
  const [demoMsg, setDemoMsg] = useState(null);
  const [rows, err, reload] = useLoad(`/erp/kvks?q=${encodeURIComponent(q)}`);
  const [edit, setEdit] = useState(null);
  const save = async (f) => {
    const body = { ...f, active: f.active === 'on' };
    if (edit.id) await api(`/erp/kvks/${edit.id}`, { method: 'PUT', body });
    else await api('/erp/kvks', { method: 'POST', body });
    setEdit(null); reload();
  };
  return (
    <>
      <div className="row"><h2>{t('KVKs')}</h2><input className="search" placeholder={t('Search')} value={q} onChange={(e) => setQ(e.target.value)} />
        <button onClick={async () => { setDemoMsg(t('Loading…')); try { const r = await api('/erp/demo-data', { method: 'POST' }); setDemoMsg(t('Added {n} sample KVKs', { n: r.kvks_created })); reload(); } catch (e) { setDemoMsg(msg(e.message)); } }}>{t('Load sample KVKs')}</button>
        <button className="primary" onClick={() => setEdit({ active: 1 })}>+ {t('Add KVK')}</button></div>
      {demoMsg && <p className="muted small">{demoMsg}</p>}
      <ErrorBox error={err} />
      {!rows ? <Loading /> : (
        <div className="card flush"><table className="table">
          <thead><tr><th>{t('Code')}</th><th>{t('Name')}</th><th>{t('District, State')}</th><th>{t('Host institution')}</th><th className="num">{t('Farmers')}</th><th className="num">{t('Equipment')}</th><th></th></tr></thead>
          <tbody>{rows.map((k) => (
            <tr key={k.id} className={k.active ? '' : 'inactive'}>
              <td className="muted">{k.code}</td><td><b>{val(k.name)}</b><div className="muted small">{k.phone}</div></td><td>{val(k.district)}, {val(k.state)}</td>
              <td className="small">{k.host_institution}</td><td className="num">{k.farmers}</td><td className="num">{k.equipment}</td>
              <td className="actions"><button className="primary sm" onClick={() => onPick(k.id)}>{t('Open')}</button><button className="sm" onClick={() => setEdit(k)}>{t('Edit')}</button></td>
            </tr>
          ))}</tbody>
        </table></div>
      )}
      {edit && (
        <Modal title={edit.id ? t('Edit {name}', { name: val(edit.name) }) : t('Add KVK')} onClose={() => setEdit(null)}>
          <ActionForm onSubmit={save}>
            <div className="grid3">
              <Field label={t('Code')}><input name="code" defaultValue={edit.code} required placeholder="PB-LDH" /></Field>
              <Field label={t('State')}><input name="state" defaultValue={edit.state} required /></Field>
              <Field label={t('District')}><input name="district" defaultValue={edit.district} required /></Field>
            </div>
            <Field label={t('Name')}><input name="name" defaultValue={edit.name} required /></Field>
            <Field label={t('Address')}><input name="address" defaultValue={edit.address || ''} /></Field>
            <div className="grid3">
              <Field label={t('Phone')}><input name="phone" defaultValue={edit.phone || ''} /></Field>
              <Field label={t('Host institution')}><input name="host_institution" defaultValue={edit.host_institution || ''} /></Field>
            </div>
            <label className="check"><input type="checkbox" name="active" defaultChecked={!!edit.active} /> {t('Active')}</label>
          </ActionForm>
        </Modal>
      )}
    </>
  );
}

// ---------------- Staff ----------------
export function Staff({ kvkKey, isAdmin }) {
  const [rows, err, reload] = useLoad('/erp/users', [kvkKey]);
  const [adding, setAdding] = useState(false);
  const toggle = async (u) => { await api(`/erp/users/${u.id}`, { method: 'PUT', body: { active: !u.active } }); reload(); };
  return (
    <>
      <div className="row"><h2>{t('Staff accounts')}</h2><button className="primary" onClick={() => setAdding(true)}>+ {t('Add staff')}</button></div>
      <ErrorBox error={err} />
      {!rows ? <Loading /> : (
        <div className="card flush"><table className="table">
          <thead><tr><th>{t('Name')}</th><th>{t('Email')}</th><th>{t('Role')}</th><th></th></tr></thead>
          <tbody>{rows.map((u) => (
            <tr key={u.id} className={u.active ? '' : 'inactive'}>
              <td>{u.name}</td><td>{u.email}</td><td>{t(ROLE_LABEL[u.role])}</td>
              <td className="actions">{(isAdmin || u.role === 'staff') && <button className="sm" onClick={() => toggle(u)}>{u.active ? t('Deactivate') : t('Activate')}</button>}</td>
            </tr>
          ))}</tbody>
        </table></div>
      )}
      {adding && (
        <Modal title={t('Add staff account')} onClose={() => setAdding(false)}>
          <ActionForm onSubmit={async (f) => { await api('/erp/users', { method: 'POST', body: f }); setAdding(false); reload(); }}>
            <Field label={t('Name')}><input name="name" required /></Field>
            <Field label={t('Email')}><input name="email" type="email" required /></Field>
            <Field label={t('Temporary password (8+ characters)')}><input name="password" type="text" minLength={8} required /></Field>
            <Field label={t('Role')}>
              <select name="role" defaultValue="staff">
                <option value="staff">{t('Staff (bookings, stock movements, verification)')}</option>
                {isAdmin && <option value="manager">{t('KVK manager (also edits catalogue and staff)')}</option>}
                {isAdmin && <option value="admin">{t('National admin')}</option>}
              </select>
            </Field>
          </ActionForm>
        </Modal>
      )}
    </>
  );
}

// ---------------- Trainings ----------------
// Staff publish training programmes; farmers see them in the KVK Kisan app, download the
// application form and register in person at the KVK office.
const AUDIENCES = ['Farmers', 'Farm women', 'Rural youth', 'Farmers and rural youth', 'Students', 'Extension workers', 'Anyone interested'];

const readFileBase64 = (file) => new Promise((resolve, reject) => {
  const r = new FileReader();
  r.onload = () => resolve(String(r.result).split(',')[1] || '');
  r.onerror = () => reject(new Error('Could not read the file'));
  r.readAsDataURL(file);
});
const kb = (n) => `${Math.max(1, Math.round(n / 1024))} KB`;

const TR_STATUS = { proposed: ['Waiting for approval', 'b-requested'], rejected: ['Sent back', 'b-rejected'] };

export function Trainings({ kvkKey, canEdit }) {
  const [when, setWhen] = useState('upcoming');
  const [rows, err, reload] = useLoad(`/erp/trainings?when=${when}`, [kvkKey]);
  const [proposals, , reloadProposals] = useLoad('/erp/trainings?when=proposals', [kvkKey]);
  const [edit, setEdit] = useState(null);
  const [sendBack, setSendBack] = useState(null);
  const [rowErr, setRowErr] = useState(null);
  const refresh = () => { reload(); reloadProposals(); };
  const approve = async (tr) => {
    setRowErr(null);
    try { await api(`/erp/trainings/${tr.id}/approve`, { method: 'POST' }); refresh(); } catch (e) { setRowErr(`${val(tr.title)}: ${msg(e.message)}`); }
  };
  const waiting = (proposals || []).filter((tr) => tr.status === 'proposed').length;
  const today = new Date(Date.now() + 5.5 * 3600000).toISOString().slice(0, 10);
  const blank = () => ({ category: 'Agriculture', audience: 'Farmers', active: true, documents: DEMO_TRAINING_DOCS, steps: DEMO_TRAINING_STEPS, venue: 'KVK training hall' });
  return (
    <>
      <div className="row"><h2>{t('Trainings')}</h2><button className="primary" onClick={() => setEdit(blank())}>+ {canEdit ? t('Add training') : t('Propose a training')}</button></div>
      <p className="muted">{t('Farmers see published trainings in the KVK Kisan app with the timings, how to apply, the documents to bring and the application form to download. Registration happens at the KVK office.')}{' '}
        {canEdit ? t('Trainings you add are published straight away; staff proposals wait for your approval.') : t('Your proposals are published once a KVK manager approves them.')}</p>
      <Tabs value={when} onChange={setWhen} options={[['upcoming', t('Upcoming and running')], ['proposals', `${t('Proposals')}${waiting ? ` (${waiting})` : ''}`], ['past', t('Past')]]} />
      <ErrorBox error={err || rowErr} />
      {!rows ? <Loading /> : !rows.length ? <Empty>{when === 'past' ? t('No past trainings.') : when === 'proposals' ? t('No proposals waiting.') : t('No upcoming trainings. Add one so farmers can see it.')}</Empty> : (
        <div className="card flush"><table className="table">
          <thead><tr><th>{t('Training')}</th><th>{t('Dates and timing')}</th><th>{t('Apply by')}</th><th className="num">{t('Seats')}</th><th>{t('Form')}</th><th></th></tr></thead>
          <tbody>{rows.map((tr) => (
            <tr key={tr.id} className={tr.active ? '' : 'inactive'}>
              <td><b>{val(tr.title)}</b>{!tr.active && <span className="badge b-cancelled">{t('Hidden')}</span>}
                {TR_STATUS[tr.status] && <span className={`badge ${TR_STATUS[tr.status][1]}`}>{t(TR_STATUS[tr.status][0])}</span>}
                <div className="muted small">{val(tr.category)}{tr.audience ? ` · ${val(tr.audience)}` : ''}</div>
                {tr.status !== 'published' && tr.created_by_name && <div className="muted small">{t('Proposed by {name}', { name: tr.created_by_name })}</div>}
                {tr.status === 'rejected' && tr.review_note && <div className="small bad">{t('Manager: {note}', { note: tr.review_note })}</div>}</td>
              <td>{fmtDate(tr.start_date)}{tr.end_date !== tr.start_date ? ` – ${fmtDate(tr.end_date)}` : ''}
                {tr.start_date <= today && tr.end_date >= today && <span className="badge b-issued">{t('Running')}</span>}
                <div className="muted small">{tr.timing}</div></td>
              <td>{tr.last_date ? <span className={tr.last_date < today ? 'muted' : ''}>{fmtDate(tr.last_date)}</span> : <span className="muted">—</span>}</td>
              <td className="num">{tr.seats ?? '—'}{tr.fee ? <div className="muted small">{inr(tr.fee)}</div> : <div className="muted small">{t('Free')}</div>}</td>
              <td>{tr.form ? <span className="ok small">✓ {tr.form.url ? t('Link') : kb(tr.form.size || 0)}</span> : <span className="warn small">{t('No form')}</span>}
                <div className="muted small">{t('{n} documents', { n: (tr.documents || []).length })}</div></td>
              <td className="actions">
                {canEdit && tr.status === 'proposed' && <>
                  <button className="primary sm" onClick={() => approve(tr)}>{t('Approve')}</button>
                  <button className="sm" onClick={() => setSendBack(tr)}>{t('Send back')}</button>
                </>}
                {(canEdit || tr.status !== 'published') && <button className="sm" onClick={() => setEdit(tr)}>{canEdit ? t('Edit') : tr.status === 'rejected' ? t('Fix and resubmit') : t('Edit')}</button>}
              </td>
            </tr>
          ))}</tbody>
        </table></div>
      )}
      {edit && <TrainingModal training={edit} canEdit={canEdit} onClose={() => setEdit(null)} onSaved={() => { setEdit(null); refresh(); }} />}
      {sendBack && (
        <Modal title={t('Send back: {name}', { name: val(sendBack.title) })} onClose={() => setSendBack(null)}>
          <ActionForm danger submitLabel={t('Send back to staff')} onSubmit={async (f) => {
            await api(`/erp/trainings/${sendBack.id}/reject`, { method: 'POST', body: f }); setSendBack(null); refresh();
          }}>
            <Field label={t('What needs to change?')}><textarea name="note" required rows={3} placeholder={t('e.g. Please change the dates to after the wheat sowing season')} /></Field>
          </ActionForm>
        </Modal>
      )}
    </>
  );
}

function TrainingModal({ training: tr, canEdit, onClose, onSaved }) {
  const [delErr, setDelErr] = useState(null);
  const [sure, setSure] = useState(false);
  const save = async (f) => {
    const body = {
      title: f.title, category: f.category, audience: f.audience, description: f.description,
      start_date: f.start_date, end_date: f.end_date || f.start_date, timing: f.timing, last_date: f.last_date,
      venue: f.venue, seats: f.seats, fee: f.fee, contact: f.contact, documents: f.documents, steps: f.steps,
      active: f.active === 'on',
    };
    const file = f.form_file instanceof File && f.form_file.size ? f.form_file : null;
    if (file) {
      if (file.size > MAX_FORM_BYTES) throw new Error(`The form must be ${kb(MAX_FORM_BYTES)} or smaller (this one is ${kb(file.size)}). Compress the PDF, or paste a link instead.`);
      body.form_file = { name: file.name, type: file.type, data: await readFileBase64(file) };
    } else if (f.form_url?.trim()) {
      body.form_url = f.form_url.trim(); body.form_name = f.form_name;
    } else if (f.remove_form === 'on') body.remove_form = true;
    if (tr.id) await api(`/erp/trainings/${tr.id}`, { method: 'PUT', body });
    else await api('/erp/trainings', { method: 'POST', body });
    onSaved();
  };
  const del = async () => {
    if (!sure) return setSure(true);
    try { await api(`/erp/trainings/${tr.id}`, { method: 'DELETE' }); onSaved(); } catch (e) { setDelErr(e.message); }
  };
  return (
    <Modal title={tr.id ? t('Edit training') : canEdit ? t('Add training') : t('Propose a training')} onClose={onClose}>
      {!canEdit && <p className="muted small">{t('A KVK manager will review this before farmers can see it.')}</p>}
      {tr.status === 'rejected' && tr.review_note && <div className="error">{t("Manager's note: {note}", { note: tr.review_note })}</div>}
      <ActionForm onSubmit={save} submitLabel={canEdit ? (tr.id ? t('Save training') : t('Publish training')) : tr.status === 'rejected' ? t('Resubmit for approval') : tr.id ? t('Save proposal') : t('Send for approval')}>
        <Field label={t('Training title')}><input name="title" defaultValue={tr.title || ''} required placeholder={t('e.g. Mushroom cultivation')} /></Field>
        <div className="grid2f">
          <Field label={t('Category')}><select name="category" defaultValue={tr.category}>{TRAINING_CATEGORIES.map((c) => <option key={c} value={c}>{val(c)}</option>)}</select></Field>
          <Field label={t('Who can apply')}><input name="audience" list="audiences" defaultValue={tr.audience || ''} /></Field>
        </div>
        <datalist id="audiences">{AUDIENCES.map((a) => <option key={a} value={a}>{val(a)}</option>)}</datalist>
        <Field label={t('About the training')}><textarea name="description" rows={3} defaultValue={tr.description || ''} placeholder={t('What farmers will learn, practicals, field visits…')} /></Field>
        <div className="grid3">
          <Field label={t('Starts on')}><input name="start_date" type="date" defaultValue={tr.start_date || ''} required /></Field>
          <Field label={t('Ends on')}><input name="end_date" type="date" defaultValue={tr.end_date || ''} /></Field>
          <Field label={t('Last date to apply')}><input name="last_date" type="date" defaultValue={tr.last_date || ''} /></Field>
        </div>
        <div className="grid3">
          <Field label={t('Daily timing')}><input name="timing" defaultValue={tr.timing || ''} placeholder="10:00 AM – 4:00 PM" /></Field>
          <Field label={t('Seats')}><input name="seats" type="number" min="0" step="1" defaultValue={tr.seats ?? ''} /></Field>
          <Field label={t('Fee (₹, 0 = free)')}><input name="fee" type="number" min="0" step="1" defaultValue={tr.fee ?? 0} /></Field>
        </div>
        <div className="grid2f">
          <Field label={t('Venue')}><input name="venue" defaultValue={tr.venue || ''} /></Field>
          <Field label={t('Contact person / phone')}><input name="contact" defaultValue={tr.contact || ''} placeholder={t('Dr. Kaur, 98xxxxxx10')} /></Field>
        </div>
        <Field label={t('How to apply (one step per line)')}><textarea name="steps" rows={5} defaultValue={(tr.steps || []).join('\n')} /></Field>
        <Field label={t('Documents to bring (one per line)')}><textarea name="documents" rows={5} defaultValue={(tr.documents || []).join('\n')} /></Field>
        <p className="muted small">{t('Standard steps and documents are shown to farmers in their own language. Lines you change or add are shown as you type them.')}</p>
        <fieldset className="formbox">
          <legend>{t('Application form for farmers to download')}</legend>
          {tr.form && <p className="small">{t('Current:')} <b>{tr.form.name}</b> {tr.form.url ? `(${t('Link')})` : `(${kb(tr.form.size || 0)})`}</p>}
          <Field label={t(tr.form ? 'Replace with a file (PDF, Word or photo, up to {size})' : 'Upload file (PDF, Word or photo, up to {size})', { size: kb(MAX_FORM_BYTES) })}>
            <input name="form_file" type="file" accept=".pdf,.doc,.docx,.jpg,.jpeg,.png,application/pdf,image/*" />
          </Field>
          <div className="grid2f">
            <Field label={t('…or paste a link to the form')}><input name="form_url" type="url" placeholder="https://drive.google.com/…" /></Field>
            <Field label={t('Link name')}><input name="form_name" placeholder={t('Application form (PDF)')} /></Field>
          </div>
          {tr.form && <label className="check"><input type="checkbox" name="remove_form" /> {t('Remove the current form')}</label>}
        </fieldset>
        <label className="check"><input type="checkbox" name="active" defaultChecked={tr.active !== false} /> {t('Show to farmers')}</label>
      </ActionForm>
      {tr.id && <div className="modal-foot">
        {delErr && <div className="error">{msg(delErr)}</div>}
        <button className="danger sm" onClick={del}>{sure ? t('Click again to delete for good') : t('Delete training')}</button>
      </div>}
    </Modal>
  );
}
