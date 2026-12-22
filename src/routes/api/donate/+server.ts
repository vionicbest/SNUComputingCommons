import { json, error } from '@sveltejs/kit';
import type { RequestHandler } from './$types';
import { saveDonation } from '$lib/server/donations';

const EMAIL = /^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$/i;
const PHONE = /^[0-9]{3}-+[0-9]{3,4}-+[0-9]{4}$/;

// 같은 IP에서 1분에 5건까지만 받는다 (단순 도배 방지).
const WINDOW_MS = 60_000;
const LIMIT = 5;
const hits = new Map<string, number[]>();

function rateLimited(ip: string): boolean {
	const now = Date.now();
	const recent = (hits.get(ip) ?? []).filter((t) => now - t < WINDOW_MS);
	recent.push(now);
	hits.set(ip, recent);
	if (hits.size > 10_000) hits.clear();
	return recent.length > LIMIT;
}

export const POST: RequestHandler = async ({ request, url, getClientAddress }) => {
	// 다른 사이트에서 보낸 요청 차단 (CSRF 방지). 배포 시 .env 의 ORIGIN 이 실제 도메인과 같아야 한다.
	const origin = request.headers.get('origin');
	if (origin !== url.origin) throw error(403, '허용되지 않은 요청입니다.');

	if (rateLimited(getClientAddress())) throw error(429, '잠시 후 다시 시도해 주세요.');

	let body: Record<string, unknown>;
	try {
		body = await request.json();
	} catch {
		throw error(400, '잘못된 요청입니다.');
	}

	const name = String(body.name ?? '').trim();
	const pn = String(body.pn ?? '').trim();
	const email = String(body.email ?? '').trim();

	if (!name || name.length > 50) throw error(400, '이름을 확인해 주세요.');
	if (!PHONE.test(pn)) throw error(400, '전화번호를 확인해 주세요.');
	if (!EMAIL.test(email) || email.length > 100) throw error(400, '이메일을 확인해 주세요.');

	try {
		await saveDonation({ name, pn, email });
	} catch {
		throw error(500, '저장에 실패했습니다.');
	}
	return json({ ok: true });
};
