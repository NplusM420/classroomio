<script lang="ts">
  import { embedSenjaWidget } from '$shared/senja';
  import { onMount } from 'svelte';

  export let id = '';

  onMount(() => {
    embedSenjaWidget(id);
  });
</script>

<div class="senja-embed" data-id={id} data-lazyload="false" data-spinner="false"></div>
