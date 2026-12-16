import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const siteUrl = Deno.env.get("APP_SITE_URL");
if (!siteUrl) throw new Error("APP_SITE_URL is required");
const allowedOrigin = new URL(siteUrl).origin;
const ownerEmail = "brraa.20@gmail.com";
const allowedPermissions = new Set([
  "view_reports",
  "manage_questions",
  "manage_remediations",
  "manage_support",
  "manage_staff",
]);
const allowedGrades = new Set([
  "الأول الابتدائي",
  "الثاني الابتدائي",
  "الثالث الابتدائي",
  "الرابع الابتدائي",
  "الخامس الابتدائي",
  "السادس الابتدائي",
  "الأول المتوسط",
  "الثاني المتوسط",
  "الثالث المتوسط",
]);

function uniqueAllowed(values: unknown, allowlist: Set<string>): string[] | null {
  if (!Array.isArray(values) || values.some((value) => typeof value !== "string" || !allowlist.has(value))) return null;
  return [...new Set(values)];
}

Deno.serve(async (request) => {
  const origin = request.headers.get("origin");
  const headers = {
    "Access-Control-Allow-Origin": allowedOrigin,
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Content-Type": "application/json",
    "Vary": "Origin",
  };

  if (origin && origin !== allowedOrigin) {
    return new Response(JSON.stringify({ error: "Origin is not allowed" }), { status: 403, headers });
  }
  if (request.method === "OPTIONS") return new Response("ok", { headers });
  if (request.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers });
  }

  try {
    const authorization = request.headers.get("Authorization");
    if (!authorization?.startsWith("Bearer ")) throw new Error("سجلي الدخول قبل إدارة الحسابات.");

    const callerClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authorization } },
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const { data: { user }, error: userError } = await callerClient.auth.getUser();
    if (userError || !user) throw new Error("الجلسة غير صالحة؛ سجلي الدخول مجددًا.");

    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const { data: caller, error: callerError } = await adminClient
      .from("profiles")
      .select("id,email,role,permissions")
      .eq("id", user.id)
      .single();
    if (callerError || !caller) throw new Error("حسابك غير مفعّل لإدارة الموظفات.");

    const isOwner = caller.role === "owner" && caller.email?.toLowerCase() === ownerEmail;
    const canManageStaff = isOwner || caller.permissions?.includes("manage_staff");
    if (!canManageStaff) throw new Error("لا تملكين صلاحية إدارة الموظفات.");

    const body = await request.json();
    const permissions = uniqueAllowed(body.permissions, allowedPermissions);
    const assignedGrades = uniqueAllowed(body.assignedGrades, allowedGrades);
    if (!permissions || !assignedGrades) throw new Error("توجد صلاحية أو مرحلة دراسية غير معتمدة.");
    if (!isOwner && permissions.includes("manage_staff")) {
      throw new Error("لا يمكن لغير المالك منح صلاحية إدارة الموظفات.");
    }

    if (body.action === "invite") {
      const email = String(body.email || "").trim().toLowerCase();
      const fullName = String(body.fullName || "").trim();
      const role = body.role;
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || fullName.length < 2 || fullName.length > 120) {
        throw new Error("أدخلي اسمًا وبريدًا إلكترونيًا صالحين.");
      }
      if (email === ownerEmail) throw new Error("يُنشأ حساب المالك الأول من لوحة Supabase مباشرة.");
      if (role !== "teacher" && role !== "director") throw new Error("الدور المطلوب غير صالح.");
      if (role === "director" && !isOwner) throw new Error("تعيين المديرات متاح للمالك فقط.");

      const { data: invited, error: inviteError } = await adminClient.auth.admin.inviteUserByEmail(email, {
        data: { full_name: fullName },
        redirectTo: siteUrl,
      });
      if (inviteError || !invited.user) {
        return new Response(JSON.stringify({
          error: inviteError?.message || "تعذر إنشاء الدعوة. قد يكون البريد مستخدمًا مسبقًا.",
        }), { status: 409, headers });
      }

      const { error: profileError } = await adminClient.from("profiles").upsert({
        id: invited.user.id,
        email,
        full_name: fullName,
        role,
        permissions,
        assigned_grades: assignedGrades,
      }, { onConflict: "id" });
      if (profileError) throw new Error(`أُنشئ الحساب لكن تعذر حفظ ملف الصلاحيات: ${profileError.message}`);

      return new Response(JSON.stringify({ invited: true }), { status: 200, headers });
    }

    if (body.action === "update") {
      const profileId = String(body.profileId || "");
      if (!/^[0-9a-f-]{36}$/i.test(profileId) || profileId === user.id) {
        throw new Error("الحساب المطلوب تعديله غير صالح.");
      }
      const { data: target, error: targetError } = await adminClient
        .from("profiles")
        .select("id,role")
        .eq("id", profileId)
        .single();
      if (targetError || !target || target.role === "owner") throw new Error("لا يمكن تعديل حساب المالك.");

      const role = body.role;
      if (role !== "teacher" && role !== "director") throw new Error("الدور المطلوب غير صالح.");
      if (!isOwner && (target.role !== "teacher" || role !== "teacher")) {
        throw new Error("يمكن للمديرة إدارة حسابات المعلمات فقط.");
      }
      if (!isOwner && role === "director") throw new Error("تعيين المديرات متاح للمالك فقط.");

      const { error: updateError } = await adminClient.from("profiles").update({
        role,
        permissions,
        assigned_grades: assignedGrades,
        updated_at: new Date().toISOString(),
      }).eq("id", profileId);
      if (updateError) throw new Error(`تعذر حفظ الصلاحيات: ${updateError.message}`);

      return new Response(JSON.stringify({ updated: true }), { status: 200, headers });
    }

    throw new Error("نوع العملية غير معروف.");
  } catch (error) {
    return new Response(JSON.stringify({ error: error instanceof Error ? error.message : "حدث خطأ غير متوقع." }), {
      status: 400,
      headers,
    });
  }
});