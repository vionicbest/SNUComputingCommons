<script lang="ts">
  import './page.css';
  import MediaQuery from '../mediaQuery.svelte';
  import { assets, base } from '$app/paths';

  let currentImageIndex = 0;

  const backgroundImageUrls = [
    '/images/page1.png',
    '/images/page2.png',
    '/images/page3.png',
    '/images/page4.png',
    '/images/page5.png',
    '/images/page6.png',
    '/images/page7.png',
    '/images/page8.png',
    '/images/page9.png',
    '/images/page10.png',
  ]
  const backgroundImageUrlsForTablet = [
    '/images/p1.png',
    '/images/p2.png',
    '/images/p3.png',
    '/images/p4.png',
    '/images/p5.png',
    '/images/p6.png',
    '/images/p7.png',
    '/images/p8.png',
    '/images/p9.png',
    '/images/p10.png',
  ]
  const backgroundTextUrlsForTablet = [
    '/images/p1_text.png',
    '/images/p2_text.png',
    '/images/p3_text.png',
    '/images/p4_text.png',
    '/images/p5_text.png',
    '/images/p6_text.png',
    '/images/p7_text.png',
    '/images/p8_text.png',
    '/images/p9_text.png',
    '/images/p10_text.png',

  ]
  const backgroundImageUrlsForMobile = [
    '/images/p01.png',
    '/images/p02.png',
    '/images/p03.png',
    '/images/p04.png',
    '/images/p05.png',
    '/images/p06.png',
    '/images/p07.png',
    '/images/p08.png',
    '/images/p09.png',
    '/images/p010.png',
  ]
  function nextBackgroundImage() {
    currentImageIndex = (currentImageIndex + 1) % backgroundImageUrls.length;
  }
  function prevBackgroundImage() {
    if (currentImageIndex - 1 <= 0) {
      currentImageIndex += 10;
    }
    currentImageIndex = (currentImageIndex - 1) % backgroundImageUrls.length;
  }

</script>

<div class="route-home">
<MediaQuery query="(min-width: 1281px)" let:matches>
  {#if matches}
  <div class='page' style="background-image: url('{backgroundImageUrls[currentImageIndex]}')">
    <div class='main'>
      <div class='head'>
        <div class='child logo'>
          <img src='{base}/images/snu_logo_2.svg' alt='snu logo' />
        </div>
        <a href='{base}/' class='child title'>
          <img src='{base}/images/computingcommons_logo_2.svg' alt='cc logo' />
        </a>
        <div class='child right'/>
      </div>
      <div class='body'>
        <button class='child arrow left' on:click={prevBackgroundImage}>
          <img src='{base}/images/arrow_left.png' alt='larrow' />
        </button>
        <div class='child text'>
        </div>
        <button class='child arrow right' on:click={nextBackgroundImage}>
          <img src='{base}/images/arrow_right.png' alt='rarrow' />
        </button>
      </div>
      <div class="pbar">
        <img src='{base}/images/scroll.png' alt='scroll'/>
      </div>
    </div>
    <div class='footer'>
      <div class='blocks'>
        <a href='{base}/files/SNU_computing Commons pamphlet_20231026_compressed.pdf' download>
          <img src='{base}/images/webbutton_1.png' alt='download pdf' />
        </a>
        <a href='{base}/files/cc-final-report-231016.pdf' download>
          <img src='{base}/images/webbutton_2.png' alt='download pdf' />
        </a>
        <a href='{base}/donate'>
          <img src='{base}/images/webbutton_3.png' alt='donate' />
        </a>
      </div>
      <div class='description'>
        <div class='child left' />
        <div class='child snu'>
          Computer Science and Engineering, Seoul National University
        </div>
        <div class='child contact'>
          문의 | (02) 880-7288 (서울대학교 컴퓨터공학부 행정실)
        </div>
      </div>
    </div>
  </div>
  {/if}
</MediaQuery>

<MediaQuery query="(min-width: 481px) and (max-width: 1280px)" let:matches>
	{#if matches}
	<div class="root tablet">
    <div class='page'>
      <div class='main'>
        <div class='head'>
          <div class='child logo'>
            <img src='{base}/images/snu_3.svg' alt='snu logo' />
          </div>
          <a href='{base}/' class='child title'>
            <img src='{base}/images/computingcommons_logo_2.svg' alt='cc logo' />
          </a>
          <div class='child right'/>
        </div>
        <div class='body' style="background-image: url('{backgroundImageUrlsForTablet[currentImageIndex]}')">
          <button class='child arrow left' on:click={prevBackgroundImage}>
            <img src='{base}/images/arrow_left.png' alt='larrow' />
          </button>
          <div class='child text'>
            <img src='{base}{backgroundTextUrlsForTablet[currentImageIndex]}' alt='text' />
          </div>
          <button class='child arrow right' on:click={nextBackgroundImage}>
            <img src='{base}/images/arrow_right.png' alt='rarrow' />
          </button>
        </div>
      </div>
      <div class='footer'>
        <div class='blocks'>
          <a href='{base}/files/SNU_computing Commons pamphlet_20231026_compressed.pdf' download>
            <img src='{base}/images/tabletbutton_1.png' alt='download pdf' />
          </a>
          <a href='{base}/files/cc-final-report-231016.pdf' download>
            <img src='{base}/images/tabletbutton_2.png' alt='download pdf' />
          </a>
          <a href='{base}/donate'>
            <img src='{base}/images/tabletbutton_3.png' alt='donate' />
          </a>
        </div>
        <div class='description'>
          <div class='child snu'>
            Computer Science and Engineering, Seoul National University
          </div>
        </div>
      </div>
    </div>
	</div>
	{/if}
</MediaQuery>

<MediaQuery query="(max-width: 480px)" let:matches>
	{#if matches}
  <div class='page'>
    <div class='main'>
      <div class='head'>
        <div class='child logo'>
          <img src='{base}/images/logo_snu_1.png' alt='snu logo' />
        </div>
        <a href='{base}/' class='child title'>
          <img src='{base}/images/logo_computingcommons_1.png' alt='cc logo' />
        </a>
        <div class='child right'/>
      </div>
      <div class='body' style="background-image: url('{backgroundImageUrlsForMobile[currentImageIndex]}')">
        <button class='child arrow left' on:click={prevBackgroundImage}>
          <img src='{base}/images/arrow_left_1.png' alt='larrow' />
        </button>
        <div class='child text'>
        </div>
        <button class='child arrow right' on:click={nextBackgroundImage}>
          <img src='{base}/images/arrow_right_1.png' alt='rarrow' />
        </button>
      </div>
    </div>
    <div class='footer'>
      <div class='blocks'>
        <a href='{base}/files/SNU_computing Commons pamphlet_20231026_compressed.pdf' download>
          <img src='{base}/images/mobilebutton_1.png' alt='download pdf' />
        </a>
        <a href='{base}/files/cc-final-report-231016.pdf' download>
          <img src='{base}/images/mobilebutton_2.png' alt='download pdf' />
        </a>
        <a href='{base}/donate'>
          <img src='{base}/images/mobilebutton_3.png' alt='donate' />
        </a>
      </div>
      <div class='description'>
        <div class='child snu'>
          Computer Science and Engineering, Seoul National University
        </div>
      </div>
    </div>
	</div>
	{/if}
</MediaQuery>
</div>
