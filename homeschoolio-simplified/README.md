# HomeschoolIO - K-12 AI-Powered Homeschooling Platform

## Overview
HomeschoolIO is a simplified, unified K-12 homeschooling platform that allows families to select grade levels and access age-appropriate curriculum content. Built with SvelteKit, Railway PostgreSQL, and OpenRouter AI.

## Architecture

### Simplified Structure (Stripped from Complex Monorepo)
```
homeschoolio/
├── src/              # Main SvelteKit application
├── static/           # Static assets and images
├── database/         # Database schema and migrations
├── shared/           # Shared utilities and components
├── curriculum/       # Grade-specific curriculum content
│   ├── kindergarten/
│   ├── grade-1/
│   ├── grade-2/
│   └── ...
└── scripts/          # Build and deployment scripts
```

### Key Features
- **Grade-Based Learning**: K-12 curriculum organized by grade level
- **Family-Centric**: Parents manage multiple children's education
- **AI-Powered**: OpenRouter integration for content generation
- **Progress Tracking**: Monitor learning across subjects
- **Railway Deployment**: Production-ready database and hosting

## Database Schema (Already K-12 Ready!)
- **Families** → **Parents** → **Children** structure
- **Grade Levels**: `kindergarten`, `grade-1`, `grade-2`, etc.
- **Learning Domains**: Math, Reading, Science, Social Studies, Art
- **Learning Modules**: Age-appropriate curriculum units
- **Activities**: Individual lessons and exercises
- **Progress Tracking**: Child progress across subjects

## Getting Started

### Prerequisites
- Node.js 18.19+
- Railway account (database hosted)
- OpenRouter API key (AI integration)

### Installation
```bash
npm install
```

### Environment Setup
Create `.env.local` with:
```env
DATABASE_URL=your_railway_postgres_url
OPENROUTER_API_KEY=your_openrouter_key
CLOUDINARY_URL=your_cloudinary_url
```

### Development
```bash
npm run dev
```

### Database Setup
```bash
npm run db:migrate
```

### Production Build
```bash
npm run build
```

## Curriculum Structure
Each grade level contains subjects with structured learning modules:
- Age-appropriate content (e.g., ages 5-6 for kindergarten)
- Learning objectives and materials needed
- Hands-on activities and assessments
- Progressive difficulty levels

## Deployment
Built for Railway deployment with single-app architecture (no monorepo complexity).

## Migration from ClassroomIO
This simplified structure removes:
- ❌ Complex monorepo setup
- ❌ Separate marketing site
- ❌ Multiple backend services
- ❌ Supabase dependencies
- ❌ Unnecessary apps and packages

Keeping only what's needed for K-12 homeschooling education.