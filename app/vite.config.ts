import { resolve } from 'node:path';
import { defineConfig, loadEnv } from 'vite';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '');
  return {
    root: 'web',
    plugins: [tailwindcss()],
    build: {
      outDir: '../dist/web',
      emptyOutDir: true,
      rollupOptions: {
        // One HTML entry per page so each team owns its own files xd
        input: {
          index: resolve(import.meta.dirname, 'web/index.html'),
          agendar: resolve(import.meta.dirname, 'web/agendar.html'),
          comprobante: resolve(import.meta.dirname, 'web/comprobante.html'),
          'mis-citas': resolve(import.meta.dirname, 'web/mis-citas.html'),
        },
      },
    },
    server: { proxy: { '/api': `http://localhost:${env.PORT || 3000}` } },
  };
});
