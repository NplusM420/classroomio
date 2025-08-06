# HomeschoolIO Platform Architecture Diagram

## System Overview

```mermaid
graph TB
    subgraph "Frontend Layer"
        UI[Mobile-First SvelteKit Frontend]
        Auth[Custom Authentication System]
        Dashboard[Parent Dashboard]
        Child[Child Progress Views]
        Content[Learning Module Interface]
    end

    subgraph "Backend Services"
        API[SvelteKit API Routes]
        AuthService[Auth Service]
        ContentService[Content Template Service]
        AssessmentService[Assessment Builder]
        PortfolioService[Portfolio System]
    end

    subgraph "Database Layer"
        RailwayDB[(Railway PostgreSQL)]
        Families[Families Table]
        Parents[Parents Table]
        Children[Children Table]
        Modules[Learning Modules]
        Activities[Activities Table]
        Assessments[Assessments Table]
        Progress[Progress Tracking]
    end

    subgraph "External Services"
        OpenRouter[OpenRouter AI API]
        Cloudinary[Cloudinary Storage]
        RailwayPlatform[Railway Platform]
    end

    subgraph "Content Generation"
        AIContent[AI Content Generator]
        Templates[Learning Templates]
        Guidance[Parent Guidance Generator]
        Assessment[Assessment Creator]
    end

    %% User Flow
    Parent[Parent User] --> Auth
    Parent --> Dashboard
    ChildUser[Child User] --> Child
    
    %% Authentication Flow
    Auth --> AuthService
    AuthService --> RailwayDB
    AuthService --> Families
    AuthService --> Parents

    %% Content Flow
    Dashboard --> ContentService
    ContentService --> Templates
    ContentService --> AIContent
    AIContent --> OpenRouter
    
    %% Learning Module Creation
    ContentService --> Modules
    Modules --> Activities
    ContentService --> Guidance
    Guidance --> ParentGuidance[Parent Guidance Content]

    %% Assessment Flow
    AssessmentService --> Assessment
    Assessment --> Assessments
    Assessment --> Progress
    
    %% Storage Flow
    PortfolioService --> Cloudinary
    Progress --> RailwayDB
    
    %% AI Integration
    AIContent --> |"Generate Learning Activities"| OpenRouter
    AIContent --> |"Create Assessments"| OpenRouter
    Guidance --> |"Generate Parent Tips"| OpenRouter

    %% Data Relationships
    Families --> |"1:N"| Parents
    Families --> |"1:N"| Children
    Parents --> |"Create"| Modules
    Children --> |"Complete"| Activities
    Children --> |"Tracked in"| Progress
    Modules --> |"Contain"| Activities
    Activities --> |"Assessed via"| Assessments
```

## Detailed Component Architecture

```mermaid
graph LR
    subgraph "Core Platform Components"
        subgraph "User Management"
            UM[User Management]
            Family[Family Structure]
            Parent[Parent Accounts]
            Child[Child Profiles]
        end

        subgraph "Learning Engine"
            LE[Learning Engine]
            Modules[Module Templates]
            Activities[Activity Builder]
            Content[Content Generator]
            Progress[Progress Tracker]
        end

        subgraph "Assessment System"
            AS[Assessment System]
            Builder[Assessment Builder]
            Tracking[Progress Tracking]
            Portfolio[Portfolio System]
        end

        subgraph "AI Services"
            AIS[AI Services]
            Generator[Content Generator]
            Advisor[Parent Advisor]
            Assessor[Auto Assessor]
        end

        subgraph "Infrastructure"
            Inf[Infrastructure]
            Railway[Railway PostgreSQL]
            Storage[Cloudinary Storage]
            Auth[JWT Auth System]
        end
    end

    %% Connections
    UM --> Family
    Family --> Parent
    Family --> Child
    
    LE --> Modules
    Modules --> Activities
    Activities --> Content
    Content --> Progress
    
    AS --> Builder
    Builder --> Tracking
    Tracking --> Portfolio
    
    AIS --> Generator
    AIS --> Advisor
    AIS --> Assessor
    
    Inf --> Railway
    Inf --> Storage
    Inf --> Auth
```

## Data Flow Architecture

```mermaid
sequenceDiagram
    participant P as Parent
    participant F as Frontend
    participant B as Backend API
    participant DB as Database
    participant AI as OpenRouter AI
    participant S as Storage

    P->>F: Login with credentials
    F->>B: POST /api/auth/login
    B->>DB: Verify parent credentials
    DB-->>B: Return parent data & JWT
    B-->>F: Return auth token
    
    P->>F: Create learning module
    F->>B: POST /api/modules/create
    B->>AI: Generate age-appropriate content
    AI-->>B: Return generated activities
    B->>DB: Save module & activities
    DB-->>B: Return created module
    B-->>F: Return module data
    
    P->>F: Start activity with child
    F->>B: POST /api/activities/start
    B->>DB: Create activity session
    DB-->>B: Return session ID
    
    P->>F: Complete activity & upload media
    F->>S: Upload to Cloudinary
    S-->>F: Return media URLs
    F->>B: POST /api/progress/update
    B->>DB: Save progress & media
    B->>AI: Generate next recommendations
    AI-->>B: Return personalized suggestions
    B-->>F: Return updated progress
```

## Technology Stack Visualization

```mermaid
graph TD
    subgraph "Frontend Stack"
        SvelteKit[SvelteKit Framework]
        Tailwind[TailwindCSS]
        Stores[Svelte Stores]
        Forms[Forms & Validation]
    end

    subgraph "Backend Stack"
        SK[SvelteKit Backend]
        Drizzle[Drizzle ORM]
        RailwayDB[(Railway PostgreSQL)]
        JWT[JWT Authentication]
    end

    subgraph "AI Integration"
        OpenRouterAPI[OpenRouter API]
        Models[Multiple AI Models]
        ContentGen[Content Generation]
        AssessmentGen[Assessment Creation]
    end

    subgraph "Storage & Media"
        Cloudinary[Cloudinary CDN]
        Images[Image Storage]
        Videos[Video Storage]
        Documents[Document Storage]
    end

    subgraph "Development Tools"
        Vite[Vite Build Tool]
        Eslint[ESLint]
        Vitest[Vitest Testing]
        RailwayDev[Railway CLI]
    end

    %% Connections
    SvelteKit --> SK
    SK --> Drizzle
    Drizzle --> RailwayDB
    SK --> JWT
    
    SvelteKit --> OpenRouterAPI
    OpenRouterAPI --> Models
    Models --> ContentGen
    Models --> AssessmentGen
    
    SvelteKit --> Cloudinary
    Cloudinary --> Images
    Cloudinary --> Videos
    Cloudinary --> Documents
    
    Vite --> SvelteKit
    Eslint --> SvelteKit
    Vitest --> SvelteKit
    RailwayDev --> RailwayDB
```

## Learning Module Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Template: Select Domain
    Template --> Generation: AI Content Generation
    Generation --> Customization: Parent Customizes
    Customization --> Review: Parent Reviews
    Review --> Approval: Approve Module
    
    Approval --> Scheduled: Schedule Activity
    Scheduled --> Active: Start with Child
    Active --> InProgress: Child Engaging
    InProgress --> Assessment: Activity Complete
    
    Assessment --> Documentation: Record Progress
    Documentation --> Portfolio: Add to Portfolio
    Portfolio --> Analysis: AI Analysis
    Analysis --> Recommendation: Next Activities
    Recommendation --> Scheduled: Schedule Next
    
    Assessment --> Adjustment: Modify Difficulty
    Adjustment --> Customization: Update Module
    
    Review --> Rejected: Needs Changes
    Rejected --> Customization: Revise Content
```

## User Journey Maps

### Parent Journey
```mermaid
journey
    title Parent User Journey
    section Onboarding
      Sign Up: 5: Parent
      Create Family: 5: Parent
      Add Children: 4: Parent
      Set Preferences: 4: Parent
    
    section Learning Setup
      Choose Domain: 5: Parent
      Review Modules: 4: Parent
      Customize Content: 5: Parent
      Schedule Activities: 4: Parent
    
    section Daily Use
      Start Activity: 5: Parent, Child
      Guide Learning: 5: Parent
      Document Progress: 4: Parent
      Upload Media: 3: Parent
    
    section Review & Planning
      View Progress: 5: Parent
      Review Portfolio: 4: Parent
      Plan Next Steps: 5: Parent
      Get AI Suggestions: 5: Parent
```

### Child Learning Journey
```mermaid
journey
    title Child Learning Journey
    section Preparation
      Setup Space: 4: Parent
      Gather Materials: 4: Parent
      Review Activity: 3: Parent
    
    section Learning Activity
      Warm-up: 5: Child
      Main Learning: 5: Child, Parent
      Practice Time: 5: Child
      Creative Extension: 4: Child
    
    section Assessment
      Show Learning: 5: Child
      Get Feedback: 5: Parent
      Celebrate Success: 5: Parent, Child
    
    section Documentation
      Take Photos: 3: Parent
      Record Notes: 4: Parent
      Update Progress: 4: System
```

## System Integration Points

### API Endpoints Overview
```mermaid
graph LR
    subgraph "Authentication"
        POST/auth/login[Login]
        POST/auth/register[Register]
        POST/auth/logout[Logout]
        GET/auth/me[Profile]
    end

    subgraph "Learning Management"
        GET/modules[List Modules]
        POST/modules[Create Module]
        GET/modules/:id[Get Module]
        PUT/modules/:id[Update Module]
        DELETE/modules/:id[Delete Module]
    end

    subgraph "Activity Management"
        GET/activities[List Activities]
        POST/activities[Create Activity]
        GET/activities/:id[Get Activity]
        POST/activities/:id/start[Start Activity]
        POST/activities/:id/complete[Complete Activity]
    end

    subgraph "Assessment & Progress"
        GET/assessments[List Assessments]
        POST/assessments[Create Assessment]
        GET/progress/:childId[Child Progress]
        POST/progress/update[Update Progress]
        GET/portfolio/:childId[Portfolio]
    end

    subgraph "AI Services"
        POST/ai/generate-content[Generate Content]
        POST/ai/assess-progress[Assess Progress]
        POST/ai/recommendations[Get Recommendations]
        POST/ai/parent-guidance[Parent Guidance]
    end

    subgraph "Media Management"
        POST/upload/image[Upload Image]
        POST/upload/video[Upload Video]
        GET/media/:id[Get Media]
        DELETE/media/:id[Delete Media]
    end
```

## Deployment Architecture

```mermaid
graph TD
    subgraph "Development Environment"
        Dev[Developer Machine]
        RailwayDev[Railway Dev Database]
        CloudinaryDev[Cloudinary Dev Storage]
    end

    subgraph "Staging Environment"
        Staging[Staging Server]
        RailwayStaging[Railway Staging Database]
        CloudinaryStaging[Cloudinary Staging Storage]
    end

    subgraph "Production Environment"
        Prod[Production Server]
        RailwayProd[Railway Production Database]
        CloudinaryProd[Cloudinary Production Storage]
    end

    subgraph "CI/CD Pipeline"
        Git[Git Repository]
        Tests[Automated Tests]
        Build[Build Process]
        Deploy[Deployment]
    end

    Dev --> Git
    Git --> Tests
    Tests --> Build
    Build --> Deploy
    Deploy --> Staging
    Deploy --> Prod

    Staging --> RailwayStaging
    Staging --> CloudinaryStaging
    
    Prod --> RailwayProd
    Prod --> CloudinaryProd
```

---

## Key Architecture Decisions

1. **Frontend**: SvelteKit for reactive, mobile-first experience
2. **Backend**: SvelteKit API routes for full-stack integration
3. **Database**: Railway PostgreSQL for cost-effective hosting
4. **AI**: OpenRouter for access to multiple AI models
5. **Storage**: Cloudinary for optimized media handling
6. **Auth**: Custom JWT-based system tailored for family accounts
7. **Content**: AI-generated templates with parent customization
8. **Assessment**: Portfolio-based rather than traditional testing

This architecture supports the unique requirements of homeschooling families while maintaining scalability and cost-effectiveness.
