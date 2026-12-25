import { backend } from './firebase.js';
import { dateText } from '../shared/i18n.js';

const store = {
  get(k) { try { return JSON.parse(localStorage.getItem(k)); } catch { return null; } },
  set(k, v) { try { v == null ? localStorage.removeItem(k) : localStorage.setItem(k, JSON.stringify(v)); } catch { /* ignore */ } },
};
export const prefs = { get: (k, d) => store.get(`kvk-kisan-${k}`) ?? d, set: (k, v) => store.set(`kvk-kisan-${k}`, v) };

export const api = (path, opts) => backend(path, opts);

export const today = () => new Date(Date.now() + 5.5 * 3600000).toISOString().slice(0, 10);
export const addDays = (d, n) => { const x = new Date(d + 'T00:00:00Z'); x.setUTCDate(x.getUTCDate() + n); return x.toISOString().slice(0, 10); };
export const daysBetween = (a, b) => Math.round((Date.parse(b) - Date.parse(a)) / 86400000) + 1;
export const inr = (n) => '₹' + Number(n || 0).toLocaleString('en-IN');
export const fmtDate = dateText;
