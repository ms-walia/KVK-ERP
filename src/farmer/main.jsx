import React from 'react';
import { createRoot } from 'react-dom/client';
import App from './App.jsx';
import './styles.css';

// Some hosts send every unknown address to this page. Pass ERP links such as /erp/bookings on to the ERP.
const erpPage = location.pathname.match(/^\/erp\/(.+?)\/?$/)?.[1];
if (erpPage) location.replace(`/erp/#${erpPage}`);
else {
  // The installed farmer app covers only /kisan. If it covered /, phones would open the ERP inside it as "KVK Kisan".
  if (!/^\/kisan\/?$/.test(location.pathname)) history.replaceState(null, '', `/kisan${location.search}${location.hash}`);
  createRoot(document.getElementById('root')).render(<App />);
}
if ('serviceWorker' in navigator && import.meta.env.PROD) navigator.serviceWorker.register('/sw.js').catch(() => {});
