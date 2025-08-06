#!/usr/bin/env node
import { v2 as cloudinary } from 'cloudinary';
import dotenv from 'dotenv';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

// Load environment variables
dotenv.config({ path: join(__dirname, '../.env.local') });

// Configure Cloudinary
cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET
});

async function setupCloudinary() {
  try {
    console.log('🚀 Setting up Cloudinary for HomeschoolIO...');
    
    if (!process.env.CLOUDINARY_CLOUD_NAME || !process.env.CLOUDINARY_API_KEY || !process.env.CLOUDINARY_API_SECRET) {
      console.log('⚠️  Cloudinary environment variables not set. Skipping setup.');
      console.log('   Please configure CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, and CLOUDINARY_API_SECRET');
      return;
    }

    // Test connection
    const result = await cloudinary.api.ping();
    if (result.status !== 'ok') {
      throw new Error('Cloudinary connection test failed');
    }
    console.log('✅ Cloudinary connection successful');
    
    // Create upload preset
    try {
      const preset = await cloudinary.api.create_upload_preset({
        name: 'homeschoolio_preset',
        unsigned: false,
        folder: 'homeschoolio',
        auto_tagging: 0.6,
        quality: 'auto:best',
        format: 'auto',
        allowed_formats: ['jpg', 'jpeg', 'png', 'gif', 'mp4', 'mov', 'pdf'],
        max_file_size: 10000000, // 10MB
        tags: 'homeschoolio,auto-upload',
        transformation: [
          { quality: 'auto:best' },
          { fetch_format: 'auto' }
        ]
      });
      
      console.log('✅ Upload preset created:', preset.name);
    } catch (error) {
      if (error.error?.message?.includes('already exists')) {
        console.log('ℹ️  Upload preset already exists: homeschoolio_preset');
      } else {
        console.error('❌ Failed to create upload preset:', error.message);
      }
    }
    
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
    
    // Update preset with auto-tagging
    try {
      await cloudinary.api.update_preset('homeschoolio_preset', {
        auto_tagging: 0.6,
        categorization: 'aws_rek_tagging'
      });
      
      console.log('✅ Auto-tagging configured');
    } catch (error) {
      console.log('ℹ️  Auto-tagging may not be available on this plan:', error.message);
    }
    
    console.log('\n🎉 Cloudinary setup complete!');
    console.log('\nNext steps:');
    console.log('1. ✅ Environment variables configured');
    console.log('2. ✅ Upload presets created');
    console.log('3. ✅ Folder structure established');
    console.log('4. 🔄 Ready for portfolio uploads and AI-generated content');
    
    // Display configuration summary
    console.log('\n📋 Configuration Summary:');
    console.log(`   Cloud Name: ${process.env.CLOUDINARY_CLOUD_NAME}`);
    console.log(`   Upload Preset: homeschoolio_preset`);
    console.log('   Auto-optimization: Enabled');
    console.log('   Max File Size: 10MB');
    console.log('   Supported Formats: Images, Videos, PDFs');
    
  } catch (error) {
    console.error('❌ Cloudinary setup failed:', error.message);
    console.error('   Please check your Cloudinary credentials and try again.');
    process.exit(1);
  }
}

setupCloudinary();