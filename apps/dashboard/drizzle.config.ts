import type { Config } from 'drizzle-kit';
import { loadEnv } from 'vite';

// Load environment variables
const env = loadEnv('', process.cwd(), '');

export default {
  schema: './src/lib/database/schema.js',
  out: './drizzle',
  driver: 'pg',
  dbCredentials: {
    connectionString: env.DATABASE_URL || 'postgresql://postgres:password@localhost:5432/homeschoolio_dev'
  },
  verbose: true,
  strict: true
} satisfies Config;