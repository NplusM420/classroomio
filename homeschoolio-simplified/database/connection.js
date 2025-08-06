import { drizzle } from 'drizzle-orm/postgres-js';
import postgres from 'postgres';
import { DATABASE_URL } from '$env/static/private';

// Create connection with optimized settings for HomeschoolIO
const client = postgres(DATABASE_URL, {
  max: 10,
  idle_timeout: 20,
  connect_timeout: 10,
  prepare: false
});

export const db = drizzle(client, {
  logger: process.env.NODE_ENV === 'development'
});