import { vitePreprocess } from '@sveltejs/vite-plugin-svelte';
import adapter from '@sveltejs/adapter-auto';
import path from 'path';

/** @type {import('@sveltejs/kit').Config} */
const config = {
  preprocess: [vitePreprocess({})],
  kit: {
    adapter: adapter(),
    alias: {
      $lib: path.resolve('./src/lib'),
      $database: path.resolve('./database'),
      $shared: path.resolve('./shared'),
      $curriculum: path.resolve('./curriculum'),
      $mail: path.resolve('./src/mail')
    }
  }
};

export default config;