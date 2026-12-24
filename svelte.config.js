import adapter from '@sveltejs/adapter-node';
import { vitePreprocess } from '@sveltejs/kit/vite';

/** @type {import('@sveltejs/kit').Config} */
const config = {
	// Consult https://kit.svelte.dev/docs/integrations#preprocessors
	// for more information about preprocessors
	preprocess: vitePreprocess(),

	kit: {
		// 학교 WSCAN 점검 대응: default-src 포함 CSP 헤더를 모든 페이지에 붙인다.
		// 스타일은 모두 CSS 파일(page.css, app.css)에 두어 'unsafe-inline' 없이 동작한다.
		// <style> 태그나 HTML 의 style="..." 속성을 새로 넣으면 브라우저가 차단하므로 CSS 파일에 추가할 것.
		// (Svelte 의 style="...{값}..." 은 브라우저에서 JS 로 적용되어 차단되지 않는다.)
		csp: {
			directives: {
				'default-src': ['self'],
				'script-src': ['self'],
				'style-src': ['self'],
				'img-src': ['self'],
				'font-src': ['self'],
				'connect-src': ['self'],
				'object-src': ['none'],
				'base-uri': ['self'],
				'form-action': ['self'],
				'frame-ancestors': ['self']
			},
			mode: 'auto'
		},
		// adapter-auto only supports some environments, see https://kit.svelte.dev/docs/adapter-auto for a list.
		// If your environment is not supported or you settled on a specific environment, switch out the adapter.
		// See https://kit.svelte.dev/docs/adapters for more information about adapters.
		adapter: adapter({
			pages: 'build',
			assets: 'build',
		}),
		/*
        paths: {
               // Add this line here
            base: process.env.NODE_ENV === 'production' ? '/gh-pages' : ''
        }*/
	}
};

export default config;
