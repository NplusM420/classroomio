-- HomeschoolIO Database Schema
-- AI-Powered Kindergarten Learning Platform

-- Extension for UUID generation
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Families (replaces Organizations)
CREATE TABLE IF NOT EXISTS families (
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
CREATE TABLE IF NOT EXISTS parents (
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
CREATE TABLE IF NOT EXISTS children (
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
CREATE TABLE IF NOT EXISTS learning_domains (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT,
  color_theme VARCHAR(7) DEFAULT '#3B82F6', -- hex color
  icon VARCHAR(50),
  sort_order INTEGER DEFAULT 0,
  active BOOLEAN DEFAULT TRUE
);

-- Learning Modules (replaces Courses)
CREATE TABLE IF NOT EXISTS learning_modules (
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
CREATE TABLE IF NOT EXISTS activities (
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
CREATE TABLE IF NOT EXISTS child_progress (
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
CREATE TABLE IF NOT EXISTS parent_guidance (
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
CREATE TABLE IF NOT EXISTS milestones (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  domain_id UUID REFERENCES learning_domains(id),
  age_range INTEGER[] DEFAULT '{5,6}',
  criteria JSONB, -- conditions to achieve milestone
  badge_url TEXT,
  sort_order INTEGER DEFAULT 0
);

CREATE TABLE IF NOT EXISTS child_milestones (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  child_id UUID REFERENCES children(id) ON DELETE CASCADE,
  milestone_id UUID REFERENCES milestones(id) ON DELETE CASCADE,
  achieved_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  evidence_urls TEXT[],
  parent_notes TEXT,
  UNIQUE(child_id, milestone_id)
);

-- AI Model Configuration (Admin-configurable)
CREATE TABLE IF NOT EXISTS ai_model_config (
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

-- AI Generated Content Tracking
CREATE TABLE IF NOT EXISTS ai_content (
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

-- Cloudinary Asset Management
CREATE TABLE IF NOT EXISTS cloudinary_assets (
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
CREATE TABLE IF NOT EXISTS learning_sessions (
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
('Social-Emotional', 'Sharing, following directions, emotional regulation', '#EF4444', 'heart', 5)
ON CONFLICT (name) DO NOTHING;

-- Insert default AI model configurations
INSERT INTO ai_model_config (task_type, primary_model, fallback_model, temperature, max_tokens) VALUES
('content_generation', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.7, 2000),
('parent_support', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.8, 1000),
('assessment_analysis', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.4, 1500),
('lesson_planning', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.6, 2500),
('creative_content', 'qwen/qwen3-30b-a3b-instruct-2507', 'meta-llama/llama-4-maverick', 0.9, 1500)
ON CONFLICT (task_type) DO NOTHING;

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_children_family_id ON children(family_id);
CREATE INDEX IF NOT EXISTS idx_parents_family_id ON parents(family_id);
CREATE INDEX IF NOT EXISTS idx_child_progress_child_id ON child_progress(child_id);
CREATE INDEX IF NOT EXISTS idx_child_progress_module_id ON child_progress(module_id);
CREATE INDEX IF NOT EXISTS idx_learning_modules_domain_id ON learning_modules(domain_id);
CREATE INDEX IF NOT EXISTS idx_activities_module_id ON activities(module_id);
CREATE INDEX IF NOT EXISTS idx_ai_content_parent_id ON ai_content(parent_id);
CREATE INDEX IF NOT EXISTS idx_ai_model_config_task_type ON ai_model_config(task_type);
CREATE INDEX IF NOT EXISTS idx_cloudinary_assets_public_id ON cloudinary_assets(public_id);
CREATE INDEX IF NOT EXISTS idx_cloudinary_assets_entity ON cloudinary_assets(related_entity_type, related_entity_id);
CREATE INDEX IF NOT EXISTS idx_learning_sessions_child_id ON learning_sessions(child_id);