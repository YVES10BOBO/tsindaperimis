import { NextRequest, NextResponse } from 'next/server';
import { getAdminContext } from '../../../../lib/admin-context';
import { PushSetupError, sendPushToAll } from '../../../../lib/firebase-push';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

/** Sends a message to every phone that turned message notifications on. Admins only. */
export async function POST(request: NextRequest) {
  const context = await getAdminContext(request);
  if ('error' in context) return context.error;

  const input = await request.json().catch(() => null);
  const title = typeof input?.title === 'string' ? input.title.trim() : '';
  const body = typeof input?.body === 'string' ? input.body.trim() : '';
  if (!title || !body || title.length > 120 || body.length > 1000) {
    return NextResponse.json({ error: 'Umutwe n’ubutumwa birakenewe (inyuguti 120 na 1000 ntarengwa).' }, { status: 400 });
  }

  try {
    await sendPushToAll(title, body);
    return NextResponse.json({ ok: true });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Push ntiyakunze.';
    return NextResponse.json({ error: message }, { status: error instanceof PushSetupError ? 503 : 502 });
  }
}
