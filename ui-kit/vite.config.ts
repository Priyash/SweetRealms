import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
export default defineConfig({ base: './', plugins: [react()], build: { minify: false, assetsInlineLimit: 0, chunkSizeWarningLimit: 4000, rollupOptions: { output: { format: 'iife',  entryFileNames: 'app.js', assetFileNames: '[name][extname]' } } } })
