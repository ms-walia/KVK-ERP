import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

const page = (file) => fileURLToPath(new URL(file, import.meta.url));

// Local dev only: serve the ERP page for every /erp address, as vercel.json does on the live site.
const erpAddresses = {
  name: 'erp-addresses',
  configureServer(server) {
    server.middlewares.use((req, _res, next) => {
      if (/^\/erp(\/[^.]*)?(\?.*)?$/.test(req.url)) req.url = '/erp/index.html';
      next();
    });
  },
};

// One app, two pages: the farmer site at / and the staff ERP at /erp.
export default defineConfig({
  plugins: [react(), erpAddresses],
  build: { rollupOptions: { input: { farmer: page('index.html'), erp: page('erp/index.html') } } },
  server: { port: 5173, host: true },
});
