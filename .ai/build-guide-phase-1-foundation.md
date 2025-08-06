# HomeschoolIO Build Guide - Phase 1: Foundation Setup

## Overview
This guide covers the initial setup and database migration from ClassroomIO to HomeschoolIO, establishing the foundation for our kindergarten homeschooling platform.

**Duration:** Weeks 1-2  
**Prerequisites:** ClassroomIO repository cloned, Railway account, OpenRouter account

## Step 1: Repository Setup & Environment

### 1.1 Initialize Fresh Repository
```bash
cd classroomio
# Remove existing git history to start fresh
rm -rf .git
git init
git add .
git commit -m "Initial commit: ClassroomIO foundation for HomeschoolIO"
```

### 1.2 Environment Configuration
Create `.env.local` file:
```env
# Railway Database
DATABASE_URL=postgresql://postgres:password@localhost:5432/homeschoolio_dev
RAILWAY_DATABASE_URL=postgresql://...

# OpenRouter AI Configuration
OPENROUTER_API_KEY=your_openrouter_key
OPENROUTER_BASE_URL=https://openrouter.ai/api/v1

# AI Model Configuration (Admin-configurable)
AI_PRIMARY_MODEL=qwen/qwen3-30b-a3b-instruct-2507
AI_FALLBACK_MODEL=meta-llama/llama-4-maverick
AI_MODEL_TEMPERATURE=0.7
AI_MAX_TOKENS=2000

# Cloudinary Configuration (Full integration)
STORAGE_PROVIDER=cloudinary
CLOUDINARY_URL=cloudinary://api_key:api_secret@cloud_name
CLOUDINARY_CLOUD_NAME=your_cloud_name
CLOUDINARY_API_KEY=your_api_key
CLOUDINARY_API_SECRET=your_api_secret
CLOUDINARY_SECURE=true
CLOUDINARY_AUTO_OPTIMIZE=true
CLOUDINARY_QUALITY=auto:best
CLOUDINARY_FETCH_FORMAT=auto

# App Configuration
PUBLIC_APP_NAME=HomeschoolIO
PUBLIC_APP_URL=http://localhost:5173
PUBLIC_ENVIRONMENT=development

# Authentication
JWT_SECRET=your_jwt_secret_key
AUTH_PROVIDER=custom
SESSION_TIMEOUT=604800
```

### 1.3 Package.json Updates
Update package.json name and dependencies:
```json
{
  "name": "homeschoolio",
  "description": "Kindergarten Homeschooling Platform",
  "dependencies": {
    "@sveltejs/kit": "^2.0.0",
    "svelte": "^4.2.7",
    "drizzle-orm": "^0.29.0",
    "postgres": "^3.4.3",
    "openai": "^4.26.0",
    "bcryptjs": "^2.4.3",
    "jsonwebtoken": "^9.0.2",
    "cloudinary": "^1.41.3",
    "@tailwindcss/forms": "^0.5.7",
    "chart.js": "^4.4.1"
  },
  "devDependencies": {
    "drizzle-kit": "^0.20.7",
    "tailwindcss": "^3.4.0",
    "autoprefixer": "^10.4.16",
    "postcss": "^8.4.32",
    "eslint": "^8.56.0",
    "vitest": "^1.2.0"
  },
  "scripts": {
    "dev": "vite dev",
    "build": "vite build",
    "preview": "vite preview",
    "test": "npm run test:unit",
    "test:unit": "vitest",
    "lint": "eslint .",
    "db:migrate": "drizzle-kit push:pg",
    "db:generate": "drizzle-kit generate:pg",
    "db:studio": "drizzle-kit studio",
    "cloudinary:config": "node scripts/cloudinary-setup.js",
    "setup": "npm run db:migrate && npm run cloudinary:config && npm run dev"
  }
}
```

## Step 2: Database Migration Strategy

### 2.1 Railway PostgreSQL Setup
1. Create Railway project: `railway login && railway new`
2. Add PostgreSQL service: `railway add postgresql`
3. Get connection string: `railway variables`
4. Update DATABASE_URL in environment

### 2.2 Schema Analysis & Adaptation Plan

**Current ClassroomIO Schema (Key Tables):**
- `organizations` → `families`
- `users` (teachers/students) → `parents`/`children`
- `courses` → `learning_modules`
- `lessons` → `activities`
- `assignments` → `assessments`
- `enrollments` → `child_progress`

### 2.3 New Schema Implementation
Create `src/lib/database/schema.sql`:
```sql
-- Extension for UUID generation
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Families (replaces Organizations)
CREATE TABLE families (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  timezone VARCHAR(50) DEFAULT 'UTC',
  learning_philosophy TEXT,
  subscription_plan VARCHAR(50) DEFAULT 'free',
  settings JSONB DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Parents (replaces Teachers, subset of users)
CREATE TABLE parents (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  family_id UUID REFERENCES families(id) ON DELETE CASCADE,
  email VARCHAR(255) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  name VARCHAR(255) NOT NULL,
  avatar_url TEXT,
  teaching_confidence INTEGER DEFAULT 3 CHECK (teaching_confidence >= 1 AND teaching_confidence <= 5),
  preferred_communication JSONB DEFAULT '{}',
  onboarding_completed BOOLEAN DEFAULT FALSE,
  last_login TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Children (replaces Students, subset of users)
CREATE TABLE children (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  family_id UUID REFERENCES families(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  avatar_url TEXT,
  birth_date DATE NOT NULL,
  grade_level VARCHAR(20) DEFAULT 'kindergarten',
  learning_style TEXT[] DEFAULT '{}',
  interests TEXT[] DEFAULT '{}',
  special_needs TEXT,
  preferences JSONB DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Learning Domains (new concept)
CREATE TABLE learning_domains (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT,
  color_theme VARCHAR(7) DEFAULT '#3B82F6', -- hex color
  icon VARCHAR(50),
  sort_order INTEGER DEFAULT 0,
  active BOOLEAN DEFAULT TRUE
);

-- Learning Modules (replaces Courses)
CREATE TABLE learning_modules (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title VARCHAR(255) NOT NULL,
  description TEXT,
  domain_id UUID REFERENCES learning_domains(id),
  age_range INTEGER[] DEFAULT '{5,6}',
  difficulty_level INTEGER DEFAULT 1 CHECK (difficulty_level >= 1 AND difficulty_level <= 5),
  estimated_duration INTEGER, -- minutes
  learning_objectives TEXT[],
  materials_needed TEXT[],
  content JSONB,
  thumbnail_url TEXT,
  published BOOLEAN DEFAULT FALSE,
  created_by UUID REFERENCES parents(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Activities (replaces Lessons)
CREATE TABLE activities (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  module_id UUID REFERENCES learning_modules(id) ON DELETE CASCADE,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  activity_type VARCHAR(50) NOT NULL, -- digital, printable, hands_on, video, assessment
  content JSONB,
  resources JSONB DEFAULT '{}',
  sort_order INTEGER DEFAULT 0,
  estimated_duration INTEGER, -- minutes
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Child Progress (replaces Enrollments + partial Assignment submissions)
CREATE TABLE child_progress (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  child_id UUID REFERENCES children(id) ON DELETE CASCADE,
  module_id UUID REFERENCES learning_modules(id) ON DELETE CASCADE,
  activity_id UUID REFERENCES activities(id) ON DELETE CASCADE,
  status VARCHAR(50) DEFAULT 'not_started', -- not_started, in_progress, completed, mastered
  engagement_level INTEGER CHECK (engagement_level >= 1 AND engagement_level <= 5),
  completion_percentage INTEGER DEFAULT 0 CHECK (completion_percentage >= 0 AND completion_percentage <= 100),
  time_spent INTEGER DEFAULT 0, -- minutes
  completion_date TIMESTAMP WITH TIME ZONE,
  parent_notes TEXT,
  evidence_urls TEXT[], -- photos, videos, work samples
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(child_id, module_id, activity_id)
);

-- Parent Guidance (new concept)
CREATE TABLE parent_guidance (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  module_id UUID REFERENCES learning_modules(id) ON DELETE CASCADE,
  activity_id UUID REFERENCES activities(id) ON DELETE CASCADE,
  guidance_type VARCHAR(50) NOT NULL, -- preparation, teaching_tips, troubleshooting, extension
  title VARCHAR(255) NOT NULL,
  content TEXT NOT NULL,
  difficulty_level INTEGER DEFAULT 1 CHECK (difficulty_level >= 1 AND difficulty_level <= 5),
  helpful_votes INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Milestones & Achievements
CREATE TABLE milestones (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  domain_id UUID REFERENCES learning_domains(id),
  age_range INTEGER[] DEFAULT '{5,6}',
  criteria JSONB, -- conditions to achieve milestone
  badge_url TEXT,
  sort_order INTEGER DEFAULT 0
);

CREATE TABLE child_milestones (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  child_id UUID REFERENCES children(id) ON DELETE CASCADE,
  milestone_id UUID REFERENCES milestones(id) ON DELETE CASCADE,
  achieved_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  evidence_urls TEXT[],
  parent_notes TEXT,
  UNIQUE(child_id, milestone_id)
);

-- AI Generated Content Tracking
CREATE TABLE ai_content (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  content_type VARCHAR(50) NOT NULL, -- lesson, activity, guidance, question
  parent_id UUID REFERENCES parents(id),
  child_id UUID REFERENCES children(id),
  prompt TEXT NOT NULL,
  generated_content JSONB NOT NULL,
  model_used VARCHAR(100) DEFAULT 'qwen/qwen3-30b-a3b-instruct-2507',
  fallback_used BOOLEAN DEFAULT FALSE,
  generation_time INTEGER, -- milliseconds
  token_usage JSONB,
  reviewed BOOLEAN DEFAULT FALSE,
  approved BOOLEAN DEFAULT FALSE,
  feedback TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- AI Model Configuration (Admin-configurable)
CREATE TABLE ai_model_config (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  task_type VARCHAR(50) NOT NULL, -- content_generation, parent_support, assessment_analysis
  primary_model VARCHAR(100) NOT NULL DEFAULT 'qwen/qwen3-30b-a3b-instruct-2507',
  fallback_model VARCHAR(100) NOT NULL DEFAULT 'meta-llama/llama-4-maverick',
  temperature DECIMAL(3,2) DEFAULT 0.7,
  max_tokens INTEGER DEFAULT 2000,
  active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Cloudinary Asset Management
CREATE TABLE cloudinary_assets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  public_id VARCHAR(255) NOT NULL UNIQUE,
  asset_type VARCHAR(20) NOT NULL, -- image, video, raw
  resource_type VARCHAR(20) NOT NULL, -- upload, fetch, etc
  format VARCHAR(10),
  version INTEGER,
  width INTEGER,
  height INTEGER,
  bytes INTEGER,
  duration DECIMAL(10,2), -- for videos
  url TEXT NOT NULL,
  secure_url TEXT NOT NULL,
  tags TEXT[],
  context JSONB,
  metadata JSONB,
  folder VARCHAR(255),
  related_entity_type VARCHAR(50), -- child_progress, learning_module, etc
  related_entity_id UUID,
  uploaded_by UUID REFERENCES parents(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Learning Sessions (tracking actual learning time)
CREATE TABLE learning_sessions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  child_id UUID REFERENCES children(id) ON DELETE CASCADE,
  started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  ended_at TIMESTAMP WITH TIME ZONE,
  activities_completed INTEGER DEFAULT 0,
  total_engagement_score DECIMAL(3,2), -- average engagement for session
  parent_notes TEXT,
  session_data JSONB DEFAULT '{}'
);

-- Insert default learning domains
INSERT INTO learning_domains (name, description, color_theme, icon, sort_order) VALUES
('Pre-Literacy', 'Letter recognition, phonics, sight words, early reading skills', '#10B981', 'book-open', 1),
('Early Math', 'Numbers 1-20, counting, shapes, patterns, basic addition', '#3B82F6', 'calculator', 2),
('Science Exploration', 'Nature observation, simple experiments, weather patterns', '#8B5CF6', 'beaker', 3),
('Creative Development', 'Art, music, dramatic play, creative expression', '#F59E0B', 'palette', 4),
('Social-Emotional', 'Sharing, following directions, emotional regulation', '#EF4444', 'heart', 5);

-- Insert default AI model configurations
INSERT INTO ai_model_config (task_type, primary_model, fallback_model, temperature, max_tokens) VALUES
('content_generation', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.7, 2000),
('parent_support', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.8, 1000),
('assessment_analysis', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.4, 1500),
('lesson_planning', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.6, 2500),
('creative_content', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.9, 1500);

-- Create indexes for performance
CREATE INDEX idx_children_family_id ON children(family_id);
CREATE INDEX idx_parents_family_id ON parents(family_id);
CREATE INDEX idx_child_progress_child_id ON child_progress(child_id);
CREATE INDEX idx_child_progress_module_id ON child_progress(module_id);
CREATE INDEX idx_learning_modules_domain_id ON learning_modules(domain_id);
CREATE INDEX idx_activities_module_id ON activities(module_id);
CREATE INDEX idx_ai_content_parent_id ON ai_content(parent_id);
CREATE INDEX idx_ai_model_config_task_type ON ai_model_config(task_type);
CREATE INDEX idx_cloudinary_assets_public_id ON cloudinary_assets(public_id);
CREATE INDEX idx_cloudinary_assets_entity ON cloudinary_assets(related_entity_type, related_entity_id);
CREATE INDEX idx_learning_sessions_child_id ON learning_sessions(child_id);
```

## Step 3: Database Connection Setup

### 3.1 Update Database Configuration
Create `src/lib/database/connection.js`:
```javascript
import { drizzle } from 'drizzle-orm/postgres-js';
import postgres from 'postgres';
import { DATABASE_URL } from '$env/static/private';

// Create connection
const client = postgres(DATABASE_URL, {
  max: 10,
  idle_timeout: 20,
  connect_timeout: 10
});

export const db = drizzle(client);
```

### 3.2 Schema Definitions with Drizzle ORM
Create `src/lib/database/schema.js`:
```javascript
import { pgTable, uuid, varchar, text, timestamp, boolean, integer, jsonb, date, decimal, uniqueIndex } from 'drizzle-orm/pg-core';
import { relations } from 'drizzle-orm';

// Families table
export const families = pgTable('families', {
  id: uuid('id').primaryKey().defaultRandom(),
  name: varchar('name', { length: 255 }).notNull(),
  timezone: varchar('timezone', { length: 50 }).default('UTC'),
  learningPhilosophy: text('learning_philosophy'),
  subscriptionPlan: varchar('subscription_plan', { length: 50 }).default('free'),
  settings: jsonb('settings').default({}),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow(),
  updatedAt: timestamp('updated_at', { withTimezone: true }).defaultNow()
});

// Parents table
export const parents = pgTable('parents', {
  id: uuid('id').primaryKey().defaultRandom(),
  familyId: uuid('family_id').references(() => families.id, { onDelete: 'cascade' }),
  email: varchar('email', { length: 255 }).unique().notNull(),
  passwordHash: varchar('password_hash', { length: 255 }).notNull(),
  name: varchar('name', { length: 255 }).notNull(),
  avatarUrl: text('avatar_url'),
  teachingConfidence: integer('teaching_confidence').default(3),
  preferredCommunication: jsonb('preferred_communication').default({}),
  onboardingCompleted: boolean('onboarding_completed').default(false),
  lastLogin: timestamp('last_login', { withTimezone: true }),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow(),
  updatedAt: timestamp('updated_at', { withTimezone: true }).defaultNow()
});

// AI Model Configuration table
export const aiModelConfig = pgTable('ai_model_config', {
  id: uuid('id').primaryKey().defaultRandom(),
  taskType: varchar('task_type', { length: 50 }).notNull(),
  primaryModel: varchar('primary_model', { length: 100 }).notNull().default('qwen/qwen3-30b-a3b-instruct-2507'),
  fallbackModel: varchar('fallback_model', { length: 100 }).notNull().default('meta-llama/llama-4-maverick'),
  temperature: decimal('temperature', { precision: 3, scale: 2 }).default('0.7'),
  maxTokens: integer('max_tokens').default(2000),
  active: boolean('active').default(true),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow(),
  updatedAt: timestamp('updated_at', { withTimezone: true }).defaultNow()
});

// Cloudinary Assets table
export const cloudinaryAssets = pgTable('cloudinary_assets', {
  id: uuid('id').primaryKey().defaultRandom(),
  publicId: varchar('public_id', { length: 255 }).notNull().unique(),
  assetType: varchar('asset_type', { length: 20 }).notNull(),
  resourceType: varchar('resource_type', { length: 20 }).notNull(),
  format: varchar('format', { length: 10 }),
  version: integer('version'),
  width: integer('width'),
  height: integer('height'),
  bytes: integer('bytes'),
  duration: decimal('duration', { precision: 10, scale: 2 }),
  url: text('url').notNull(),
  secureUrl: text('secure_url').notNull(),
  tags: text('tags').array(),
  context: jsonb('context'),
  metadata: jsonb('metadata'),
  folder: varchar('folder', { length: 255 }),
  relatedEntityType: varchar('related_entity_type', { length: 50 }),
  relatedEntityId: uuid('related_entity_id'),
  uploadedBy: uuid('uploaded_by').references(() => parents.id),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow()
});

// Continue with other table definitions...
// [Additional tables would be defined here following the same pattern]

// Relations
export const familiesRelations = relations(families, ({ many }) => ({
  parents: many(parents),
  children: many(children)
}));

export const parentsRelations = relations(parents, ({ one, many }) => ({
  family: one(families, {
    fields: [parents.familyId],
    references: [families.id]
  }),
  createdModules: many(learningModules),
  uploadedAssets: many(cloudinaryAssets)
}));

export const aiModelConfigRelations = relations(aiModelConfig, ({ many }) => ({
  generatedContent: many(aiContent)
}));

export const cloudinaryAssetsRelations = relations(cloudinaryAssets, ({ one }) => ({
  uploadedBy: one(parents, {
    fields: [cloudinaryAssets.uploadedBy],
    references: [parents.id]
  })
}));

// Continue with other relations...
```

## Step 4: Migration Execution

### 4.1 Run Database Migration
```bash
# Generate migration files
npm run db:generate

# Push schema to database
npm run db:migrate

# Open database studio to verify
npm run db:studio
```

### 4.2 Verify Migration Success
Check that all tables are created:
```sql
-- Connect to Railway database and verify tables
\dt

-- Check sample data insertion
SELECT * FROM learning_domains;
```

## Step 5: Update Application Configuration

### 5.1 Update SvelteKit Configuration
Update `vite.config.js`:
```javascript
import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({
  plugins: [sveltekit()],
  define: {
    global: 'globalThis'
  },
  server: {
    port: 5173
  }
});
```

### 5.2 Update App Configuration
Update `src/app.html`:
```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <link rel="icon" href="%sveltekit.assets%/favicon.ico" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>HomeschoolIO - Kindergarten Learning Platform</title>
  %sveltekit.head%
</head>
<body data-sveltekit-preload-data="hover" class="min-h-screen bg-gradient-to-br from-blue-50 to-purple-50">
  <div style="display: contents">%sveltekit.body%</div>
</body>
</html>
```

## Step 6: Initial Testing & Validation

### 6.1 Test Database Connection
Create `src/routes/api/health/+server.js`:
```javascript
import { db } from '$lib/database/connection.js';
import { families } from '$lib/database/schema.js';
import { json } from '@sveltejs/kit';

export async function GET() {
  try {
    // Test database connection
    const result = await db.select().from(families).limit(1);
    
    return json({
      status: 'healthy',
      database: 'connected',
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    return json({
      status: 'error',
      message: error.message
    }, { status: 500 });
  }
}
```

### 6.2 Test Application Startup
```bash
npm install
npm run dev
```

Visit `http://localhost:5173/api/health` to verify database connection.

## Success Criteria for Phase 1

- ✅ Railway PostgreSQL instance configured
- ✅ Database schema successfully migrated
- ✅ Application connects to new database
- ✅ Environment variables properly configured
- ✅ Health check endpoint returns success
- ✅ No build errors or dependency conflicts

## Next Steps

Upon successful completion of Phase 1:
1. Move to Phase 2: Core Adaptations
2. Begin user system modifications
3. Start course-to-module conversion
4. Implement simplified parent navigation

## Troubleshooting

### Common Issues:
1. **Database Connection Failed**: Verify DATABASE_URL format and Railway service status
2. **Migration Errors**: Check PostgreSQL version compatibility (require 14+)
3. **Environment Variables**: Ensure all required env vars are set in `.env.local`
4. **Build Failures**: Clear node_modules and reinstall dependencies

### Support Resources:
- Railway Documentation: https://docs.railway.app/
- Drizzle ORM Documentation: https://orm.drizzle.team/
- SvelteKit Migration Guide: https://kit.svelte.dev/docs/migrating