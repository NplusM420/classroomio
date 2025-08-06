# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is **HomeschoolIO**, a specialized homeschooling platform for kindergarten-age children (5-6 years old), forked from ClassroomIO. The project targets parents homeschooling kindergarten children and focuses on age-appropriate learning modules across multiple domains.

**Tech Stack:** SvelteKit + Railway (PostgreSQL) + OpenRouter (AI integration)

## Development Status

**Current Status:** Project planning/PRD phase - no actual codebase exists yet.

The repository currently contains only planning documentation:
- `.ai/homeschool_platform_prd.md` - Comprehensive product requirements document
- `.claude/settings.local.json` - Claude Code permissions configuration

## Planned Architecture

Based on the PRD, this will be a fork of ClassroomIO with the following key adaptations:

### Core Modifications
- **User System:** Families → Parents → Children (instead of Organizations → Teachers → Students)
- **Content:** Learning modules focused on kindergarten curriculum domains
- **Database:** Migration from Supabase to Railway PostgreSQL
- **AI Integration:** OpenRouter instead of OpenAI for multi-model access

### Learning Domains
- Pre-Literacy (letters, phonics, sight words)
- Early Math (numbers 1-20, counting, shapes, patterns)
- Science Exploration (nature, simple experiments)
- Creative Development (art, music, dramatic play)
- Social-Emotional (sharing, emotional regulation)

### Key Tables (Planned)
```sql
families (replaces organizations)
parents (replaces teachers) 
children (replaces students)
learning_modules (replaces courses)
child_progress
parent_guidance
```

## Development Commands

**Note:** Since the actual codebase doesn't exist yet, these are planned commands based on the SvelteKit foundation:

```bash
# Setup (once codebase is cloned from ClassroomIO)
npm install
npm run dev

# Testing
npm run test
npm run test:unit

# Building
npm run build
npm run preview

# Database
# Railway PostgreSQL connection via DATABASE_URL
```

## Environment Variables (Planned)

```env
DATABASE_URL=postgresql://... # Railway PostgreSQL
OPENROUTER_API_KEY=your_key
OPENROUTER_BASE_URL=https://openrouter.ai/api/v1
STORAGE_PROVIDER=cloudinary # or S3
CLOUDINARY_URL=...
```

## Next Steps for Development

1. Clone ClassroomIO repository as foundation
2. Set up Railway PostgreSQL instance  
3. Adapt database schema for homeschooling context
4. Implement OpenRouter AI integration
5. Build kindergarten-specific learning modules
6. Create parent-friendly dashboard and tools

## Important Notes

- This is a specialized educational platform focusing on kindergarten curriculum
- Parent experience should be simplified and non-technical
- All content must be age-appropriate for 5-6 year olds
- Mobile-first design is critical for busy parents
- AI-generated content requires parent review workflows