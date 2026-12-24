<script lang="ts">
  import './page.css';
  import MediaQuery from '../../mediaQuery.svelte';
  import { assets, base } from '$app/paths';
</script>

<div class="route-thanks">
<MediaQuery query="(min-width: 1281px)" let:matches>
  {#if matches}
    <div class='page'>
      <div class='head'>
        <div class='child logo'>
          <img src='{base}/images/snu_logo_2.svg' alt='snu logo' />
        </div>
        <a href='{base}/' class='child title'>
          <img src='{base}/images/computingcommons_logo_2.svg' alt='cc logo' />
        </a>
        <div class='child right'/>
      </div>
      <div class='main'>
        <div class='body'>
          <div class='center'>
            <div class='info'>
              <div class='msg'>
                여러분의 기부가 서울대학교 컴퓨터공학부의 발전에 큰 힘이 됩니다.
                <br/>입력하신 연락처로 조만간 기부 방법에 대해 안내해드리겠습니다. 감사합니다.
              </div>
              <div class='contactWrapper'>
                <div class='lineWrapper'>
                  <div class='line'></div>
                </div>
                <div class='contactMsg'>
                  문의사항이 있으시다면 아래 연락처로 문의주세요.
                </div>
                <div class='contact'>
                <div class='pn'>
                  {"(02) 880-7288"}
                </div>
                <div class='name'>
                  서울대학교 컴퓨터공학부 Computing Commons 기금안내 담당 박지혜
                </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  {/if}
</MediaQuery>

<MediaQuery query="(min-width: 481px) and (max-width: 1280px)" let:matches>
  {#if matches}
    <div class='page'>
      <div class='head'>
        <div class='child logo'>
          <img src='{base}/images/snu_3.svg' alt='snu logo' />
        </div>
        <a href='{base}/' class='child title'>
          <img src='{base}/images/computingcommons_logo_2.svg' alt='cc logo' />
        </a>
        <div class='child right'/>
      </div>
      <div class='main'>
        <div class='body'>
          <div class='center'>
            <div class='info'>
              <div class='msg'>
                여러분의 기부가 서울대학교 컴퓨터공학부의 발전에 큰 힘이 됩니다.
                <br/>입력하신 연락처로 조만간 기부 방법에 대해 안내해드리겠습니다. 감사합니다.
              </div>
              <div class='contactWrapper'>
                <div class='lineWrapper'>
                  <div class='line'></div>
                </div>
                <div class='contactMsg'>
                  문의사항이 있으시다면 아래 연락처로 문의주세요.
                </div>
                <div class='contact'>
                <div class='pn'>
                  {"(02) 880-7288"}
                </div>
                <div class='name'>
                  서울대학교 컴퓨터공학부 Computing Commons 기금안내 담당 박지혜
                </div>
                </div>
              </div>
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
      <div class='head'>
        <div class='child logo'>
          <img src='{base}/images/logo_snu_1.png' alt='snu logo' />
        </div>
        <a href='{base}/' class='child title'>
          <img src='{base}/images/logo_computingcommons_1.png' alt='cc logo' />
        </a>
        <div class='child right'/>
      </div>
      <div class='main'>
        <div class='body'>
          <div class='center'>
            <div class='info'>
              <div class='msg'>
                입력하신 연락처로 <br/> 조만간 기부 방법에 대해 안내해드리겠습니다. <br/> <br/>감사합니다.
              </div>
            </div>
            <div class='contactWrapper'>
              <div class='contactMsg'>
                문의사항이 있으시다면 아래 연락처로 문의주세요.
              </div>
              <div class='contact'>
              <div class='pn'>
                {"(02) 880-7288"}
              </div>
              <div class='name'>
                서울대학교 컴퓨터공학부 <br /> Computing Commons 기금안내 담당 박지혜
              </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  {/if}
</MediaQuery>
</div>
