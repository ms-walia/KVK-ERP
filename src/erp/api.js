import { backend } from './firebase.js';

export const setActiveKvk = (id) => backend.setActiveKvk(id);
export const api = (path, opts) => backend(path, opts);

export const inr = (n) => '₹' + Number(n || 0).toLocaleString('en-IN', { maximumFractionDigits: 2 });
