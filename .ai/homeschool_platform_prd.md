# HomeschoolIO - Kindergarten Platform PRD

## Project Overview

**Product Name:** HomeschoolIO  
**Target Audience:** Parents homeschooling kindergarten-age children (5-6 years old)  
**Base Platform:** ClassroomIO (Fork & Customize)  
**Tech Stack:** SvelteKit + Railway (Postgres) + OpenRouter (AI)

## Foundation Analysis: ClassroomIO

### Current Tech Stack
- **Frontend:** SvelteKit + TailwindCSS
- **Backend:** Supabase (PostgreSQL + Auth + Storage + Edge Functions)
- **AI Integration:** OpenAI (currently integrated)
- **Features:** Course management, assignments, grading, certificates, multi-teacher support, forums

### Key Advantages for Our Use Case
- ✅ Mobile-first design (perfect for busy parents)
- ✅ Existing course management infrastructure
- ✅ AI integration already in place
- ✅ Progress tracking and analytics
- ✅ Open source and self-hostable
- ✅ Modern, maintainable tech stack

## Migration Strategy

### Database Migration: Supabase → Railway
**Why Railway:** Cost efficiency, simpler PostgreSQL management, easier scaling

**Migration Plan:**
1. Extract ClassroomIO's Supabase schema
2. Recreate schema on Railway PostgreSQL
3. Update all database connection strings
4. Migrate auth system to custom implementation or Auth0
5. Replace Supabase Storage with Cloudinary/AWS S3

### AI Integration: OpenAI → OpenRouter
**Why OpenRouter:** Access to multiple models, cost optimization, feature flexibility

**Integration Points:**
- Content generation for lessons
- Assignment creation
- Progress assessment
- Parent guidance suggestions
- Learning path recommendations

## Core Feature Requirements

### 1. Kindergarten-Specific Curriculum Engine

**Learning Domains:**
- **Pre-Literacy:** Letter recognition, phonics, sight words, early reading
- **Early Math:** Numbers 1-20, counting, shapes, patterns, basic addition
- **Science Exploration:** Nature observation, simple experiments, weather
- **Creative Development:** Art, music, dramatic play
- **Social-Emotional:** Sharing, following directions, emotional regulation

**Content Types:**
- Interactive digital lessons (15-20 minutes max)
- Printable worksheets and activities
- Hands-on project guides
- Educational videos (3-5 minutes)
- Simple assessment games

### 2. Parent Dashboard & Guidance System

**Daily Planning Tools:**
- Pre-built lesson plans (flexible scheduling)
- Activity suggestions based on child's interests
- Time management guidance (20-30 min learning blocks)
- Balance recommendations (structured vs. free play)

**Teaching Support:**
- "How to teach this concept" guides
- Troubleshooting common challenges
- Age-appropriate expectations setting
- Positive reinforcement strategies

**Progress Insights:**
- Simple visual progress tracking
- Milestone celebration system
- Areas needing attention alerts
- Development appropriate expectations

### 3. AI-Powered Features (OpenRouter Integration)

**Content Personalization:**
- Adaptive learning paths based on child's pace
- Interest-based activity suggestions
- Difficulty adjustment recommendations

**Parent Support:**
- Instant answers to teaching questions
- Custom activity generation
- Learning objective explanations
- Developmental milestone guidance

**Assessment & Analytics:**
- Learning pattern recognition
- Strength/challenge area identification
- Next steps recommendations
- Parent confidence building

## Technical Implementation Plan

### Phase 1: Foundation Setup (Weeks 1-2)

**Repository Setup:**
```bash
git clone https://github.com/NplusM420/classroomio.git homeschoolio
cd homeschoolio
# Remove git history, start fresh
rm -rf .git
git init
```

**Database Migration:**
1. Set up Railway PostgreSQL instance
2. Export ClassroomIO schema from Supabase
3. Adapt schema for homeschooling context:
   - Rename "courses" to "learning_modules"
   - Add "learning_domains" table
   - Add "child_profiles" table
   - Add "parent_guidance" table
   - Modify user roles (parent/child vs teacher/student)

**Environment Configuration:**
```env
# Railway Database
DATABASE_URL=postgresql://...

# OpenRouter
OPENROUTER_API_KEY=your_key
OPENROUTER_BASE_URL=https://openrouter.ai/api/v1

# Storage (Cloudinary/S3)
STORAGE_PROVIDER=cloudinary
CLOUDINARY_URL=...
```

### Phase 2: Core Adaptations (Weeks 3-4)

**User System Modifications:**
- Replace "Organizations" with "Families"
- Replace "Teachers" with "Parents"
- Replace "Students" with "Children"
- Add child age/grade level tracking
- Simplify user onboarding for parents

**Course System Redesign:**
- Convert course structure to learning modules
- Add kindergarten-specific content types
- Implement age-appropriate UI components
- Add parent-child joint activities

**Navigation & UX:**
- Simplify navigation for non-technical parents
- Add quick-start guided tour
- Implement child-friendly interfaces
- Mobile-first responsive design optimization

### Phase 3: Kindergarten Content Framework (Weeks 5-6)

**Learning Module Structure:**
```
Learning Module
├── Learning Objective
├── Parent Preparation Guide
├── Child Activity (Digital)
├── Extension Activities (Hands-on)
├── Assessment Method
└── Next Steps Suggestions
```

**Content Management System:**
- Standardized lesson templates
- AI-generated content pipeline
- Parent review and approval workflow
- Version control for iterative improvements

**Assessment Integration:**
- Simple progress tracking (visual charts)
- Photo/video portfolio capabilities
- Milestone achievement celebrations
- Parent reflection prompts

### Phase 4: AI Integration (Weeks 7-8)

**OpenRouter Implementation:**
```javascript
// services/openrouter.js
import OpenAI from 'openai';

const openrouter = new OpenAI({
  baseURL: "https://openrouter.ai/api/v1",
  apiKey: process.env.OPENROUTER_API_KEY,
});

export async function generateLessonContent(topic, childAge, interests) {
  const response = await openrouter.chat.completions.create({
    model: "anthropic/claude-3.5-sonnet",
    messages: [
      {
        role: "system",
        content: "You are a kindergarten education specialist..."
      },
      {
        role: "user",
        content: `Create a lesson about ${topic} for a ${childAge}-year-old interested in ${interests}`
      }
    ]
  });
  return response.choices[0].message.content;
}
```

**AI Features Implementation:**
- Lesson content generation
- Parent Q&A chatbot
- Learning path optimization
- Activity recommendations
- Progress analysis

### Phase 5: Parent Tools & Analytics (Weeks 9-10)

**Dashboard Components:**
- Today's learning activities
- Child progress overview
- Upcoming milestones
- Parent confidence meter
- Quick help/tips section

**Analytics System:**
- Learning time tracking
- Engagement pattern analysis
- Skill development progression
- Parent usage insights
- Success metric calculations

## Data Models

### Core Tables

```sql
-- Families (replaces Organizations)
CREATE TABLE families (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(255) NOT NULL,
  timezone VARCHAR(50) DEFAULT 'UTC',
  learning_philosophy TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Parents (replaces Teachers)
CREATE TABLE parents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id UUID REFERENCES families(id),
  email VARCHAR(255) UNIQUE NOT NULL,
  name VARCHAR(255) NOT NULL,
  teaching_confidence INTEGER DEFAULT 3, -- 1-5 scale
  preferred_communication TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Children (replaces Students)
CREATE TABLE children (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id UUID REFERENCES families(id),
  name VARCHAR(255) NOT NULL,
  birth_date DATE NOT NULL,
  grade_level VARCHAR(20) DEFAULT 'kindergarten',
  learning_style TEXT[],
  interests TEXT[],
  special_needs TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Learning Modules (replaces Courses)
CREATE TABLE learning_modules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title VARCHAR(255) NOT NULL,
  domain VARCHAR(100) NOT NULL, -- literacy, math, science, etc.
  age_range INT[] DEFAULT '{5,6}',
  difficulty_level INTEGER DEFAULT 1, -- 1-5
  estimated_duration INTEGER, -- minutes
  learning_objectives TEXT[],
  materials_needed TEXT[],
  content JSONB,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Child Progress Tracking
CREATE TABLE child_progress (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  child_id UUID REFERENCES children(id),
  module_id UUID REFERENCES learning_modules(id),
  status VARCHAR(50) DEFAULT 'not_started', -- not_started, in_progress, completed, mastered
  engagement_level INTEGER, -- 1-5
  completion_date TIMESTAMP,
  parent_notes TEXT,
  evidence_urls TEXT[], -- photos, videos, work samples
  created_at TIMESTAMP DEFAULT NOW()
);

-- Parent Guidance
CREATE TABLE parent_guidance (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  module_id UUID REFERENCES learning_modules(id),
  guidance_type VARCHAR(50), -- preparation, teaching_tips, troubleshooting
  content TEXT NOT NULL,
  difficulty_level INTEGER DEFAULT 1,
  created_at TIMESTAMP DEFAULT NOW()
);
```

## User Experience Flow

### Parent Onboarding
1. **Family Setup:** Basic info, learning philosophy, goals
2. **Child Profile:** Age, interests, learning style assessment
3. **Schedule Preferences:** Daily routine, available time blocks
4. **Guided Tour:** Platform navigation, first lesson walkthrough
5. **Confidence Assessment:** Teaching comfort level, support needs

### Daily Parent Experience
1. **Morning Dashboard:** Today's suggested activities
2. **Lesson Preparation:** 5-minute parent prep guide
3. **Activity Delivery:** Child-led with parent support
4. **Progress Logging:** Quick check-ins, photo uploads
5. **Reflection:** Brief notes, celebration of wins

### Child Learning Experience
1. **Warm-up Activity:** Fun, engaging start (5 min)
2. **Main Learning:** Core concept introduction (10-15 min)
3. **Practice Time:** Hands-on application (10 min)
4. **Creative Extension:** Open-ended exploration (10-20 min)
5. **Share & Celebrate:** Show parent what they learned

## Success Metrics

### Parent Engagement
- Daily platform usage
- Lesson completion rates
- Parent confidence scores
- Support request frequency
- Platform retention rates

### Child Learning
- Skill progression tracking
- Engagement level scores
- Milestone achievement rates
- Portfolio growth
- Learning time consistency

### Platform Performance
- User onboarding completion
- Feature adoption rates
- Content effectiveness scores
- Parent satisfaction ratings
- Technical performance metrics

## Risk Mitigation

### Technical Risks
- **Database Migration:** Thorough testing in staging environment
- **AI Integration:** Fallback content for API failures
- **Performance:** Optimize for mobile-first experience
- **Data Loss:** Comprehensive backup strategies

### Product Risks
- **Content Quality:** Parent review system for AI-generated content
- **Age Appropriateness:** Child development expert validation
- **Parent Overwhelm:** Simplified UI with progressive disclosure
- **Engagement:** Gamification without over-stimulation

### Business Risks
- **Market Fit:** Early parent feedback integration
- **Scaling:** Infrastructure planning for growth
- **Support Load:** Comprehensive help documentation
- **Compliance:** Educational standards alignment

## Next Steps

### Immediate Actions (Week 1)
1. Set up development environment
2. Clone and analyze ClassroomIO codebase
3. Establish Railway PostgreSQL instance
4. Create OpenRouter account and test integration
5. Design initial database schema modifications

### Development Sprints
- **Sprint 1:** Foundation setup and basic adaptations
- **Sprint 2:** Core kindergarten content framework
- **Sprint 3:** AI integration and parent tools
- **Sprint 4:** Testing, optimization, and launch preparation

### Success Gates
- [ ] Successfully migrated core ClassroomIO functionality
- [ ] Created kindergarten-specific learning modules
- [ ] Implemented AI-powered content generation
- [ ] Built intuitive parent dashboard
- [ ] Completed beta testing with 5 families
- [ ] Performance optimized for mobile devices
- [ ] Documentation complete for parent onboarding

This PRD provides a comprehensive roadmap for transforming ClassroomIO into a specialized homeschooling platform for kindergarten families, leveraging modern technologies while maintaining focus on the unique needs of this audience.