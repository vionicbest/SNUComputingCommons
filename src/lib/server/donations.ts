import { createSign } from 'node:crypto';
import { appendFile, mkdir, readFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { env } from '$env/dynamic/private';

export type Donation = { name: string; pn: string; email: string };

const SCOPE = 'https://www.googleapis.com/auth/spreadsheets';
const TOKEN_URL = 'https://oauth2.googleapis.com/token';

let cachedToken: { token: string; expiresAt: number } | null = null;

/** GOOGLE_SHEET_ID 에 시트 ID 또는 시트 주소(URL) 전체를 넣어도 동작하도록 ID만 뽑아낸다. */
function sheetId(): string | null {
	const raw = (env.GOOGLE_SHEET_ID ?? '').trim();
	if (!raw) return null;
	const m = raw.match(/\/spreadsheets\/d\/([a-zA-Z0-9_-]+)/);
	return m ? m[1] : raw;
}

export function sheetConfigured(): boolean {
	return Boolean(sheetId() && env.GOOGLE_SERVICE_ACCOUNT_FILE);
}

function base64url(input: string | Buffer): string {
	return Buffer.from(input).toString('base64url');
}

async function accessToken(): Promise<string> {
	if (cachedToken && cachedToken.expiresAt > Date.now() + 60_000) return cachedToken.token;

	const key = JSON.parse(await readFile(env.GOOGLE_SERVICE_ACCOUNT_FILE!, 'utf8'));
	const now = Math.floor(Date.now() / 1000);
	const header = base64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
	const claim = base64url(
		JSON.stringify({ iss: key.client_email, scope: SCOPE, aud: TOKEN_URL, iat: now, exp: now + 3600 })
	);
	const signer = createSign('RSA-SHA256');
	signer.update(`${header}.${claim}`);
	const jwt = `${header}.${claim}.${base64url(signer.sign(key.private_key))}`;

	const res = await fetch(TOKEN_URL, {
		method: 'POST',
		headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
		body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: jwt })
	});
	if (!res.ok) throw new Error(`Google 토큰 발급 실패: ${res.status} ${await res.text()}`);
	const json = await res.json();
	cachedToken = { token: json.access_token, expiresAt: Date.now() + json.expires_in * 1000 };
	return cachedToken.token;
}

async function appendToSheet(row: string[]): Promise<void> {
	const range = encodeURIComponent(env.GOOGLE_SHEET_RANGE || '시트1!A:D');
	const url =
		`https://sheets.googleapis.com/v4/spreadsheets/${sheetId()}/values/${range}:append` +
		`?valueInputOption=RAW&insertDataOption=INSERT_ROWS`;
	const res = await fetch(url, {
		method: 'POST',
		headers: { Authorization: `Bearer ${await accessToken()}`, 'Content-Type': 'application/json' },
		body: JSON.stringify({ values: [row] })
	});
	if (!res.ok) throw new Error(`시트 기록 실패: ${res.status} ${await res.text()}`);
}

/** 시트 연동 전이거나 실패했을 때 신청 내역을 잃지 않도록 서버 로컬 파일에 남긴다. */
async function appendToBackup(entry: Record<string, string>): Promise<void> {
	const file = resolve(env.DONATION_BACKUP_FILE || './data/donations.jsonl');
	await mkdir(dirname(file), { recursive: true });
	await appendFile(file, JSON.stringify(entry) + '\n', { encoding: 'utf8', mode: 0o600 });
}

/**
 * 기부 신청 한 건을 저장한다. 로컬 백업 파일에는 항상 기록하고,
 * 시트가 설정돼 있으면 시트에도 기록한다. 둘 다 실패하면 예외를 던진다.
 */
export async function saveDonation(d: Donation): Promise<void> {
	const at = new Date().toLocaleString('sv-SE', { timeZone: 'Asia/Seoul' });
	let sheetError: unknown = null;

	if (sheetConfigured()) {
		try {
			await appendToSheet([at, d.name, d.pn, d.email]);
		} catch (e) {
			sheetError = e;
			console.error('[donate]', e);
		}
	} else {
		console.warn('[donate] Google 시트가 설정되지 않아 로컬 백업 파일에만 기록합니다.');
	}

	const synced = sheetConfigured() && !sheetError ? 'yes' : 'no';
	try {
		await appendToBackup({ at, ...d, synced });
	} catch (e) {
		console.error('[donate] 백업 파일 기록 실패', e);
		if (synced === 'no') throw e;
	}
}
