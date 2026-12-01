import { defineConfig } from 'vite';
import aseLive from 'ase-live';

export default defineConfig({
  base: './',
  server: { host: true, port: 5174, strictPort: true },
  build: { chunkSizeWarningLimit: 3000, sourcemap: false },
  plugins: [aseLive()],
});
