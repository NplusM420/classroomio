# HomeschoolIO Build Guide - Phase 2: Core Adaptations

## Overview
This guide covers adapting ClassroomIO's core systems for homeschooling families, including user system modifications, course-to-module conversion, and parent-friendly UX improvements.

**Duration:** Weeks 3-4  
**Prerequisites:** Phase 1 completed, database migrated successfully

## Step 1: User System Modifications

### 1.1 Authentication System Overhaul

Replace Supabase auth with custom implementation:

Create `src/lib/auth/auth.js`:
```javascript
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { db } from '$lib/database/connection.js';
import { parents } from '$lib/database/schema.js';
import { eq } from 'drizzle-orm';
import { JWT_SECRET } from '$env/static/private';

export class AuthService {
  static async hashPassword(password) {
    return await bcrypt.hash(password, 12);
  }

  static async verifyPassword(password, hash) {
    return await bcrypt.compare(password, hash);
  }

  static generateToken(parentId, familyId) {
    return jwt.sign(
      { parentId, familyId, type: 'parent' },
      JWT_SECRET,
      { expiresIn: '7d' }
    );
  }

  static verifyToken(token) {
    try {
      return jwt.verify(token, JWT_SECRET);
    } catch (error) {
      return null;
    }
  }

  static async registerParent({ email, password, name, familyName }) {
    try {
      // Check if email already exists
      const existingParent = await db
        .select()
        .from(parents)
        .where(eq(parents.email, email))
        .limit(1);
      
      if (existingParent.length > 0) {
        throw new Error('Email already registered');
      }

      // Create family first
      const family = await db
        .insert(families)
        .values({ name: familyName })
        .returning({ id: families.id });

      // Create parent
      const hashedPassword = await this.hashPassword(password);
      const parent = await db
        .insert(parents)
        .values({
          familyId: family[0].id,
          email,
          passwordHash: hashedPassword,
          name
        })
        .returning({
          id: parents.id,
          familyId: parents.familyId,
          email: parents.email,
          name: parents.name
        });

      return {
        parent: parent[0],
        token: this.generateToken(parent[0].id, parent[0].familyId)
      };
    } catch (error) {
      throw new Error(`Registration failed: ${error.message}`);
    }
  }

  static async loginParent({ email, password }) {
    try {
      const parent = await db
        .select()
        .from(parents)
        .where(eq(parents.email, email))
        .limit(1);

      if (parent.length === 0) {
        throw new Error('Invalid credentials');
      }

      const isValidPassword = await this.verifyPassword(password, parent[0].passwordHash);
      if (!isValidPassword) {
        throw new Error('Invalid credentials');
      }

      // Update last login
      await db
        .update(parents)
        .set({ lastLogin: new Date() })
        .where(eq(parents.id, parent[0].id));

      return {
        parent: {
          id: parent[0].id,
          familyId: parent[0].familyId,
          email: parent[0].email,
          name: parent[0].name,
          teachingConfidence: parent[0].teachingConfidence,
          onboardingCompleted: parent[0].onboardingCompleted
        },
        token: this.generateToken(parent[0].id, parent[0].familyId)
      };
    } catch (error) {
      throw new Error(`Login failed: ${error.message}`);
    }
  }
}
```

### 1.2 Authentication Routes

Create `src/routes/api/auth/register/+server.js`:
```javascript
import { json } from '@sveltejs/kit';
import { AuthService } from '$lib/auth/auth.js';

export async function POST({ request, cookies }) {
  try {
    const { email, password, name, familyName } = await request.json();

    // Validation
    if (!email || !password || !name || !familyName) {
      return json({ error: 'All fields are required' }, { status: 400 });
    }

    if (password.length < 8) {
      return json({ error: 'Password must be at least 8 characters' }, { status: 400 });
    }

    const result = await AuthService.registerParent({
      email: email.toLowerCase().trim(),
      password,
      name: name.trim(),
      familyName: familyName.trim()
    });

    // Set HTTP-only cookie
    cookies.set('auth_token', result.token, {
      path: '/',
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'strict',
      maxAge: 60 * 60 * 24 * 7 // 7 days
    });

    return json({
      success: true,
      parent: result.parent
    });

  } catch (error) {
    return json({ error: error.message }, { status: 400 });
  }
}
```

Create `src/routes/api/auth/login/+server.js`:
```javascript
import { json } from '@sveltejs/kit';
import { AuthService } from '$lib/auth/auth.js';

export async function POST({ request, cookies }) {
  try {
    const { email, password } = await request.json();

    if (!email || !password) {
      return json({ error: 'Email and password are required' }, { status: 400 });
    }

    const result = await AuthService.loginParent({
      email: email.toLowerCase().trim(),
      password
    });

    // Set HTTP-only cookie
    cookies.set('auth_token', result.token, {
      path: '/',
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'strict',
      maxAge: 60 * 60 * 24 * 7 // 7 days
    });

    return json({
      success: true,
      parent: result.parent
    });

  } catch (error) {
    return json({ error: error.message }, { status: 400 });
  }
}
```

### 1.3 Authentication Middleware
Create `src/hooks.server.js`:
```javascript
import { AuthService } from '$lib/auth/auth.js';
import { redirect } from '@sveltejs/kit';

export async function handle({ event, resolve }) {
  // Get token from cookie
  const token = event.cookies.get('auth_token');
  
  if (token) {
    const decoded = AuthService.verifyToken(token);
    if (decoded) {
      event.locals.parent = {
        id: decoded.parentId,
        familyId: decoded.familyId
      };
    }
  }

  // Protected routes
  const protectedRoutes = ['/dashboard', '/children', '/modules', '/progress'];
  const isProtectedRoute = protectedRoutes.some(route => 
    event.url.pathname.startsWith(route)
  );

  if (isProtectedRoute && !event.locals.parent) {
    throw redirect(302, '/login');
  }

  // Redirect authenticated users away from auth pages
  const authRoutes = ['/login', '/register'];
  const isAuthRoute = authRoutes.some(route => 
    event.url.pathname === route
  );

  if (isAuthRoute && event.locals.parent) {
    throw redirect(302, '/dashboard');
  }

  return await resolve(event);
}
```

## Step 2: Course-to-Module Conversion

### 2.1 Learning Module Service
Create `src/lib/services/learningModules.js`:
```javascript
import { db } from '$lib/database/connection.js';
import { learningModules, learningDomains, activities, childProgress } from '$lib/database/schema.js';
import { eq, and, desc, asc } from 'drizzle-orm';

export class LearningModuleService {
  static async getModulesByDomain(domainId, ageRange = [5, 6]) {
    return await db
      .select({
        id: learningModules.id,
        title: learningModules.title,
        description: learningModules.description,
        difficulty_level: learningModules.difficultyLevel,
        estimated_duration: learningModules.estimatedDuration,
        learning_objectives: learningModules.learningObjectives,
        materials_needed: learningModules.materialsNeeded,
        thumbnail_url: learningModules.thumbnailUrl,
        domain: {
          id: learningDomains.id,
          name: learningDomains.name,
          color_theme: learningDomains.colorTheme,
          icon: learningDomains.icon
        }
      })
      .from(learningModules)
      .leftJoin(learningDomains, eq(learningModules.domainId, learningDomains.id))
      .where(
        and(
          eq(learningModules.domainId, domainId),
          eq(learningModules.published, true)
        )
      )
      .orderBy(asc(learningModules.difficultyLevel));
  }

  static async getModuleWithActivities(moduleId) {
    const module = await db
      .select()
      .from(learningModules)
      .where(eq(learningModules.id, moduleId))
      .limit(1);

    if (module.length === 0) {
      throw new Error('Module not found');
    }

    const moduleActivities = await db
      .select()
      .from(activities)
      .where(eq(activities.moduleId, moduleId))
      .orderBy(asc(activities.sortOrder));

    return {
      ...module[0],
      activities: moduleActivities
    };
  }

  static async getChildProgress(childId, moduleId) {
    return await db
      .select()
      .from(childProgress)
      .where(
        and(
          eq(childProgress.childId, childId),
          eq(childProgress.moduleId, moduleId)
        )
      );
  }

  static async updateProgress(childId, moduleId, activityId, progressData) {
    const existing = await db
      .select()
      .from(childProgress)
      .where(
        and(
          eq(childProgress.childId, childId),
          eq(childProgress.moduleId, moduleId),
          eq(childProgress.activityId, activityId)
        )
      )
      .limit(1);

    if (existing.length > 0) {
      return await db
        .update(childProgress)
        .set({
          ...progressData,
          updatedAt: new Date()
        })
        .where(eq(childProgress.id, existing[0].id))
        .returning();
    } else {
      return await db
        .insert(childProgress)
        .values({
          childId,
          moduleId,
          activityId,
          ...progressData
        })
        .returning();
    }
  }
}
```

### 2.2 Learning Domain Components
Create `src/lib/components/LearningDomainCard.svelte`:
```svelte
<script>
  export let domain;
  export let moduleCount = 0;
  export let completedCount = 0;
  
  $: progressPercentage = moduleCount > 0 ? Math.round((completedCount / moduleCount) * 100) : 0;
</script>

<div class="bg-white rounded-lg shadow-sm border border-gray-200 p-6 hover:shadow-md transition-shadow">
  <div class="flex items-center mb-4">
    <div class="w-12 h-12 rounded-lg flex items-center justify-center text-white text-xl" 
         style="background-color: {domain.color_theme}">
      <i class="fas fa-{domain.icon}"></i>
    </div>
    <div class="ml-4">
      <h3 class="text-lg font-semibold text-gray-900">{domain.name}</h3>
      <p class="text-sm text-gray-600">{domain.description}</p>
    </div>
  </div>
  
  <div class="space-y-3">
    <div class="flex justify-between text-sm">
      <span class="text-gray-600">{moduleCount} modules available</span>
      <span class="text-gray-900 font-medium">{completedCount} completed</span>
    </div>
    
    <div class="w-full bg-gray-200 rounded-full h-2">
      <div class="h-2 rounded-full transition-all duration-300" 
           style="width: {progressPercentage}%; background-color: {domain.color_theme}"></div>
    </div>
    
    <div class="flex justify-between items-center">
      <span class="text-sm text-gray-600">{progressPercentage}% complete</span>
      <button class="btn btn-sm" style="background-color: {domain.color_theme}; color: white;">
        Start Learning
      </button>
    </div>
  </div>
</div>
```

### 2.3 Module Activity Component
Create `src/lib/components/ActivityCard.svelte`:
```svelte
<script>
  export let activity;
  export let progress = null;
  export let childId;
  
  import { createEventDispatcher } from 'svelte';
  const dispatch = createEventDispatcher();
  
  $: status = progress?.status || 'not_started';
  $: engagementLevel = progress?.engagement_level || 0;
  
  function getStatusColor(status) {
    switch (status) {
      case 'completed': return 'text-green-600 bg-green-100';
      case 'in_progress': return 'text-blue-600 bg-blue-100';
      case 'mastered': return 'text-purple-600 bg-purple-100';
      default: return 'text-gray-600 bg-gray-100';
    }
  }
  
  function getActivityIcon(type) {
    switch (type) {
      case 'digital': return 'tablet-alt';
      case 'printable': return 'print';
      case 'hands_on': return 'hand-paper';
      case 'video': return 'play-circle';
      case 'assessment': return 'clipboard-check';
      default: return 'book-open';
    }
  }
  
  function startActivity() {
    dispatch('start', { activityId: activity.id, childId });
  }
</script>

<div class="bg-white rounded-lg border border-gray-200 p-4 hover:shadow-sm transition-shadow">
  <div class="flex items-start justify-between mb-3">
    <div class="flex items-center">
      <div class="w-10 h-10 bg-blue-100 rounded-lg flex items-center justify-center mr-3">
        <i class="fas fa-{getActivityIcon(activity.activity_type)} text-blue-600"></i>
      </div>
      <div>
        <h4 class="font-medium text-gray-900">{activity.title}</h4>
        <p class="text-sm text-gray-600">{activity.estimated_duration} minutes</p>
      </div>
    </div>
    
    <span class="px-2 py-1 text-xs font-medium rounded-full {getStatusColor(status)}">
      {status.replace('_', ' ')}
    </span>
  </div>
  
  <p class="text-sm text-gray-700 mb-4">{activity.description}</p>
  
  {#if engagementLevel > 0}
    <div class="flex items-center mb-3">
      <span class="text-sm text-gray-600 mr-2">Engagement:</span>
      <div class="flex space-x-1">
        {#each Array(5) as _, i}
          <div class="w-4 h-4 rounded-full {i < engagementLevel ? 'bg-yellow-400' : 'bg-gray-200'}">
            <i class="fas fa-star text-xs"></i>
          </div>
        {/each}
      </div>
    </div>
  {/if}
  
  <div class="flex justify-between items-center">
    <span class="text-xs text-gray-500 capitalize">{activity.activity_type.replace('_', ' ')} activity</span>
    <button 
      class="btn btn-sm btn-primary"
      on:click={startActivity}
      disabled={status === 'completed'}
    >
      {status === 'not_started' ? 'Start' : 
       status === 'in_progress' ? 'Continue' : 
       status === 'completed' ? 'Review' : 'Start'}
    </button>
  </div>
</div>
```

## Step 3: Parent-Friendly Navigation

### 3.1 Simplified Navigation Component
Create `src/lib/components/ParentNavigation.svelte`:
```svelte
<script>
  import { page } from '$app/stores';
  import { goto } from '$app/navigation';
  
  export let parent;
  
  $: currentPath = $page.url.pathname;
  
  const navItems = [
    { path: '/dashboard', label: 'Today', icon: 'home', description: 'Daily activities' },
    { path: '/children', label: 'Children', icon: 'child', description: 'Manage profiles' },
    { path: '/learning', label: 'Learning', icon: 'graduation-cap', description: 'Browse activities' },
    { path: '/progress', label: 'Progress', icon: 'chart-line', description: 'Track development' },
    { path: '/guidance', label: 'Help', icon: 'question-circle', description: 'Teaching support' }
  ];
  
  function isActive(path) {
    return currentPath.startsWith(path);
  }
  
  async function logout() {
    const response = await fetch('/api/auth/logout', { method: 'POST' });
    if (response.ok) {
      goto('/login');
    }
  }
</script>

<nav class="bg-white shadow-sm border-b border-gray-200">
  <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
    <div class="flex justify-between h-16">
      <!-- Logo -->
      <div class="flex items-center">
        <div class="flex-shrink-0 flex items-center">
          <img class="h-8 w-auto" src="/images/logo.svg" alt="HomeschoolIO">
          <span class="ml-2 text-xl font-bold text-indigo-600">HomeschoolIO</span>
        </div>
      </div>
      
      <!-- Navigation Links -->
      <div class="hidden md:flex md:items-center md:space-x-8">
        {#each navItems as item}
          <a
            href={item.path}
            class="flex flex-col items-center px-3 py-2 rounded-md text-sm font-medium transition-colors
                   {isActive(item.path) 
                     ? 'text-indigo-600 bg-indigo-50' 
                     : 'text-gray-600 hover:text-gray-900 hover:bg-gray-50'}"
            title={item.description}
          >
            <i class="fas fa-{item.icon} text-lg mb-1"></i>
            <span>{item.label}</span>
          </a>
        {/each}
      </div>
      
      <!-- User Menu -->
      <div class="flex items-center">
        <div class="relative group">
          <button class="flex items-center text-sm rounded-full focus:outline-none focus:ring-2 focus:ring-indigo-500">
            <div class="h-8 w-8 rounded-full bg-indigo-100 flex items-center justify-center">
              <i class="fas fa-user text-indigo-600"></i>
            </div>
            <span class="ml-2 text-gray-700 hidden sm:block">{parent.name}</span>
          </button>
          
          <!-- Dropdown Menu -->
          <div class="absolute right-0 mt-2 w-48 bg-white rounded-md shadow-lg opacity-0 invisible group-hover:opacity-100 group-hover:visible transition-all duration-200 z-50">
            <div class="py-1">
              <a href="/profile" class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100">
                <i class="fas fa-user-circle mr-2"></i>Profile
              </a>
              <a href="/settings" class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100">
                <i class="fas fa-cog mr-2"></i>Settings
              </a>
              <button 
                on:click={logout}
                class="block w-full text-left px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
              >
                <i class="fas fa-sign-out-alt mr-2"></i>Sign Out
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
  
  <!-- Mobile Navigation -->
  <div class="md:hidden">
    <div class="px-2 pt-2 pb-3 space-y-1 sm:px-3 bg-gray-50">
      {#each navItems as item}
        <a
          href={item.path}
          class="flex items-center px-3 py-2 rounded-md text-base font-medium
                 {isActive(item.path) 
                   ? 'text-indigo-600 bg-indigo-50' 
                   : 'text-gray-600 hover:text-gray-900 hover:bg-gray-100'}"
        >
          <i class="fas fa-{item.icon} mr-3"></i>
          {item.label}
        </a>
      {/each}
    </div>
  </div>
</nav>
```

### 3.2 Dashboard Layout
Create `src/routes/dashboard/+layout.svelte`:
```svelte
<script>
  import ParentNavigation from '$lib/components/ParentNavigation.svelte';
  import { page } from '$app/stores';
  
  export let data;
  
  $: parent = data.parent;
</script>

<div class="min-h-screen bg-gray-50">
  <ParentNavigation {parent} />
  
  <main class="max-w-7xl mx-auto py-6 px-4 sm:px-6 lg:px-8">
    <slot />
  </main>
</div>
```

### 3.3 Dashboard Layout Server Load
Create `src/routes/dashboard/+layout.server.js`:
```javascript
import { redirect } from '@sveltejs/kit';
import { db } from '$lib/database/connection.js';
import { parents, families } from '$lib/database/schema.js';
import { eq } from 'drizzle-orm';

export async function load({ locals }) {
  if (!locals.parent) {
    throw redirect(302, '/login');
  }

  // Get full parent and family info
  const parentData = await db
    .select({
      id: parents.id,
      familyId: parents.familyId,
      email: parents.email,
      name: parents.name,
      teachingConfidence: parents.teachingConfidence,
      onboardingCompleted: parents.onboardingCompleted,
      family: {
        id: families.id,
        name: families.name,
        timezone: families.timezone
      }
    })
    .from(parents)
    .leftJoin(families, eq(parents.familyId, families.id))
    .where(eq(parents.id, locals.parent.id))
    .limit(1);

  if (parentData.length === 0) {
    throw redirect(302, '/login');
  }

  return {
    parent: parentData[0]
  };
}
```

## Step 4: Child Management System

### 4.1 Child Profile Service
Create `src/lib/services/childProfiles.js`:
```javascript
import { db } from '$lib/database/connection.js';
import { children } from '$lib/database/schema.js';
import { eq, and } from 'drizzle-orm';

export class ChildProfileService {
  static async getChildrenByFamily(familyId) {
    return await db
      .select()
      .from(children)
      .where(eq(children.familyId, familyId))
      .orderBy(children.name);
  }

  static async createChild(familyId, childData) {
    const { name, birthDate, interests = [], learningStyle = [], specialNeeds = '' } = childData;
    
    // Calculate age from birth date
    const age = Math.floor((new Date() - new Date(birthDate)) / (365.25 * 24 * 60 * 60 * 1000));
    
    return await db
      .insert(children)
      .values({
        familyId,
        name: name.trim(),
        birthDate: new Date(birthDate),
        interests: interests.filter(i => i.trim()),
        learningStyle: learningStyle.filter(s => s.trim()),
        specialNeeds: specialNeeds.trim() || null
      })
      .returning();
  }

  static async updateChild(childId, familyId, updates) {
    return await db
      .update(children)
      .set({
        ...updates,
        updatedAt: new Date()
      })
      .where(
        and(
          eq(children.id, childId),
          eq(children.familyId, familyId)
        )
      )
      .returning();
  }

  static async deleteChild(childId, familyId) {
    return await db
      .delete(children)
      .where(
        and(
          eq(children.id, childId),
          eq(children.familyId, familyId)
        )
      );
  }

  static calculateAge(birthDate) {
    const today = new Date();
    const birth = new Date(birthDate);
    let age = today.getFullYear() - birth.getFullYear();
    const monthDiff = today.getMonth() - birth.getMonth();
    
    if (monthDiff < 0 || (monthDiff === 0 && today.getDate() < birth.getDate())) {
      age--;
    }
    
    return age;
  }
}
```

## Step 5: Onboarding Flow

### 5.1 Parent Onboarding Components
Create `src/lib/components/onboarding/OnboardingWizard.svelte`:
```svelte
<script>
  import { createEventDispatcher } from 'svelte';
  import FamilySetup from './FamilySetup.svelte';
  import ChildProfile from './ChildProfile.svelte';
  import LearningPreferences from './LearningPreferences.svelte';
  import ScheduleSetup from './ScheduleSetup.svelte';
  import GuidedTour from './GuidedTour.svelte';
  
  const dispatch = createEventDispatcher();
  
  export let parent;
  
  let currentStep = 1;
  let completedSteps = [];
  let onboardingData = {
    family: {},
    children: [],
    preferences: {},
    schedule: {}
  };
  
  const steps = [
    { id: 1, title: 'Family Setup', component: FamilySetup, icon: 'home' },
    { id: 2, title: 'Child Profile', component: ChildProfile, icon: 'child' },
    { id: 3, title: 'Learning Style', component: LearningPreferences, icon: 'brain' },
    { id: 4, title: 'Schedule', component: ScheduleSetup, icon: 'calendar' },
    { id: 5, title: 'Tour', component: GuidedTour, icon: 'map' }
  ];
  
  function nextStep() {
    if (currentStep < steps.length) {
      completedSteps = [...completedSteps, currentStep];
      currentStep++;
    } else {
      completeOnboarding();
    }
  }
  
  function prevStep() {
    if (currentStep > 1) {
      currentStep--;
    }
  }
  
  function goToStep(stepId) {
    if (completedSteps.includes(stepId - 1) || stepId === 1) {
      currentStep = stepId;
    }
  }
  
  async function completeOnboarding() {
    try {
      const response = await fetch('/api/onboarding/complete', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(onboardingData)
      });
      
      if (response.ok) {
        dispatch('complete');
      }
    } catch (error) {
      console.error('Onboarding completion failed:', error);
    }
  }
  
  function updateData(data) {
    onboardingData = { ...onboardingData, ...data };
  }
</script>

<div class="min-h-screen bg-gradient-to-br from-blue-50 to-indigo-100 py-8">
  <div class="max-w-4xl mx-auto px-4">
    <!-- Progress Steps -->
    <div class="mb-8">
      <div class="flex items-center justify-center space-x-4">
        {#each steps as step}
          <div class="flex items-center">
            <button
              class="w-10 h-10 rounded-full flex items-center justify-center text-sm font-medium border-2 transition-colors
                     {currentStep === step.id 
                       ? 'bg-indigo-600 text-white border-indigo-600' 
                       : completedSteps.includes(step.id)
                       ? 'bg-green-500 text-white border-green-500'
                       : 'bg-white text-gray-400 border-gray-300'}"
              on:click={() => goToStep(step.id)}
              disabled={!completedSteps.includes(step.id - 1) && step.id !== 1}
            >
              {completedSteps.includes(step.id) ? '✓' : step.id}
            </button>
            <span class="ml-2 text-sm font-medium text-gray-700 hidden sm:block">
              {step.title}
            </span>
            {#if step.id < steps.length}
              <div class="w-8 h-0.5 bg-gray-300 mx-4 hidden sm:block"></div>
            {/if}
          </div>
        {/each}
      </div>
    </div>
    
    <!-- Current Step Content -->
    <div class="bg-white rounded-lg shadow-sm p-8">
      <svelte:component 
        this={steps[currentStep - 1].component} 
        {parent}
        data={onboardingData}
        on:next={nextStep}
        on:prev={prevStep}
        on:update={(e) => updateData(e.detail)}
      />
    </div>
  </div>
</div>
```

## Success Criteria for Phase 2

- ✅ Custom authentication system implemented
- ✅ User roles adapted (Organizations → Families, Teachers → Parents, Students → Children)
- ✅ Course system converted to learning modules
- ✅ Parent-friendly navigation implemented
- ✅ Child profile management working
- ✅ Onboarding flow completed
- ✅ Mobile-responsive design maintained

## Next Steps

Upon successful completion of Phase 2:
1. Move to Phase 3: Kindergarten Content Framework
2. Implement learning module templates
3. Create age-appropriate activities
4. Build assessment system

## Troubleshooting

### Common Issues:
1. **Authentication Errors**: Verify JWT_SECRET is set and cookies are properly configured
2. **Database Relations**: Ensure foreign key constraints match schema
3. **Component Rendering Issues**: Check for missing props or event handlers
4. **Mobile Responsiveness**: Test navigation on various screen sizes

### Testing Commands:
```bash
# Test authentication endpoints
curl -X POST http://localhost:5173/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"password123","name":"Test Parent","familyName":"Test Family"}'

# Check database connections
npm run db:studio
```