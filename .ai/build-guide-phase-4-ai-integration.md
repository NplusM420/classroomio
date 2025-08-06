# HomeschoolIO Build Guide - Phase 4: AI Integration (OpenRouter)

## Overview
This guide covers integrating OpenRouter for AI-powered features including content generation, parent support, adaptive learning recommendations, and assessment analysis.

**Duration:** Weeks 7-8  
**Prerequisites:** Phase 3 completed, content framework functional

## Step 1: OpenRouter Integration Setup

### 1.1 OpenRouter Service Foundation
Create `src/lib/services/openRouter.js`:
```javascript
import OpenAI from 'openai';
import { OPENROUTER_API_KEY, OPENROUTER_BASE_URL } from '$env/static/private';
import { db } from '$lib/database/connection.js';
import { aiModelConfig } from '$lib/database/schema.js';
import { eq } from 'drizzle-orm';

export class OpenRouterService {
  constructor() {
    this.client = new OpenAI({
      baseURL: OPENROUTER_BASE_URL || "https://openrouter.ai/api/v1",
      apiKey: OPENROUTER_API_KEY,
      defaultHeaders: {
        "HTTP-Referer": "https://homeschoolio.com",
        "X-Title": "HomeschoolIO",
      }
    });
  }

  // Get model configuration from database (admin-configurable)
  async getModelConfigForTask(taskType) {
    try {
      const config = await db
        .select()
        .from(aiModelConfig)
        .where(eq(aiModelConfig.taskType, taskType))
        .limit(1);

      if (config.length > 0 && config[0].active) {
        return {
          primaryModel: config[0].primaryModel,
          fallbackModel: config[0].fallbackModel,
          temperature: parseFloat(config[0].temperature),
          maxTokens: config[0].maxTokens
        };
      }
    } catch (error) {
      console.error('Failed to fetch model config:', error);
    }

    // Default fallback configuration
    return {
      primaryModel: 'qwen/qwen3-30b-a3b-instruct-2507',
      fallbackModel: 'meta-llama/llama-4-maverick',
      temperature: 0.7,
      maxTokens: 2000
    };
  }

  async generateContent(taskType, systemPrompt, userPrompt, options = {}) {
    const config = await this.getModelConfigForTask(taskType);
    const startTime = Date.now();
    let fallbackUsed = false;
    let modelUsed = config.primaryModel;
    
    try {
      // Try primary model first
      const response = await this.client.chat.completions.create({
        model: config.primaryModel,
        messages: [
          {
            role: "system",
            content: systemPrompt
          },
          {
            role: "user", 
            content: userPrompt
          }
        ],
        temperature: options.temperature || config.temperature,
        max_tokens: options.maxTokens || config.maxTokens,
        top_p: options.topP || 0.9
      });

      const generationTime = Date.now() - startTime;

      return {
        content: response.choices[0].message.content,
        model: modelUsed,
        fallbackUsed: fallbackUsed,
        usage: response.usage,
        generationTime: generationTime,
        timestamp: new Date().toISOString()
      };
    } catch (error) {
      console.warn(`Primary model ${config.primaryModel} failed, trying fallback:`, error.message);
      
      // Try fallback model
      try {
        fallbackUsed = true;
        modelUsed = config.fallbackModel;
        
        const response = await this.client.chat.completions.create({
          model: config.fallbackModel,
          messages: [
            {
              role: "system",
              content: systemPrompt
            },
            {
              role: "user", 
              content: userPrompt
            }
          ],
          temperature: options.temperature || config.temperature,
          max_tokens: options.maxTokens || config.maxTokens,
          top_p: options.topP || 0.9
        });

        const generationTime = Date.now() - startTime;

        return {
          content: response.choices[0].message.content,
          model: modelUsed,
          fallbackUsed: fallbackUsed,
          usage: response.usage,
          generationTime: generationTime,
          timestamp: new Date().toISOString()
        };
      } catch (fallbackError) {
        console.error('Both primary and fallback models failed:', fallbackError);
        throw new Error(`AI content generation failed: Both models unavailable`);
      }
    }
  }

  async generateStructuredContent(taskType, systemPrompt, userPrompt, schema, options = {}) {
    // For structured JSON responses
    const config = await this.getModelConfigForTask(taskType);
    const response = await this.generateContent(taskType, 
      systemPrompt + "\n\nRespond with valid JSON matching this schema: " + JSON.stringify(schema),
      userPrompt,
      { ...options, temperature: Math.min(config.temperature, 0.3) }
    );

    try {
      return {
        ...response,
        content: JSON.parse(response.content)
      };
    } catch (error) {
      throw new Error('Failed to parse structured response');
    }
  }

  // Admin method to update model configuration
  async updateModelConfig(taskType, updates) {
    return await db
      .update(aiModelConfig)
      .set({
        ...updates,
        updatedAt: new Date()
      })
      .where(eq(aiModelConfig.taskType, taskType))
      .returning();
  }

  // Admin method to get all model configurations
  async getAllModelConfigs() {
    return await db.select().from(aiModelConfig).orderBy(aiModelConfig.taskType);
  }
}
```

### 1.2 Content Generation Service
Create `src/lib/services/aiContentGenerator.js`:
```javascript
import { OpenRouterService } from './openRouter.js';
import { db } from '$lib/database/connection.js';
import { aiContent } from '$lib/database/schema.js';

export class AIContentGenerator {
  constructor() {
    this.openRouter = new OpenRouterService();
  }

  async generateLearningModule(domain, concept, childProfile, difficulty = 1) {
    const systemPrompt = `You are an expert kindergarten curriculum developer specializing in ${domain}. 
    Create age-appropriate, engaging learning content for 5-6 year old children.
    
    IMPORTANT GUIDELINES:
    - Content must be developmentally appropriate for kindergarten (ages 5-6)
    - Activities should be 15-20 minutes maximum
    - Include hands-on, interactive elements
    - Use simple, clear language
    - Incorporate play-based learning
    - Consider different learning styles (visual, auditory, kinesthetic)
    - Include parent guidance and support
    
    Child Profile:
    - Interests: ${childProfile.interests?.join(', ') || 'general'}
    - Learning Style: ${childProfile.learningStyle?.join(', ') || 'mixed'}
    - Special Considerations: ${childProfile.specialNeeds || 'none'}`;

    const userPrompt = `Create a complete learning module about "${concept}" in the ${domain} domain.
    Difficulty level: ${difficulty}/5
    
    The module should include:
    1. Learning objectives (3-4 clear, measurable goals)
    2. Materials needed (common household/educational items)
    3. Warm-up activity (5 minutes, engaging start)
    4. Main learning activity (15 minutes, core concept)
    5. Practice activity (10 minutes, reinforcement)
    6. Extension activity (10-15 minutes, creative application)
    7. Parent guidance (preparation tips, teaching strategies, troubleshooting)
    8. Simple assessment method`;

    const schema = {
      title: "string",
      description: "string", 
      learning_objectives: ["string"],
      materials_needed: ["string"],
      estimated_duration: "number",
      activities: {
        warm_up: {
          title: "string",
          instructions: ["string"],
          duration: "number",
          materials: ["string"]
        },
        main_learning: {
          title: "string", 
          instructions: ["string"],
          duration: "number",
          materials: ["string"]
        },
        practice: {
          title: "string",
          instructions: ["string"], 
          duration: "number",
          materials: ["string"]
        },
        extension: {
          title: "string",
          instructions: ["string"],
          duration: "number", 
          materials: ["string"]
        }
      },
      parent_guidance: {
        preparation: ["string"],
        teaching_tips: ["string"],
        troubleshooting: ["string"]
      },
      assessment: {
        method: "string",
        criteria: ["string"],
        observation_points: ["string"]
      }
    };

    const result = await this.openRouter.generateStructuredContent(
      'content_generation',
      systemPrompt,
      userPrompt,
      schema
    );

    // Save to AI content tracking
    await this.saveAIContent('learning_module', childProfile.id, null, userPrompt, result.content, result.model);

    return result.content;
  }

  async generateCustomActivity(activityType, topic, childInterests, duration = 15) {
    const systemPrompt = `You are a creative kindergarten activity designer. Create engaging, educational activities for 5-6 year olds.
    
    Activity must be:
    - Age-appropriate for kindergarten (5-6 years)
    - Achievable in ${duration} minutes
    - Use common materials found at home
    - Include clear parent instructions
    - Be fun and engaging
    - Support learning through play`;

    const userPrompt = `Create a ${activityType} activity about "${topic}" that incorporates the child's interests: ${childInterests.join(', ')}.
    
    Duration: ${duration} minutes
    Activity type: ${activityType}
    
    Include:
    - Clear objective
    - Step-by-step instructions for parents
    - Materials list 
    - Safety considerations if needed
    - Ways to extend or simplify
    - Connection to learning standards`;

    const schema = {
      title: "string",
      objective: "string",
      materials: ["string"],
      instructions: ["string"],
      safety_notes: ["string"],
      modifications: {
        easier: "string",
        harder: "string"
      },
      learning_connections: ["string"],
      cleanup_tips: ["string"]
    };

    const result = await this.openRouter.generateStructuredContent(
      'content_generation',
      systemPrompt,
      userPrompt,
      schema
    );

    return result.content;
  }

  async generateParentGuidance(topic, difficultyArea, parentConfidence = 3) {
    const confidenceContext = {
      1: "new to homeschooling, needs lots of support and encouragement",
      2: "somewhat new, needs clear guidance and reassurance", 
      3: "moderate experience, needs practical tips",
      4: "experienced, needs advanced strategies",
      5: "very experienced, needs creative extensions"
    };

    const systemPrompt = `You are a supportive homeschool mentor and child development expert. 
    Provide practical, encouraging guidance for parents teaching kindergarten children.
    
    Parent Profile: ${confidenceContext[parentConfidence]}
    
    Your tone should be:
    - Warm and encouraging
    - Practical and actionable
    - Non-judgmental
    - Evidence-based but accessible
    - Confidence-building`;

    const userPrompt = `A parent is struggling with teaching "${topic}" and specifically having difficulty with "${difficultyArea}".
    
    Provide helpful guidance including:
    1. Reassurance and normalization
    2. 3-4 specific strategies to try
    3. Signs of progress to look for
    4. When to take a break or try later
    5. Additional resources or modifications
    6. Celebration ideas for small wins`;

    const result = await this.openRouter.generateContent(
      'parent_support',
      systemPrompt,
      userPrompt,
      { temperature: 0.8 }
    );

    return result.content;
  }

  async analyzeChildProgress(progressData, childProfile) {
    const systemPrompt = `You are a kindergarten assessment specialist and child development expert.
    Analyze learning progress data and provide insights for parents.
    
    Focus on:
    - Developmental appropriateness
    - Growth over time
    - Strengths and interests
    - Areas for gentle support
    - Next learning steps
    - Celebrating progress`;

    const userPrompt = `Analyze this child's learning progress:
    
    Child Profile:
    - Age: ${this.calculateAge(childProfile.birthDate)}
    - Interests: ${childProfile.interests?.join(', ') || 'varied'}
    - Learning Style: ${childProfile.learningStyle?.join(', ') || 'mixed'}
    
    Progress Data:
    ${JSON.stringify(progressData, null, 2)}
    
    Provide:
    1. Overall progress summary
    2. Key strengths observed
    3. Areas showing growth
    4. Gentle recommendations for support
    5. Next learning priorities
    6. Encouragement for the parent`;

    const result = await this.openRouter.generateContent(
      'assessment_analysis',
      systemPrompt,
      userPrompt,
      { temperature: 0.4 }
    );

    return result.content;
  }

  async generateLearningPath(childProfile, currentProgress, parentGoals) {
    const systemPrompt = `You are a personalized learning path designer for kindergarten children.
    Create adaptive, individualized learning sequences based on child development principles.
    
    Consider:
    - Individual interests and strengths
    - Current skill levels
    - Developmental readiness
    - Family goals and values
    - Learning style preferences
    - Engagement patterns`;

    const userPrompt = `Create a personalized learning path for this child:
    
    Child Profile:
    - Age: ${this.calculateAge(childProfile.birthDate)}
    - Interests: ${childProfile.interests?.join(', ') || 'varied'}
    - Learning Style: ${childProfile.learningStyle?.join(', ') || 'mixed'}
    
    Current Progress Summary:
    ${JSON.stringify(currentProgress, null, 2)}
    
    Parent Goals:
    ${parentGoals}
    
    Generate a 4-week learning path with:
    1. Weekly themes
    2. Daily activity suggestions (20-30 min total)
    3. Skill building progressions
    4. Interest-based connections
    5. Assessment checkpoints
    6. Family engagement opportunities`;

    const schema = {
      weeks: [
        {
          week_number: "number",
          theme: "string",
          focus_skills: ["string"],
          daily_activities: {
            monday: "string",
            tuesday: "string", 
            wednesday: "string",
            thursday: "string",
            friday: "string"
          },
          assessment_checkpoint: "string",
          family_project: "string"
        }
      ],
      overall_goals: ["string"],
      adaptation_notes: "string"
    };

    const result = await this.openRouter.generateStructuredContent(
      'lesson_planning',
      systemPrompt,
      userPrompt,
      schema
    );

    return result.content;
  }

  async saveAIContent(contentType, parentId, childId, prompt, generatedContent, modelUsed, fallbackUsed = false, generationTime = null, tokenUsage = null) {
    return await db.insert(aiContent).values({
      contentType,
      parentId,
      childId,
      prompt,
      generatedContent,
      modelUsed,
      fallbackUsed,
      generationTime,
      tokenUsage,
      reviewed: false,
      approved: false
    }).returning();
  }

  calculateAge(birthDate) {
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

## Step 2: Parent Support Chatbot

### 2.1 AI Parent Assistant Service
Create `src/lib/services/parentAssistant.js`:
```javascript
import { OpenRouterService } from './openRouter.js';

export class ParentAssistant {
  constructor() {
    this.openRouter = new OpenRouterService();
    this.conversationHistory = new Map(); // In production, store in database
  }

  async respondToParentQuestion(parentId, question, context = {}) {
    const { childProfile, currentActivity, recentProgress } = context;
    
    // Get conversation history
    const history = this.conversationHistory.get(parentId) || [];
    
    const systemPrompt = `You are a supportive, knowledgeable homeschool assistant specializing in kindergarten education (ages 5-6).
    
    Your role:
    - Provide practical, actionable advice
    - Be encouraging and non-judgmental
    - Focus on developmentally appropriate expectations
    - Offer concrete strategies and solutions
    - Normalize common challenges
    - Celebrate small wins and progress
    
    Guidelines:
    - Keep responses concise but helpful (2-3 paragraphs max)
    - Use warm, conversational tone
    - Include specific examples when possible
    - Acknowledge parent efforts and feelings
    - Suggest when to seek additional support if needed
    
    Context about the child:
    ${childProfile ? `
    - Age: ${this.calculateAge(childProfile.birthDate)}
    - Interests: ${childProfile.interests?.join(', ') || 'varied'}
    - Learning style: ${childProfile.learningStyle?.join(', ') || 'mixed'}
    - Special considerations: ${childProfile.specialNeeds || 'none'}
    ` : 'No specific child profile available'}
    
    ${currentActivity ? `Current activity context: ${currentActivity}` : ''}
    ${recentProgress ? `Recent progress: ${recentProgress}` : ''}`;

    // Build conversation context
    let conversationContext = "";
    if (history.length > 0) {
      conversationContext = "\nPrevious conversation:\n" + 
        history.slice(-4).map(msg => `${msg.role}: ${msg.content}`).join('\n');
    }

    const userPrompt = question + conversationContext;

    const response = await this.openRouter.generateContent(
      'parent_support',
      systemPrompt,
      userPrompt,
      { temperature: 0.8, maxTokens: 500 }
    );

    // Store conversation history
    history.push({ role: 'user', content: question });
    history.push({ role: 'assistant', content: response.content });
    this.conversationHistory.set(parentId, history.slice(-10)); // Keep last 10 messages

    return {
      response: response.content,
      suggestions: await this.generateFollowUpSuggestions(question, response.content),
      resources: await this.suggestRelevantResources(question, childProfile)
    };
  }

  async generateFollowUpSuggestions(question, response) {
    const systemPrompt = `Based on a parent's question and the response provided, suggest 2-3 brief follow-up questions or topics they might find helpful.
    
    Keep suggestions:
    - Short and actionable
    - Related but expanding the topic
    - Practical for busy parents
    - Encouraging further learning`;

    const userPrompt = `Parent asked: "${question}"
    Response given: "${response}"
    
    Suggest 2-3 follow-up questions or topics:`;

    try {
      const result = await this.openRouter.generateContent(
        'simple_qa',
        systemPrompt,
        userPrompt,
        { temperature: 0.7, maxTokens: 200 }
      );

      return result.content.split('\n').filter(line => line.trim()).slice(0, 3);
    } catch (error) {
      return [
        "How can I make this more engaging for my child?",
        "What should I do if my child struggles with this?",
        "Are there similar activities we could try?"
      ];
    }
  }

  async suggestRelevantResources(question, childProfile) {
    // In a real implementation, this would query a knowledge base
    // For now, return some standard helpful resources
    const resources = {
      'learning_difficulties': [
        { title: "Understanding Learning Differences", type: "article", url: "/resources/learning-differences" },
        { title: "When to Seek Professional Help", type: "guide", url: "/resources/professional-help" }
      ],
      'behavior_management': [
        { title: "Positive Reinforcement Strategies", type: "video", url: "/resources/positive-reinforcement" },
        { title: "Creating Structure at Home", type: "checklist", url: "/resources/home-structure" }
      ],
      'curriculum_planning': [
        { title: "Kindergarten Milestone Checklist", type: "checklist", url: "/resources/milestones" },
        { title: "Planning Your Learning Week", type: "template", url: "/resources/weekly-planning" }
      ]
    };

    // Simple keyword matching - in production, use semantic search
    const keywords = question.toLowerCase();
    let relevantResources = [];

    Object.entries(resources).forEach(([category, resourceList]) => {
      if (keywords.includes(category.replace('_', ' ')) || 
          resourceList.some(r => keywords.includes(r.title.toLowerCase()))) {
        relevantResources = [...relevantResources, ...resourceList];
      }
    });

    return relevantResources.slice(0, 3); // Return top 3 most relevant
  }

  calculateAge(birthDate) {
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

### 2.2 Parent Assistant Component
Create `src/lib/components/ai/ParentAssistant.svelte`:
```svelte
<script>
  import { createEventDispatcher } from 'svelte';
  import { fade, slide } from 'svelte/transition';
  
  const dispatch = createEventDispatcher();
  
  export let childProfile = null;
  export let isOpen = false;
  
  let messages = [];
  let currentMessage = '';
  let isLoading = false;
  let suggestions = [];
  
  // Quick help topics
  const quickTopics = [
    { icon: 'question-circle', text: 'My child is struggling with an activity', category: 'learning' },
    { icon: 'clock', text: 'How long should lessons be?', category: 'planning' },
    { icon: 'heart', text: 'My child seems frustrated', category: 'behavior' },
    { icon: 'star', text: 'How do I celebrate progress?', category: 'motivation' },
    { icon: 'users', text: 'Involving siblings in learning', category: 'family' },
    { icon: 'calendar', text: 'Creating a learning schedule', category: 'planning' }
  ];
  
  async function sendMessage(message = currentMessage) {
    if (!message.trim() || isLoading) return;
    
    // Add user message
    messages = [...messages, { role: 'user', content: message, timestamp: new Date() }];
    const userMessage = message;
    currentMessage = '';
    isLoading = true;
    
    try {
      const response = await fetch('/api/ai/parent-assistant', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          question: userMessage,
          childProfile,
          conversationHistory: messages.slice(-6) // Last 6 messages for context
        })
      });
      
      const data = await response.json();
      
      if (response.ok) {
        // Add assistant response
        messages = [...messages, { 
          role: 'assistant', 
          content: data.response, 
          timestamp: new Date(),
          suggestions: data.suggestions,
          resources: data.resources
        }];
        
        suggestions = data.suggestions || [];
      } else {
        throw new Error(data.error || 'Failed to get response');
      }
    } catch (error) {
      messages = [...messages, { 
        role: 'error', 
        content: 'Sorry, I had trouble responding. Please try again.', 
        timestamp: new Date() 
      }];
    } finally {
      isLoading = false;
    }
  }
  
  function selectQuickTopic(topic) {
    currentMessage = topic.text;
    sendMessage();
  }
  
  function selectSuggestion(suggestion) {
    currentMessage = suggestion;
    sendMessage();
  }
  
  function clearConversation() {
    messages = [];
    suggestions = [];
  }
  
  function toggleAssistant() {
    isOpen = !isOpen;
    dispatch('toggle', { isOpen });
  }
</script>

<!-- Floating Assistant Button -->
{#if !isOpen}
  <button
    on:click={toggleAssistant}
    class="fixed bottom-6 right-6 w-14 h-14 bg-indigo-600 text-white rounded-full shadow-lg hover:bg-indigo-700 transition-colors z-50 flex items-center justify-center"
    title="Get Help"
  >
    <i class="fas fa-question-circle text-xl"></i>
  </button>
{/if}

<!-- Assistant Panel -->
{#if isOpen}
  <div
    class="fixed bottom-6 right-6 w-96 h-[600px] bg-white rounded-lg shadow-xl border border-gray-200 flex flex-col z-50"
    transition:slide={{ duration: 300 }}
  >
    <!-- Header -->
    <div class="flex items-center justify-between p-4 border-b border-gray-200 bg-indigo-50 rounded-t-lg">
      <div class="flex items-center">
        <div class="w-8 h-8 bg-indigo-600 rounded-full flex items-center justify-center mr-3">
          <i class="fas fa-robot text-white text-sm"></i>
        </div>
        <div>
          <h3 class="font-semibold text-gray-900">Parent Assistant</h3>
          <p class="text-xs text-gray-600">Here to help with homeschooling</p>
        </div>
      </div>
      <button
        on:click={toggleAssistant}
        class="text-gray-400 hover:text-gray-600"
      >
        <i class="fas fa-times"></i>
      </button>
    </div>
    
    <!-- Messages Area -->
    <div class="flex-1 overflow-y-auto p-4 space-y-4">
      {#if messages.length === 0}
        <!-- Welcome Message -->
        <div class="text-center text-gray-600 mb-6">
          <div class="w-12 h-12 bg-indigo-100 rounded-full flex items-center justify-center mx-auto mb-3">
            <i class="fas fa-hand-holding-heart text-indigo-600"></i>
          </div>
          <p class="text-sm">Hi! I'm here to help with your homeschooling journey. Ask me anything!</p>
        </div>
        
        <!-- Quick Topics -->
        <div class="space-y-2">
          <p class="text-xs font-medium text-gray-500 uppercase tracking-wide">Quick Help Topics:</p>
          {#each quickTopics as topic}
            <button
              on:click={() => selectQuickTopic(topic)}
              class="w-full text-left p-3 bg-gray-50 hover:bg-gray-100 rounded-lg text-sm transition-colors"
            >
              <i class="fas fa-{topic.icon} text-gray-400 mr-2"></i>
              {topic.text}
            </button>
          {/each}
        </div>
      {:else}
        <!-- Conversation Messages -->
        {#each messages as message}
          <div class="flex {message.role === 'user' ? 'justify-end' : 'justify-start'}">
            <div class="max-w-[80%] {message.role === 'user' ? 'bg-indigo-600 text-white' : message.role === 'error' ? 'bg-red-100 text-red-800' : 'bg-gray-100 text-gray-900'} rounded-lg p-3">
              {#if message.role === 'assistant'}
                <div class="flex items-start mb-2">
                  <div class="w-6 h-6 bg-indigo-600 rounded-full flex items-center justify-center mr-2 flex-shrink-0">
                    <i class="fas fa-robot text-white text-xs"></i>
                  </div>
                  <div class="text-sm leading-relaxed">{@html message.content.replace(/\n/g, '<br>')}</div>
                </div>
                
                <!-- Resources -->
                {#if message.resources && message.resources.length > 0}
                  <div class="mt-3 pt-3 border-t border-gray-200">
                    <p class="text-xs font-medium text-gray-600 mb-2">Related Resources:</p>
                    <div class="space-y-1">
                      {#each message.resources as resource}
                        <a href={resource.url} class="block text-xs text-indigo-600 hover:text-indigo-800">
                          <i class="fas fa-external-link-alt mr-1"></i>
                          {resource.title}
                        </a>
                      {/each}
                    </div>
                  </div>
                {/if}
              {:else}
                <div class="text-sm">{message.content}</div>
              {/if}
              
              <div class="text-xs opacity-70 mt-1">
                {new Date(message.timestamp).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
              </div>
            </div>
          </div>
        {/each}
        
        <!-- Loading indicator -->
        {#if isLoading}
          <div class="flex justify-start" transition:fade>
            <div class="bg-gray-100 rounded-lg p-3">
              <div class="flex items-center space-x-1">
                <div class="w-2 h-2 bg-gray-400 rounded-full animate-bounce"></div>
                <div class="w-2 h-2 bg-gray-400 rounded-full animate-bounce" style="animation-delay: 0.1s"></div>
                <div class="w-2 h-2 bg-gray-400 rounded-full animate-bounce" style="animation-delay: 0.2s"></div>
              </div>
            </div>
          </div>
        {/if}
      {/if}
    </div>
    
    <!-- Suggestions -->
    {#if suggestions.length > 0 && !isLoading}
      <div class="px-4 py-2 border-t border-gray-100" transition:slide>
        <p class="text-xs font-medium text-gray-500 mb-2">You might also ask:</p>
        <div class="space-y-1">
          {#each suggestions as suggestion}
            <button
              on:click={() => selectSuggestion(suggestion)}
              class="block w-full text-left text-xs text-indigo-600 hover:text-indigo-800 p-1 rounded hover:bg-indigo-50"
            >
              {suggestion}
            </button>
          {/each}
        </div>
      </div>
    {/if}
    
    <!-- Input Area -->
    <div class="p-4 border-t border-gray-200">
      <div class="flex space-x-2">
        <input
          type="text"
          bind:value={currentMessage}
          on:keydown={(e) => e.key === 'Enter' && sendMessage()}
          placeholder="Ask me anything about homeschooling..."
          class="flex-1 px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-indigo-500"
          disabled={isLoading}
        />
        <button
          on:click={() => sendMessage()}
          disabled={!currentMessage.trim() || isLoading}
          class="px-3 py-2 bg-indigo-600 text-white rounded-lg hover:bg-indigo-700 disabled:opacity-50 disabled:cursor-not-allowed"
        >
          <i class="fas fa-paper-plane text-sm"></i>
        </button>
      </div>
      
      {#if messages.length > 0}
        <button
          on:click={clearConversation}
          class="mt-2 text-xs text-gray-500 hover:text-gray-700"
        >
          <i class="fas fa-trash mr-1"></i>Clear conversation
        </button>
      {/if}
    </div>
  </div>
{/if}
```

## Step 3: Adaptive Learning Recommendations

### 3.1 Learning Analytics Service
Create `src/lib/services/learningAnalytics.js`:
```javascript
import { db } from '$lib/database/connection.js';
import { childProgress, learningModules, children } from '$lib/database/schema.js';
import { eq, and, gte, desc } from 'drizzle-orm';
import { AIContentGenerator } from './aiContentGenerator.js';

export class LearningAnalytics {
  constructor() {
    this.aiGenerator = new AIContentGenerator();
  }

  async analyzeChildProgress(childId, timeframe = 30) {
    // Get progress data for the last N days
    const cutoffDate = new Date();
    cutoffDate.setDate(cutoffDate.getDate() - timeframe);

    const progressData = await db
      .select({
        child_progress: childProgress,
        module: {
          id: learningModules.id,
          title: learningModules.title,
          domain_id: learningModules.domainId,
          difficulty_level: learningModules.difficultyLevel
        }
      })
      .from(childProgress)
      .leftJoin(learningModules, eq(childProgress.moduleId, learningModules.id))
      .where(
        and(
          eq(childProgress.childId, childId),
          gte(childProgress.updatedAt, cutoffDate)
        )
      )
      .orderBy(desc(childProgress.updatedAt));

    return this.processProgressData(progressData);
  }

  processProgressData(progressData) {
    const analytics = {
      totalActivities: progressData.length,
      completedActivities: progressData.filter(p => p.child_progress.status === 'completed').length,
      masteredActivities: progressData.filter(p => p.child_progress.status === 'mastered').length,
      averageEngagement: 0,
      domainPerformance: {},
      difficultyProgression: {},
      timeSpentLearning: 0,
      strengths: [],
      challenges: [],
      recommendations: []
    };

    if (progressData.length === 0) return analytics;

    // Calculate average engagement
    const engagementScores = progressData
      .filter(p => p.child_progress.engagementLevel)
      .map(p => p.child_progress.engagementLevel);
    
    if (engagementScores.length > 0) {
      analytics.averageEngagement = engagementScores.reduce((a, b) => a + b, 0) / engagementScores.length;
    }

    // Analyze performance by domain
    progressData.forEach(item => {
      const domainId = item.module.domain_id;
      if (!analytics.domainPerformance[domainId]) {
        analytics.domainPerformance[domainId] = {
          total: 0,
          completed: 0,
          mastered: 0,
          averageEngagement: 0,
          engagementScores: []
        };
      }

      const domain = analytics.domainPerformance[domainId];
      domain.total++;
      
      if (item.child_progress.status === 'completed') domain.completed++;
      if (item.child_progress.status === 'mastered') domain.mastered++;
      
      if (item.child_progress.engagementLevel) {
        domain.engagementScores.push(item.child_progress.engagementLevel);
      }
    });

    // Calculate domain averages
    Object.values(analytics.domainPerformance).forEach(domain => {
      if (domain.engagementScores.length > 0) {
        domain.averageEngagement = domain.engagementScores.reduce((a, b) => a + b, 0) / domain.engagementScores.length;
      }
    });

    // Analyze difficulty progression
    progressData.forEach(item => {
      const difficulty = item.module.difficulty_level;
      if (!analytics.difficultyProgression[difficulty]) {
        analytics.difficultyProgression[difficulty] = {
          attempted: 0,
          completed: 0,
          mastered: 0
        };
      }

      const diff = analytics.difficultyProgression[difficulty];
      diff.attempted++;
      if (item.child_progress.status === 'completed') diff.completed++;
      if (item.child_progress.status === 'mastered') diff.mastered++;
    });

    // Calculate total learning time
    analytics.timeSpentLearning = progressData
      .filter(p => p.child_progress.timeSpent)
      .reduce((total, p) => total + p.child_progress.timeSpent, 0);

    return analytics;
  }

  async generatePersonalizedRecommendations(childId) {
    // Get child profile and recent progress
    const child = await db
      .select()
      .from(children)
      .where(eq(children.id, childId))
      .limit(1);

    if (child.length === 0) {
      throw new Error('Child not found');
    }

    const childProfile = child[0];
    const analytics = await this.analyzeChildProgress(childId);

    // Generate AI-powered recommendations
    const recommendations = await this.aiGenerator.generateLearningPath(
      childProfile,
      analytics,
      "Continue building foundational skills while maintaining engagement"
    );

    return {
      analytics,
      recommendations,
      nextSteps: this.generateNextSteps(analytics),
      parentGuidance: await this.generateParentGuidance(childProfile, analytics)
    };
  }

  generateNextSteps(analytics) {
    const nextSteps = [];

    // Engagement-based recommendations
    if (analytics.averageEngagement < 3) {
      nextSteps.push({
        type: 'engagement',
        priority: 'high',
        title: 'Boost Engagement',
        description: 'Consider shorter activities or incorporate more of your child\'s interests',
        actionItems: [
          'Try 10-minute activity bursts instead of longer sessions',
          'Let your child choose between 2-3 activity options',
          'Add more hands-on and movement-based activities'
        ]
      });
    }

    // Difficulty progression recommendations
    const difficultyLevels = Object.keys(analytics.difficultyProgression);
    const highestMastered = Math.max(...difficultyLevels.filter(level => 
      analytics.difficultyProgression[level].mastered > 0
    ).map(Number));

    if (highestMastered > 0 && highestMastered < 5) {
      nextSteps.push({
        type: 'progression',
        priority: 'medium',
        title: 'Ready for Challenge',
        description: `Your child is mastering level ${highestMastered} activities and may be ready for level ${highestMastered + 1}`,
        actionItems: [
          `Introduce level ${highestMastered + 1} activities gradually`,
          'Provide extra support during the transition',
          'Celebrate attempts, not just successes'
        ]
      });
    }

    // Domain-specific recommendations
    Object.entries(analytics.domainPerformance).forEach(([domainId, performance]) => {
      const completionRate = performance.completed / performance.total;
      const masteryRate = performance.mastered / performance.total;

      if (completionRate < 0.5) {
        nextSteps.push({
          type: 'domain_support',
          priority: 'high',
          title: `Extra Support Needed`,
          description: `Consider additional support or different approaches for this learning area`,
          actionItems: [
            'Break activities into smaller steps',
            'Use more visual aids and hands-on materials',
            'Check if prerequisite skills are solid'
          ]
        });
      }

      if (masteryRate > 0.8) {
        nextSteps.push({
          type: 'domain_advancement',
          priority: 'low',
          title: `Strong Performance`,
          description: `Your child is excelling in this area and ready for enrichment`,
          actionItems: [
            'Introduce more complex concepts',
            'Add creative extension activities',
            'Let your child teach others what they\'ve learned'
          ]
        });
      }
    });

    return nextSteps.sort((a, b) => {
      const priorityOrder = { high: 3, medium: 2, low: 1 };
      return priorityOrder[b.priority] - priorityOrder[a.priority];
    });
  }

  async generateParentGuidance(childProfile, analytics) {
    const guidancePrompt = `
    Based on this child's learning analytics, provide specific guidance for the parent:
    
    Child: ${childProfile.name}, age ${this.calculateAge(childProfile.birthDate)}
    
    Analytics Summary:
    - Total activities: ${analytics.totalActivities}
    - Completion rate: ${Math.round((analytics.completedActivities / analytics.totalActivities) * 100)}%
    - Average engagement: ${analytics.averageEngagement}/5
    - Learning time: ${Math.round(analytics.timeSpentLearning / 60)} hours
    
    Provide:
    1. Overall assessment of progress
    2. What's going well (celebrate!)
    3. Areas for gentle attention
    4. Specific next steps for parents
    5. Encouragement and perspective
    `;

    return await this.aiGenerator.openRouter.generateContent(
      'parent_support',
      'You are a supportive child development expert providing encouraging guidance to homeschooling parents.',
      guidancePrompt,
      { temperature: 0.8 }
    );
  }

  calculateAge(birthDate) {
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

## Step 4: AI API Routes

### 4.1 Parent Assistant API
Create `src/routes/api/ai/parent-assistant/+server.js`:
```javascript
import { json } from '@sveltejs/kit';
import { ParentAssistant } from '$lib/services/parentAssistant.js';

const assistant = new ParentAssistant();

export async function POST({ request, locals }) {
  try {
    if (!locals.parent) {
      return json({ error: 'Authentication required' }, { status: 401 });
    }

    const { question, childProfile, conversationHistory } = await request.json();

    if (!question?.trim()) {
      return json({ error: 'Question is required' }, { status: 400 });
    }

    const response = await assistant.respondToParentQuestion(
      locals.parent.id,
      question,
      { childProfile }
    );

    return json(response);

  } catch (error) {
    console.error('Parent Assistant Error:', error);
    return json({ 
      error: 'Failed to generate response. Please try again.' 
    }, { status: 500 });
  }
}
```

### 4.2 Content Generation API
Create `src/routes/api/ai/generate-content/+server.js`:
```javascript
import { json } from '@sveltejs/kit';
import { AIContentGenerator } from '$lib/services/aiContentGenerator.js';

const generator = new AIContentGenerator();

export async function POST({ request, locals }) {
  try {
    if (!locals.parent) {
      return json({ error: 'Authentication required' }, { status: 401 });
    }

    const { type, domain, concept, childProfile, difficulty, customOptions } = await request.json();

    let result;

    switch (type) {
      case 'learning_module':
        result = await generator.generateLearningModule(domain, concept, childProfile, difficulty);
        break;
        
      case 'activity':
        result = await generator.generateCustomActivity(
          customOptions.activityType, 
          concept, 
          childProfile.interests || [], 
          customOptions.duration || 15
        );
        break;
        
      case 'parent_guidance':
        result = await generator.generateParentGuidance(
          concept, 
          customOptions.difficultyArea, 
          customOptions.parentConfidence || 3
        );
        break;
        
      default:
        return json({ error: 'Invalid content type' }, { status: 400 });
    }

    return json({
      success: true,
      content: result,
      type: type
    });

  } catch (error) {
    console.error('Content Generation Error:', error);
    return json({ 
      error: 'Failed to generate content. Please try again.' 
    }, { status: 500 });
  }
}
```

### 4.3 Learning Analytics API
Create `src/routes/api/ai/learning-analytics/+server.js`:
```javascript
import { json } from '@sveltejs/kit';
import { LearningAnalytics } from '$lib/services/learningAnalytics.js';

const analytics = new LearningAnalytics();

export async function POST({ request, locals }) {
  try {
    if (!locals.parent) {
      return json({ error: 'Authentication required' }, { status: 401 });
    }

    const { childId, timeframe } = await request.json();

    if (!childId) {
      return json({ error: 'Child ID is required' }, { status: 400 });
    }

    const recommendations = await analytics.generatePersonalizedRecommendations(childId);

    return json({
      success: true,
      ...recommendations
    });

  } catch (error) {
    console.error('Learning Analytics Error:', error);
    return json({ 
      error: 'Failed to generate analytics. Please try again.' 
    }, { status: 500 });
  }
}
```

## Success Criteria for Phase 4

- ✅ OpenRouter integration functional
- ✅ AI content generation working
- ✅ Parent support chatbot implemented
- ✅ Learning analytics and recommendations active
- ✅ Content review and approval workflow in place
- ✅ Error handling and fallbacks implemented

## Next Steps

Upon successful completion of Phase 4:
1. Move to Phase 5: Parent Tools & Analytics
2. Build comprehensive dashboard
3. Implement progress tracking visualizations
4. Create parent confidence assessment tools

## Troubleshooting

### Common Issues:
1. **OpenRouter API Errors**: Check API key and model availability
2. **Response Quality Issues**: Adjust system prompts and temperature settings
3. **Rate Limiting**: Implement request queuing and caching
4. **Content Review Workflow**: Ensure parent approval process works

### Testing Commands:
```bash
# Test AI content generation
curl -X POST http://localhost:5173/api/ai/generate-content \
  -H "Content-Type: application/json" \
  -d '{"type":"activity","concept":"letter A","childProfile":{"interests":["animals"],"age":5}}'

# Test parent assistant
curl -X POST http://localhost:5173/api/ai/parent-assistant \
  -H "Content-Type: application/json" \
  -d '{"question":"My child is struggling with letter recognition"}'
```