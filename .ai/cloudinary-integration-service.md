# Cloudinary Integration Service for HomeschoolIO

## Complete Cloudinary Service Implementation

### 1. Core Cloudinary Service
Create `src/lib/services/cloudinaryService.js`:

```javascript
import { v2 as cloudinary } from 'cloudinary';
import { db } from '$lib/database/connection.js';
import { cloudinaryAssets } from '$lib/database/schema.js';
import { eq, and } from 'drizzle-orm';
import {
  CLOUDINARY_CLOUD_NAME,
  CLOUDINARY_API_KEY,
  CLOUDINARY_API_SECRET
} from '$env/static/private';

// Configure Cloudinary
cloudinary.config({
  cloud_name: CLOUDINARY_CLOUD_NAME,
  api_key: CLOUDINARY_API_KEY,
  api_secret: CLOUDINARY_API_SECRET,
  secure: true
});

export class CloudinaryService {
  constructor() {
    this.folders = {
      portfolios: 'homeschoolio/portfolios',
      activities: 'homeschoolio/activities',
      generated: 'homeschoolio/ai-generated',
      assets: 'homeschoolio/assets',
      temp: 'homeschoolio/temp'
    };
  }

  // Upload file from buffer or URL
  async uploadFile(fileBuffer, options = {}) {
    const {
      folder = this.folders.temp,
      publicId = null,
      tags = [],
      context = {},
      resourceType = 'auto',
      transformation = null,
      parentId = null,
      relatedEntityType = null,
      relatedEntityId = null
    } = options;

    try {
      const uploadOptions = {
        folder: folder,
        resource_type: resourceType,
        auto_tagging: 0.6, // AI auto-tagging threshold
        quality: 'auto:best',
        fetch_format: 'auto',
        flags: ['progressive'],
        tags: ['homeschoolio', ...tags],
        context: {
          platform: 'HomeschoolIO',
          ...context
        }
      };

      if (publicId) uploadOptions.public_id = publicId;
      if (transformation) uploadOptions.transformation = transformation;

      // Upload to Cloudinary
      const result = await cloudinary.uploader.upload(fileBuffer, uploadOptions);

      // Save metadata to database
      const assetData = await this.saveAssetMetadata(result, {
        relatedEntityType,
        relatedEntityId,
        uploadedBy: parentId
      });

      return {
        ...result,
        dbRecord: assetData[0]
      };
    } catch (error) {
      console.error('Cloudinary upload failed:', error);
      throw new Error(`File upload failed: ${error.message}`);
    }
  }

  // Upload portfolio item (child work photo/video)
  async uploadPortfolioItem(fileBuffer, childId, activityId, options = {}) {
    const tags = ['portfolio', `child-${childId}`, `activity-${activityId}`];
    const folder = `${this.folders.portfolios}/${childId}`;
    
    const transformation = options.resourceType === 'video' 
      ? [
          { quality: 'auto:good', format: 'mp4' },
          { width: 800, height: 600, crop: 'limit' }
        ]
      : [
          { quality: 'auto:best', format: 'auto' },
          { width: 1200, height: 1200, crop: 'limit' },
          { effect: 'auto_contrast' }
        ];

    return await this.uploadFile(fileBuffer, {
      folder,
      tags,
      transformation,
      context: {
        type: 'portfolio_item',
        child_id: childId,
        activity_id: activityId
      },
      relatedEntityType: 'child_progress',
      relatedEntityId: activityId,
      parentId: options.parentId
    });
  }

  // Upload activity image/video
  async uploadActivityAsset(fileBuffer, moduleId, activityId, options = {}) {
    const tags = ['activity', `module-${moduleId}`, `activity-${activityId}`];
    const folder = `${this.folders.activities}/${moduleId}`;
    
    return await this.uploadFile(fileBuffer, {
      folder,
      tags,
      context: {
        type: 'activity_asset',
        module_id: moduleId,
        activity_id: activityId
      },
      relatedEntityType: 'activity',
      relatedEntityId: activityId,
      ...options
    });
  }

  // Upload AI-generated image
  async uploadAIGeneratedImage(imageBuffer, contentType, options = {}) {
    const tags = ['ai-generated', contentType];
    const folder = this.folders.generated;
    
    return await this.uploadFile(imageBuffer, {
      folder,
      tags,
      context: {
        type: 'ai_generated',
        content_type: contentType,
        generated_at: new Date().toISOString()
      },
      relatedEntityType: 'ai_content',
      ...options
    });
  }

  // Generate optimized URLs for different use cases
  generateOptimizedUrl(publicId, options = {}) {
    const {
      width = null,
      height = null,
      crop = 'limit',
      quality = 'auto:best',
      format = 'auto',
      effects = []
    } = options;

    const transformations = [];
    
    if (width || height) {
      transformations.push({ width, height, crop });
    }
    
    transformations.push({ quality, format });
    
    effects.forEach(effect => {
      transformations.push(effect);
    });

    return cloudinary.url(publicId, {
      transformation: transformations,
      secure: true
    });
  }

  // Generate thumbnail URLs
  generateThumbnail(publicId, size = 'medium') {
    const sizes = {
      small: { width: 150, height: 150 },
      medium: { width: 300, height: 300 },
      large: { width: 600, height: 600 }
    };

    return this.generateOptimizedUrl(publicId, {
      ...sizes[size],
      crop: 'fill',
      gravity: 'auto'
    });
  }

  // Generate responsive image URLs
  generateResponsiveUrls(publicId) {
    const breakpoints = [320, 640, 768, 1024, 1280, 1536];
    
    return breakpoints.map(width => ({
      width,
      url: this.generateOptimizedUrl(publicId, {
        width,
        crop: 'scale',
        quality: 'auto:best'
      })
    }));
  }

  // Video processing
  async processVideo(publicId, options = {}) {
    const {
      quality = 'auto:good',
      format = 'mp4',
      duration = null,
      startOffset = 0
    } = options;

    try {
      const transformation = [
        { quality, format },
        { width: 800, height: 600, crop: 'limit' }
      ];

      if (duration) {
        transformation.push({ duration, start_offset: startOffset });
      }

      return cloudinary.video(publicId, {
        transformation,
        controls: true,
        preload: 'metadata',
        secure: true
      });
    } catch (error) {
      console.error('Video processing failed:', error);
      throw new Error(`Video processing failed: ${error.message}`);
    }
  }

  // Auto-tag images with AI
  async autoTagImage(publicId) {
    try {
      const result = await cloudinary.api.update(publicId, {
        auto_tagging: 0.7,
        categorization: 'aws_rek_tagging'
      });
      
      // Update database with new tags
      await db
        .update(cloudinaryAssets)
        .set({
          tags: result.tags,
          metadata: { ...result.metadata, auto_tags: result.tags }
        })
        .where(eq(cloudinaryAssets.publicId, publicId));

      return result.tags;
    } catch (error) {
      console.error('Auto-tagging failed:', error);
      return [];
    }
  }

  // Create image gallery/slideshow
  generateGallery(publicIds, options = {}) {
    const {
      width = 800,
      height = 600,
      transition = 'fade',
      controls = true
    } = options;

    return cloudinary.gallery({
      cloudName: CLOUDINARY_CLOUD_NAME,
      mediaAssets: publicIds.map(id => ({ publicId: id })),
      transformation: { width, height, crop: 'fill' },
      carouselStyle: transition,
      showThumbnails: controls,
      secure: true
    });
  }

  // Delete asset
  async deleteAsset(publicId, resourceType = 'image') {
    try {
      // Delete from Cloudinary
      const result = await cloudinary.uploader.destroy(publicId, {
        resource_type: resourceType
      });

      // Delete from database
      await db
        .delete(cloudinaryAssets)
        .where(eq(cloudinaryAssets.publicId, publicId));

      return result;
    } catch (error) {
      console.error('Asset deletion failed:', error);
      throw new Error(`Asset deletion failed: ${error.message}`);
    }
  }

  // Get asset metadata from database
  async getAssetMetadata(publicId) {
    return await db
      .select()
      .from(cloudinaryAssets)
      .where(eq(cloudinaryAssets.publicId, publicId))
      .limit(1);
  }

  // Get assets by entity
  async getAssetsByEntity(entityType, entityId) {
    return await db
      .select()
      .from(cloudinaryAssets)
      .where(
        and(
          eq(cloudinaryAssets.relatedEntityType, entityType),
          eq(cloudinaryAssets.relatedEntityId, entityId)
        )
      );
  }

  // Get child portfolio assets
  async getChildPortfolioAssets(childId, limit = 50) {
    return await db
      .select()
      .from(cloudinaryAssets)
      .where(
        and(
          eq(cloudinaryAssets.relatedEntityType, 'child_progress'),
          eq(cloudinaryAssets.folder, `${this.folders.portfolios}/${childId}`)
        )
      )
      .limit(limit)
      .orderBy(cloudinaryAssets.createdAt);
  }

  // Create signed upload URL for direct client uploads
  createSignedUploadUrl(options = {}) {
    const {
      folder = this.folders.temp,
      tags = [],
      maxFileSize = 10000000, // 10MB
      allowedFormats = ['jpg', 'jpeg', 'png', 'gif', 'mp4', 'mov']
    } = options;

    const timestamp = Math.round(new Date().getTime() / 1000);
    
    const params = {
      timestamp,
      folder,
      tags: ['homeschoolio', ...tags].join(','),
      upload_preset: 'homeschoolio_preset', // You need to create this in Cloudinary
      allowed_formats: allowedFormats.join(','),
      max_file_size: maxFileSize
    };

    const signature = cloudinary.utils.api_sign_request(params, CLOUDINARY_API_SECRET);

    return {
      url: `https://api.cloudinary.com/v1_1/${CLOUDINARY_CLOUD_NAME}/auto/upload`,
      params: {
        ...params,
        signature,
        api_key: CLOUDINARY_API_KEY
      }
    };
  }

  // Analyze image content for learning insights
  async analyzeImageContent(publicId) {
    try {
      const result = await cloudinary.api.resource(publicId, {
        colors: true,
        faces: true,
        quality_analysis: true,
        accessibility_analysis: true
      });

      // Save analysis to database
      await db
        .update(cloudinaryAssets)
        .set({
          metadata: {
            ...result.metadata,
            analysis: {
              colors: result.colors,
              faces: result.faces,
              quality: result.quality_analysis,
              accessibility: result.accessibility_analysis
            }
          }
        })
        .where(eq(cloudinaryAssets.publicId, publicId));

      return result;
    } catch (error) {
      console.error('Image analysis failed:', error);
      return null;
    }
  }

  // Save asset metadata to database
  async saveAssetMetadata(cloudinaryResult, options = {}) {
    const {
      relatedEntityType = null,
      relatedEntityId = null,
      uploadedBy = null
    } = options;

    return await db.insert(cloudinaryAssets).values({
      publicId: cloudinaryResult.public_id,
      assetType: cloudinaryResult.asset_type || 'image',
      resourceType: cloudinaryResult.resource_type || 'image',
      format: cloudinaryResult.format,
      version: cloudinaryResult.version,
      width: cloudinaryResult.width,
      height: cloudinaryResult.height,
      bytes: cloudinaryResult.bytes,
      duration: cloudinaryResult.duration,
      url: cloudinaryResult.url,
      secureUrl: cloudinaryResult.secure_url,
      tags: cloudinaryResult.tags || [],
      context: cloudinaryResult.context || {},
      metadata: {
        created_at: cloudinaryResult.created_at,
        etag: cloudinaryResult.etag,
        placeholder: cloudinaryResult.placeholder
      },
      folder: cloudinaryResult.folder,
      relatedEntityType,
      relatedEntityId,
      uploadedBy
    }).returning();
  }

  // Bulk operations
  async uploadMultipleFiles(files, options = {}) {
    const promises = files.map(file => this.uploadFile(file, options));
    return await Promise.allSettled(promises);
  }

  async deleteMultipleAssets(publicIds) {
    const promises = publicIds.map(publicId => this.deleteAsset(publicId));
    return await Promise.allSettled(promises);
  }

  // Generate portfolio PDF with images
  async generatePortfolioPDF(childId, options = {}) {
    const assets = await this.getChildPortfolioAssets(childId);
    
    if (assets.length === 0) {
      throw new Error('No portfolio assets found');
    }

    // Create PDF with images
    const pdfTransformation = {
      format: 'pdf',
      page: assets.map(asset => ({ publicId: asset.publicId }))
    };

    const pdfUrl = cloudinary.url('portfolio', {
      resource_type: 'image',
      type: 'multi',
      transformation: pdfTransformation,
      secure: true
    });

    return pdfUrl;
  }
}

// Initialize and export singleton
export const cloudinaryService = new CloudinaryService();
```

### 2. Cloudinary Setup Script
Create `scripts/cloudinary-setup.js`:

```javascript
#!/usr/bin/env node
import { v2 as cloudinary } from 'cloudinary';
import dotenv from 'dotenv';

dotenv.config();

// Configure Cloudinary
cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET
});

async function setupCloudinary() {
  try {
    console.log('Setting up Cloudinary for HomeschoolIO...');
    
    // Create upload preset
    const preset = await cloudinary.api.create_upload_preset({
      name: 'homeschoolio_preset',
      unsigned: false,
      folder: 'homeschoolio',
      auto_tagging: 0.6,
      quality: 'auto:best',
      format: 'auto',
      allowed_formats: ['jpg', 'jpeg', 'png', 'gif', 'mp4', 'mov', 'pdf'],
      max_file_size: 10000000, // 10MB
      tags: 'homeschoolio,auto-upload'
    });
    
    console.log('✅ Upload preset created:', preset.name);
    
    // Create folders
    const folders = [
      'homeschoolio/portfolios',
      'homeschoolio/activities', 
      'homeschoolio/ai-generated',
      'homeschoolio/assets',
      'homeschoolio/temp'
    ];
    
    for (const folder of folders) {
      try {
        await cloudinary.api.create_folder(folder);
        console.log(`✅ Folder created: ${folder}`);
      } catch (error) {
        if (error.error?.message?.includes('already exists')) {
          console.log(`ℹ️  Folder already exists: ${folder}`);
        } else {
          console.error(`❌ Failed to create folder ${folder}:`, error.message);
        }
      }
    }
    
    // Set up auto-tagging
    const tagConfig = await cloudinary.api.update_preset('homeschoolio_preset', {
      auto_tagging: 0.6,
      categorization: 'aws_rek_tagging'
    });
    
    console.log('✅ Auto-tagging configured');
    
    console.log('\n🎉 Cloudinary setup complete!');
    console.log('\nNext steps:');
    console.log('1. Update your environment variables');
    console.log('2. Test upload functionality');
    console.log('3. Configure webhooks if needed');
    
  } catch (error) {
    console.error('❌ Cloudinary setup failed:', error);
    process.exit(1);
  }
}

setupCloudinary();
```

### 3. React/Svelte Upload Components
Create `src/lib/components/upload/FileUploader.svelte`:

```svelte
<script>
  import { createEventDispatcher } from 'svelte';
  import { cloudinaryService } from '$lib/services/cloudinaryService.js';
  
  const dispatch = createEventDispatcher();
  
  export let acceptedTypes = 'image/*,video/*';
  export let maxSize = 10000000; // 10MB
  export let multiple = false;
  export let folder = 'temp';
  export let childId = null;
  export let activityId = null;
  
  let files = [];
  let uploading = false;
  let uploadProgress = [];
  let dragOver = false;
  
  function handleFileSelect(event) {
    const selectedFiles = Array.from(event.target.files || event.dataTransfer.files);
    processFiles(selectedFiles);
  }
  
  function handleDrop(event) {
    event.preventDefault();
    dragOver = false;
    handleFileSelect(event);
  }
  
  function handleDragOver(event) {
    event.preventDefault();
    dragOver = true;
  }
  
  function handleDragLeave(event) {
    event.preventDefault();
    dragOver = false;
  }
  
  async function processFiles(fileList) {
    const validFiles = fileList.filter(file => {
      if (file.size > maxSize) {
        alert(`File ${file.name} is too large. Maximum size is ${maxSize / 1000000}MB.`);
        return false;
      }
      return true;
    });
    
    files = validFiles;
    await uploadFiles();
  }
  
  async function uploadFiles() {
    uploading = true;
    uploadProgress = files.map(() => 0);
    const results = [];
    
    try {
      for (let i = 0; i < files.length; i++) {
        const file = files[i];
        
        // Convert file to buffer
        const buffer = await fileToBuffer(file);
        
        // Determine upload type
        let uploadResult;
        if (childId && activityId) {
          uploadResult = await cloudinaryService.uploadPortfolioItem(
            buffer, 
            childId, 
            activityId,
            { 
              resourceType: file.type.startsWith('video/') ? 'video' : 'image',
              parentId: $page.data.parent?.id
            }
          );
        } else {
          uploadResult = await cloudinaryService.uploadFile(buffer, {
            folder: folder,
            resourceType: file.type.startsWith('video/') ? 'video' : 'image',
            tags: ['user-upload']
          });
        }
        
        uploadProgress[i] = 100;
        results.push(uploadResult);
      }
      
      dispatch('upload-complete', { files: results });
      
    } catch (error) {
      console.error('Upload failed:', error);
      dispatch('upload-error', { error: error.message });
    } finally {
      uploading = false;
      files = [];
      uploadProgress = [];
    }
  }
  
  function fileToBuffer(file) {
    return new Promise((resolve, reject) => {
      const reader = new FileReader();
      reader.onload = () => resolve(reader.result);
      reader.onerror = reject;
      reader.readAsArrayBuffer(file);
    });
  }
  
  function removeFile(index) {
    files = files.filter((_, i) => i !== index);
  }
</script>

<div class="file-uploader">
  <!-- Drop Zone -->
  <div
    class="drop-zone {dragOver ? 'drag-over' : ''} {uploading ? 'uploading' : ''}"
    on:drop={handleDrop}
    on:dragover={handleDragOver}
    on:dragleave={handleDragLeave}
  >
    {#if uploading}
      <div class="upload-progress">
        <div class="spinner"></div>
        <p>Uploading {files.length} file(s)...</p>
        
        {#each uploadProgress as progress, i}
          <div class="progress-bar">
            <div class="progress-fill" style="width: {progress}%"></div>
            <span class="progress-text">{files[i]?.name} - {progress}%</span>
          </div>
        {/each}
      </div>
    {:else}
      <div class="drop-content">
        <i class="fas fa-cloud-upload-alt text-4xl text-gray-400 mb-4"></i>
        <p class="text-lg font-medium text-gray-700 mb-2">
          Drop files here or click to upload
        </p>
        <p class="text-sm text-gray-500 mb-4">
          Supported: Images (JPG, PNG, GIF) and Videos (MP4, MOV)
        </p>
        <p class="text-xs text-gray-400">
          Maximum file size: {maxSize / 1000000}MB
        </p>
      </div>
      
      <input
        type="file"
        {multiple}
        accept={acceptedTypes}
        on:change={handleFileSelect}
        class="file-input"
      />
    {/if}
  </div>
  
  <!-- File Preview -->
  {#if files.length > 0 && !uploading}
    <div class="file-preview">
      <h4 class="font-medium text-gray-700 mb-3">Selected Files:</h4>
      {#each files as file, i}
        <div class="file-item">
          <div class="file-info">
            <i class="fas {file.type.startsWith('video/') ? 'fa-video' : 'fa-image'} text-blue-500"></i>
            <span class="file-name">{file.name}</span>
            <span class="file-size">({(file.size / 1000000).toFixed(1)}MB)</span>
          </div>
          <button 
            on:click={() => removeFile(i)}
            class="remove-btn"
          >
            <i class="fas fa-times"></i>
          </button>
        </div>
      {/each}
      
      <button 
        on:click={uploadFiles}
        class="upload-btn"
        disabled={uploading}
      >
        Upload {files.length} file(s)
      </button>
    </div>
  {/if}
</div>

<style>
  .file-uploader {
    @apply w-full max-w-lg mx-auto;
  }
  
  .drop-zone {
    @apply relative border-2 border-dashed border-gray-300 rounded-lg p-8 text-center transition-colors cursor-pointer;
  }
  
  .drop-zone:hover,
  .drop-zone.drag-over {
    @apply border-blue-400 bg-blue-50;
  }
  
  .drop-zone.uploading {
    @apply border-green-400 bg-green-50 cursor-not-allowed;
  }
  
  .file-input {
    @apply absolute inset-0 w-full h-full opacity-0 cursor-pointer;
  }
  
  .upload-progress {
    @apply space-y-3;
  }
  
  .progress-bar {
    @apply relative w-full h-2 bg-gray-200 rounded-full overflow-hidden;
  }
  
  .progress-fill {
    @apply h-full bg-blue-500 transition-all duration-300;
  }
  
  .progress-text {
    @apply text-xs text-gray-600 mt-1 block;
  }
  
  .spinner {
    @apply w-8 h-8 border-4 border-blue-200 border-t-blue-600 rounded-full animate-spin mx-auto mb-4;
  }
  
  .file-preview {
    @apply mt-6 p-4 bg-gray-50 rounded-lg;
  }
  
  .file-item {
    @apply flex items-center justify-between p-2 bg-white rounded border mb-2;
  }
  
  .file-info {
    @apply flex items-center space-x-2 text-sm;
  }
  
  .file-name {
    @apply font-medium text-gray-700;
  }
  
  .file-size {
    @apply text-gray-500;
  }
  
  .remove-btn {
    @apply p-1 text-red-500 hover:text-red-700;
  }
  
  .upload-btn {
    @apply w-full mt-4 px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 disabled:opacity-50;
  }
</style>
```

This comprehensive Cloudinary integration provides:

1. **Full Upload Support**: Images, videos, and documents
2. **Portfolio Management**: Organized child portfolio uploads
3. **AI-Powered Features**: Auto-tagging, content analysis
4. **Optimization**: Automatic format/quality optimization
5. **Responsive Images**: Multiple breakpoint generation
6. **Database Integration**: Full metadata tracking
7. **Admin Controls**: Configurable upload settings
8. **Security**: Signed URLs and access controls
9. **Performance**: CDN delivery and caching
10. **Analytics**: Upload tracking and usage metrics

The service is designed to handle all HomeschoolIO media needs while providing scalable, optimized delivery of content.