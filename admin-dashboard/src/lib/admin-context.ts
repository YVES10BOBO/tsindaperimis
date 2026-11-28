// Server only: checks that a request comes from a signed-in admin.
import { createClient } from '@supabase/supabase-js';
import { NextRequest, NextResponse } from 'next/server';

export async function getAdminContext(request: NextRequest) {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const publishableKey = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;
  const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !publishableKey || !serviceRoleKey) {
    return { error: NextResponse.json({ error: 'Server setup missing. Add SUPABASE_SERVICE_ROLE_KEY to admin-dashboard/.env.local and restart the dashboard.' }, { status: 503 }) };
  }

  const token = request.headers.get('authorization')?.replace(/^Bearer\s+/i, '');
  if (!token) return { error: NextResponse.json({ error: 'Sign in required.' }, { status: 401 }) };

  const authClient = createClient(url, publishableKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser(token);
  if (authError || !authData.user) return { error: NextResponse.json({ error: 'Session expired. Sign in again.' }, { status: 401 }) };

  const membershipClient = createClient(url, publishableKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${token}` } },
  });
  const { data: membership, error: membershipError } = await membershipClient
    .from('admin_users').select('user_id').eq('user_id', authData.user.id).maybeSingle();
  if (membershipError || !membership) return { error: NextResponse.json({ error: 'Admin access required.' }, { status: 403 }) };

  const admin = createClient(url, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  return { admin, userId: authData.user.id };
}
