import { pgTable, uuid, varchar, text, timestamp, boolean, integer, jsonb, date, decimal, uniqueIndex } from 'drizzle-orm/pg-core';
import { relations } from 'drizzle-orm';

// Families table (replaces Organizations)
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

// Parents table (replaces Teachers)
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

// Children table (replaces Students)
export const children = pgTable('children', {
  id: uuid('id').primaryKey().defaultRandom(),
  familyId: uuid('family_id').references(() => families.id, { onDelete: 'cascade' }),
  name: varchar('name', { length: 255 }).notNull(),
  avatarUrl: text('avatar_url'),
  birthDate: date('birth_date').notNull(),
  gradeLevel: varchar('grade_level', { length: 20 }).default('kindergarten'),
  learningStyle: text('learning_style').array().default([]),
  interests: text('interests').array().default([]),
  specialNeeds: text('special_needs'),
  preferences: jsonb('preferences').default({}),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow(),
  updatedAt: timestamp('updated_at', { withTimezone: true }).defaultNow()
});

// Learning Domains table
export const learningDomains = pgTable('learning_domains', {
  id: uuid('id').primaryKey().defaultRandom(),
  name: varchar('name', { length: 100 }).notNull().unique(),
  description: text('description'),
  colorTheme: varchar('color_theme', { length: 7 }).default('#3B82F6'),
  icon: varchar('icon', { length: 50 }),
  sortOrder: integer('sort_order').default(0),
  active: boolean('active').default(true)
});

// Learning Modules table (replaces Courses)
export const learningModules = pgTable('learning_modules', {
  id: uuid('id').primaryKey().defaultRandom(),
  title: varchar('title', { length: 255 }).notNull(),
  description: text('description'),
  domainId: uuid('domain_id').references(() => learningDomains.id),
  ageRange: integer('age_range').array().default([5, 6]),
  difficultyLevel: integer('difficulty_level').default(1),
  estimatedDuration: integer('estimated_duration'), // minutes
  learningObjectives: text('learning_objectives').array().default([]),
  materialsNeeded: text('materials_needed').array().default([]),
  content: jsonb('content'),
  thumbnailUrl: text('thumbnail_url'),
  published: boolean('published').default(false),
  createdBy: uuid('created_by').references(() => parents.id),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow(),
  updatedAt: timestamp('updated_at', { withTimezone: true }).defaultNow()
});

// Activities table (replaces Lessons)
export const activities = pgTable('activities', {
  id: uuid('id').primaryKey().defaultRandom(),
  moduleId: uuid('module_id').references(() => learningModules.id, { onDelete: 'cascade' }),
  title: varchar('title', { length: 255 }).notNull(),
  description: text('description'),
  activityType: varchar('activity_type', { length: 50 }).notNull(), // digital, printable, hands_on, video, assessment
  content: jsonb('content'),
  resources: jsonb('resources').default({}),
  sortOrder: integer('sort_order').default(0),
  estimatedDuration: integer('estimated_duration'), // minutes
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow(),
  updatedAt: timestamp('updated_at', { withTimezone: true }).defaultNow()
});

// Child Progress table (replaces Enrollments + Assignment submissions)
export const childProgress = pgTable('child_progress', {
  id: uuid('id').primaryKey().defaultRandom(),
  childId: uuid('child_id').references(() => children.id, { onDelete: 'cascade' }),
  moduleId: uuid('module_id').references(() => learningModules.id, { onDelete: 'cascade' }),
  activityId: uuid('activity_id').references(() => activities.id, { onDelete: 'cascade' }),
  status: varchar('status', { length: 50 }).default('not_started'), // not_started, in_progress, completed, mastered
  engagementLevel: integer('engagement_level'), // 1-5 scale
  completionPercentage: integer('completion_percentage').default(0),
  timeSpent: integer('time_spent').default(0), // minutes
  completionDate: timestamp('completion_date', { withTimezone: true }),
  parentNotes: text('parent_notes'),
  evidenceUrls: text('evidence_urls').array().default([]), // photos, videos, work samples
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow(),
  updatedAt: timestamp('updated_at', { withTimezone: true }).defaultNow()
}, (table) => ({
  uniqueChildModuleActivity: uniqueIndex('unique_child_module_activity').on(
    table.childId, 
    table.moduleId, 
    table.activityId
  )
}));

// Parent Guidance table
export const parentGuidance = pgTable('parent_guidance', {
  id: uuid('id').primaryKey().defaultRandom(),
  moduleId: uuid('module_id').references(() => learningModules.id, { onDelete: 'cascade' }),
  activityId: uuid('activity_id').references(() => activities.id, { onDelete: 'cascade' }),
  guidanceType: varchar('guidance_type', { length: 50 }).notNull(), // preparation, teaching_tips, troubleshooting, extension
  title: varchar('title', { length: 255 }).notNull(),
  content: text('content').notNull(),
  difficultyLevel: integer('difficulty_level').default(1),
  helpfulVotes: integer('helpful_votes').default(0),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow(),
  updatedAt: timestamp('updated_at', { withTimezone: true }).defaultNow()
});

// Milestones table
export const milestones = pgTable('milestones', {
  id: uuid('id').primaryKey().defaultRandom(),
  name: varchar('name', { length: 255 }).notNull(),
  description: text('description'),
  domainId: uuid('domain_id').references(() => learningDomains.id),
  ageRange: integer('age_range').array().default([5, 6]),
  criteria: jsonb('criteria'), // conditions to achieve milestone
  badgeUrl: text('badge_url'),
  sortOrder: integer('sort_order').default(0)
});

// Child Milestones table
export const childMilestones = pgTable('child_milestones', {
  id: uuid('id').primaryKey().defaultRandom(),
  childId: uuid('child_id').references(() => children.id, { onDelete: 'cascade' }),
  milestoneId: uuid('milestone_id').references(() => milestones.id, { onDelete: 'cascade' }),
  achievedAt: timestamp('achieved_at', { withTimezone: true }).defaultNow(),
  evidenceUrls: text('evidence_urls').array().default([]),
  parentNotes: text('parent_notes')
}, (table) => ({
  uniqueChildMilestone: uniqueIndex('unique_child_milestone').on(
    table.childId,
    table.milestoneId
  )
}));

// AI Model Configuration table (Admin-configurable)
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

// AI Generated Content Tracking
export const aiContent = pgTable('ai_content', {
  id: uuid('id').primaryKey().defaultRandom(),
  contentType: varchar('content_type', { length: 50 }).notNull(), // lesson, activity, guidance, question
  parentId: uuid('parent_id').references(() => parents.id),
  childId: uuid('child_id').references(() => children.id),
  prompt: text('prompt').notNull(),
  generatedContent: jsonb('generated_content').notNull(),
  modelUsed: varchar('model_used', { length: 100 }).default('qwen/qwen3-30b-a3b-instruct-2507'),
  fallbackUsed: boolean('fallback_used').default(false),
  generationTime: integer('generation_time'), // milliseconds
  tokenUsage: jsonb('token_usage'),
  reviewed: boolean('reviewed').default(false),
  approved: boolean('approved').default(false),
  feedback: text('feedback'),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow()
});

// Cloudinary Assets Management
export const cloudinaryAssets = pgTable('cloudinary_assets', {
  id: uuid('id').primaryKey().defaultRandom(),
  publicId: varchar('public_id', { length: 255 }).notNull().unique(),
  assetType: varchar('asset_type', { length: 20 }).notNull(), // image, video, raw
  resourceType: varchar('resource_type', { length: 20 }).notNull(), // upload, fetch, etc
  format: varchar('format', { length: 10 }),
  version: integer('version'),
  width: integer('width'),
  height: integer('height'),
  bytes: integer('bytes'),
  duration: decimal('duration', { precision: 10, scale: 2 }), // for videos
  url: text('url').notNull(),
  secureUrl: text('secure_url').notNull(),
  tags: text('tags').array().default([]),
  context: jsonb('context'),
  metadata: jsonb('metadata'),
  folder: varchar('folder', { length: 255 }),
  relatedEntityType: varchar('related_entity_type', { length: 50 }), // child_progress, learning_module, etc
  relatedEntityId: uuid('related_entity_id'),
  uploadedBy: uuid('uploaded_by').references(() => parents.id),
  createdAt: timestamp('created_at', { withTimezone: true }).defaultNow()
});

// Learning Sessions (tracking actual learning time)
export const learningSessions = pgTable('learning_sessions', {
  id: uuid('id').primaryKey().defaultRandom(),
  childId: uuid('child_id').references(() => children.id, { onDelete: 'cascade' }),
  startedAt: timestamp('started_at', { withTimezone: true }).defaultNow(),
  endedAt: timestamp('ended_at', { withTimezone: true }),
  activitiesCompleted: integer('activities_completed').default(0),
  totalEngagementScore: decimal('total_engagement_score', { precision: 3, scale: 2 }),
  parentNotes: text('parent_notes'),
  sessionData: jsonb('session_data').default({})
});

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
  uploadedAssets: many(cloudinaryAssets),
  aiContent: many(aiContent)
}));

export const childrenRelations = relations(children, ({ one, many }) => ({
  family: one(families, {
    fields: [children.familyId],
    references: [families.id]
  }),
  progress: many(childProgress),
  milestones: many(childMilestones),
  sessions: many(learningSessions)
}));

export const learningDomainsRelations = relations(learningDomains, ({ many }) => ({
  modules: many(learningModules),
  milestones: many(milestones)
}));

export const learningModulesRelations = relations(learningModules, ({ one, many }) => ({
  domain: one(learningDomains, {
    fields: [learningModules.domainId],
    references: [learningDomains.id]
  }),
  activities: many(activities),
  progress: many(childProgress),
  guidance: many(parentGuidance),
  createdBy: one(parents, {
    fields: [learningModules.createdBy],
    references: [parents.id]
  })
}));

export const activitiesRelations = relations(activities, ({ one, many }) => ({
  module: one(learningModules, {
    fields: [activities.moduleId],
    references: [learningModules.id]
  }),
  progress: many(childProgress),
  guidance: many(parentGuidance)
}));

export const childProgressRelations = relations(childProgress, ({ one }) => ({
  child: one(children, {
    fields: [childProgress.childId],
    references: [children.id]
  }),
  module: one(learningModules, {
    fields: [childProgress.moduleId],
    references: [learningModules.id]
  }),
  activity: one(activities, {
    fields: [childProgress.activityId],
    references: [activities.id]
  })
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