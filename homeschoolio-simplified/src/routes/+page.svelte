<script>
  import { onMount } from 'svelte';
  import FlowStreamReferenceIcon from 'carbon-icons-svelte/lib/FlowStreamReference.svelte';
  import ChartClusterBarIcon from 'carbon-icons-svelte/lib/ChartClusterBar.svelte';
  import MachineLearningModelIcon from 'carbon-icons-svelte/lib/MachineLearningModel.svelte';

  const animate = 'transition delay-75 duration-300 ease-in-out';
  const areas = [
    {
      title: 'Pre-Literacy',
      description:
        'Letter recognition, phonics, sight words, and early reading skills designed for 5-6 year olds'
    },
    {
      title: 'Early Math',
      description:
        'Numbers 1-20, counting, shapes, patterns, and basic addition concepts in fun, engaging ways'
    },
    {
      title: 'AI-Powered',
      description:
        'Personalized learning paths and parent guidance powered by advanced AI models'
    }
  ];

  onMount(() => {
    console.log('Welcome to HomeschoolIO');
  });
</script>

<svelte:head>
  <title>HomeschoolIO - AI-Powered Kindergarten Learning</title>
</svelte:head>

<div class="md:h-[93vh] w-screen flex items-center justify-center flex-col m-2 sm:m-0 font-sans">
  <div>
    <h3 class="dark:text-white text-4xl text-center">
      Homeschool<span class="text-primary-700">IO</span>
    </h3>
    <p class="dark:text-white text-lg text-center">
      AI-powered kindergarten learning platform for homeschooling families 🎓✨
    </p>
    <div class="text-center mt-4">
      <p class="dark:text-gray-300 text-sm">
        Powered by <span class="text-primary-600">qwen/qwen3-30b-a3b-instruct-2507</span>
      </p>
    </div>
  </div>

  <div class="flex flex-col md:flex-row mt-4">
    {#each areas as area, index}
      <div
        class="max-w-[350px] m-3 bg-white dark:bg-black rounded-md py-3 px-12 active shadow-xl border-2 hover:border-primary-700 {animate}"
      >
        <h3 class="dark:text-white text-3xl">
          {#if index === 0}
            <FlowStreamReferenceIcon size={32} class="carbon-icon dark:text-white" />
          {:else if index === 1}
            <ChartClusterBarIcon size={32} class="carbon-icon dark:text-white" />
          {:else if index === 2}
            <MachineLearningModelIcon size={32} class="carbon-icon dark:text-white" />
          {/if}
          {area.title}
        </h3>
        <p class="dark:text-white">{area.description}</p>
      </div>
    {/each}
  </div>
</div>
