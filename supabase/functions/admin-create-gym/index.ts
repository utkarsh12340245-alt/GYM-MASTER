import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function response(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return response({ error: "Method not allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return response({ error: "Server configuration is incomplete" }, 500);
  }

  const authHeader = req.headers.get("Authorization") || "";
  const token = authHeader.replace(/^Bearer\s+/i, "");
  if (!token) return response({ error: "Sign in as Super Admin first" }, 401);

  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser(token);
  if (authError || !authData.user) return response({ error: "Invalid login session" }, 401);

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: roleRow, error: roleError } = await admin
    .from("user_roles")
    .select("role")
    .eq("user_id", authData.user.id)
    .maybeSingle();

  if (roleError || roleRow?.role !== "super_admin") {
    return response({ error: "Super Admin access required" }, 403);
  }

  let input: Record<string, unknown>;
  try {
    input = await req.json();
  } catch {
    return response({ error: "Invalid JSON request" }, 400);
  }

  const email = String(input.email || "").trim().toLowerCase();
  const password = String(input.password || "");
  const gymName = String(input.gym_name || "").trim();
  const phone = String(input.phone || "").trim();
  const address = String(input.address || "").trim();
  const amount = Number(input.amount);
  const startsOn = String(input.starts_on || "");
  const expiresOn = String(input.expires_on || "");

  if (!email || !email.includes("@") || password.length < 8 || !gymName ||
      !Number.isFinite(amount) || amount < 0 || !/^\d{4}-\d{2}-\d{2}$/.test(startsOn) ||
      !/^\d{4}-\d{2}-\d{2}$/.test(expiresOn) || expiresOn < startsOn) {
    return response({ error: "Check the email, password (at least 8 characters), gym name, amount and dates" }, 400);
  }

  const { data: created, error: createError } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
  });
  if (createError || !created.user) {
    return response({ error: createError?.message || "Could not create owner account" }, 400);
  }

  const ownerId = created.user.id;
  let gymId: string | null = null;

  try {
    const { error: roleInsertError } = await admin.from("user_roles").insert({
      user_id: ownerId,
      role: "gym_owner",
    });
    if (roleInsertError) throw roleInsertError;

    const { data: gym, error: gymError } = await admin
      .from("gyms")
      .insert({
        owner_id: ownerId,
        name: gymName,
        phone: phone || null,
        address: address || null,
      })
      .select("id")
      .single();
    if (gymError || !gym) throw gymError || new Error("Could not create gym");
    gymId = gym.id;

    const { error: subscriptionError } = await admin.from("gym_subscriptions").insert({
      gym_id: gymId,
      amount,
      starts_on: startsOn,
      expires_on: expiresOn,
      status: "active",
      created_by: authData.user.id,
    });
    if (subscriptionError) throw subscriptionError;

    return response({ success: true, gym_id: gymId, owner_id: ownerId });
  } catch (error) {
    if (gymId) await admin.from("gyms").delete().eq("id", gymId);
    await admin.auth.admin.deleteUser(ownerId);
    return response({ error: error instanceof Error ? error.message : "Provisioning failed; changes were rolled back" }, 400);
  }
});
