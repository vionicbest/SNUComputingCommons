<script lang="ts">
  import './page.css';
  import MediaQuery from '../../mediaQuery.svelte';
  import { assets, base } from '$app/paths';
  import { goto } from '$app/navigation';
  let name = '';
  let pn = '';
  let email = '';
  let email_regex = /[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$/;
  let pn_regex = /^[0-9]{3}[-]+[0-9]{4}[-]+[0-9]{4}$/;
  let isNameError = false;
  let isPnError = false;
  let isEmailError = false;

  function checkName() {
    if (name == '') {
      isNameError = true;
    } else {
      isNameError = false;
    }
  }

  function checkPhoneNumber() {
    isPnError = !pn_regex.test(pn);
  }

  function checkEmail() {
    isEmailError = !email_regex.test(email);
  }

  let submitting = false;
  let submitError = '';

  async function donate () {
    checkName();
    checkPhoneNumber();
    checkEmail();
    if (isNameError || isPnError || isEmailError || submitting) {
      return;
    }
    submitting = true;
    submitError = '';
    try {
      const res = await fetch(`${base}/api/donate`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name, email, pn })
      });
      if (!res.ok) throw new Error(String(res.status));
      goto(`${base}/thanks`);
    } catch (e) {
      submitError = '전송에 실패했습니다. 잠시 후 다시 시도하시거나 전화로 문의해 주세요.';
    } finally {
      submitting = false;
    }
  }
</script>

<div class="route-donate">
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
              <div class='desc'>
                아래의 전화번호로 연락을 주시거나, 성함과 연락처를 입력해주시면 기부 관련한 상세한 안내를 해드리겠습니다.
              </div>
              <div class='contact'>
                <div class='pn'>
                  {"(02) 880-7288"}
                </div>
                <div class='name'>
                  서울대학교 컴퓨터공학부 Computing Commons 기금안내 담당 박지혜
                </div>
              </div>
              <div class='inputFieldWrapper'>
                <div class='inputField'>
                  <div class='inputContainer'>
                    <div class='in nameField'>
                      <div class='label'>
                        성함
                      </div>
                      <input class='field' bind:value={name} placeholder="홍길동"/>
                    </div>
                    {#if isNameError}
                    <div class='err pntext'>이름을 입력해 주세요.</div>
                    {/if}
                    <div class='in pnField'>
                      <div class='label'>
                        전화번호
                      </div>
                      <input class='field' bind:value={pn} placeholder="010-1234-5678"/>
                    </div>
                    {#if isPnError}
                    <div class='err pntext'>전화번호 양식이 올바르지 않습니다.</div>
                    {/if}
                    <div class='in emailField'>
                      <div class='label'>
                        이메일
                      </div>
                      <input class='field' bind:value={email} placeholder="test@example.com"/>
                    </div>
                    {#if isEmailError}
                    <div class='err emailtext'>이메일 양식이 올바르지 않습니다.</div>
                    {/if}
                  {#if submitError}
                  <div class='err'>{submitError}</div>
                  {/if}
                  </div>
                  <div class='sendButtonWrapper'>
                    <button on:click={donate} disabled={submitting}>
                      <img src='{base}/images/p11_button.png' alt='sendButton'/>
                    </button>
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
              <div class='desc'>
                아래의 전화번호로 연락을 주시거나, 성함과 연락처를 입력해주시면 기부 관련한 상세한 안내를 해드리겠습니다.
              </div>
              <div class='contact'>
                <div class='pn'>
                  {"(02) 880-7288"}
                </div>
                <div class='name'>
                  서울대학교 컴퓨터공학부 Computing Commons 기금안내 담당 박지혜
                </div>
              </div>
              <div class='inputFieldWrapper'>
                <div class='inputField'>
                  <div class='inputContainer'>
                    <div class='in nameField'>
                      <div class='label'>
                        성함
                      </div>
                      <input class='field' bind:value={name} placeholder="홍길동"/>
                    </div>
                    {#if isNameError}
                    <div class='err pntext'>이름을 입력해 주세요.</div>
                    {/if}
                    <div class='in pnField'>
                      <div class='label'>
                        전화번호
                      </div>
                      <input class='field' bind:value={pn} placeholder="010-1234-5678"/>
                    </div>
                    {#if isPnError}
                    <div class='err pntext'>전화번호 양식이 올바르지 않습니다.</div>
                    {/if}
                    <div class='in emailField'>
                      <div class='label'>
                        이메일
                      </div>
                      <input class='field' bind:value={email} placeholder="test@example.com"/>
                    </div>
                    {#if isEmailError}
                    <div class='err emailtext'>이메일 양식이 올바르지 않습니다.</div>
                    {/if}
                  {#if submitError}
                  <div class='err'>{submitError}</div>
                  {/if}
                  </div>
                  <div class='sendButtonWrapper'>
                    <button on:click={donate} disabled={submitting}>
                      <img src='{base}/images/p11_button.png' alt='sendButton'/>
                    </button>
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
              <div class='desc'>
                아래의 전화번호로 연락을 주시거나,<br /> 성함과 연락처를 입력해주시면<br /> 기부 관련한 상세한 안내를 해드리겠습니다.
              </div>
              <div class='inputFieldWrapper'>
                <div class='inputField'>
                  <div class='inputContainer'>
                    <div class='in nameField'>
                      <div class='label'>
                        성함
                      </div>
                      <input class='field' bind:value={name} placeholder="홍길동"/>
                      {#if isNameError}
                      <div class='err pntext'>이름을 입력해 주세요.</div>
                      {/if}
                    </div>
                    <div class='in pnField'>
                      <div class='label'>
                        전화번호
                      </div>
                      <input class='field' bind:value={pn} placeholder="010-1234-5678"/>
                      {#if isPnError}
                      <div class='err pntext'>전화번호 양식이 올바르지 않습니다.</div>
                      {/if}
                    </div>
                    <div class='in emailField'>
                      <div class='label'>
                        이메일
                      </div>
                      <input class='field' bind:value={email} placeholder="test@example.com"/>
                      {#if isEmailError}
                      <div class='err emailtext'>이메일 양식이 올바르지 않습니다.</div>
                      {/if}
                    {#if submitError}
                    <div class='err'>{submitError}</div>
                    {/if}
                    </div>
                  </div>
                  <div class='sendButtonWrapper'>
                    <button on:click={donate} disabled={submitting}>
                      <img src='{base}/images/p11_button.png' alt='sendButton'/>
                    </button>
                  </div>
                </div>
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
  {/if}
</MediaQuery>
</div>
