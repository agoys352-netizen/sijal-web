import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers: cors });
  const authorization = req.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) return new Response(JSON.stringify({ error: "Sesi login tidak ditemukan." }), { status: 401, headers: cors });
  const url = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const token = authorization.slice(7);
  const authClient = createClient(url, anonKey, { auth: { persistSession: false }, global: { headers: { Authorization: authorization } } });
  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  try {
    const { data: { user }, error: authError } = await authClient.auth.getUser(token);
    if (authError || !user) throw new Error("Sesi tidak valid. Silakan masuk kembali.");
    const { confirmation } = await req.json();
    if (confirmation !== "HAPUS AKUN") throw new Error("Konfirmasi penghapusan tidak sesuai.");

    const { data: ownedSessions, error: sessionReadError } = await admin.from("survey_sessions").select("id").eq("creator_id", user.id);
    if (sessionReadError) throw sessionReadError;
    const ownedSessionIds = (ownedSessions || []).map((s: any) => s.id);
    const { data: authoredPoints, error: pointReadError } = await admin.from("survey_points").select("id").eq("surveyor_id", user.id);
    if (pointReadError) throw pointReadError;
    const authoredPointIds = (authoredPoints || []).map((p: any) => p.id);
    let allPointIds = [...authoredPointIds];
    if (ownedSessionIds.length) {
      const { data: sessionPoints, error } = await admin.from("survey_points").select("id").in("session_id", ownedSessionIds);
      if (error) throw error;
      allPointIds = [...new Set([...allPointIds, ...(sessionPoints || []).map((p: any) => p.id)])];
    }

    if (allPointIds.length) {
      const { data: photos, error: photoReadError } = await admin.from("point_photos").select("photo_url").in("point_id", allPointIds);
      if (photoReadError) throw photoReadError;
      const paths = (photos || []).map((p: any) => {
        const marker = "/storage/v1/object/public/survey-photos/";
        const index = (p.photo_url || "").indexOf(marker);
        return index >= 0 ? decodeURIComponent(p.photo_url.slice(index + marker.length)) : "";
      }).filter(Boolean);
      for (let i = 0; i < paths.length; i += 100) {
        const { error } = await admin.storage.from("survey-photos").remove(paths.slice(i, i + 100));
        if (error) throw new Error("Foto akun belum dapat dihapus: " + error.message);
      }
    }
    if (authoredPointIds.length) {
      const { error } = await admin.from("survey_points").delete().in("id", authoredPointIds);
      if (error) throw error;
    }
    if (ownedSessionIds.length) {
      const { error } = await admin.from("survey_sessions").delete().in("id", ownedSessionIds);
      if (error) throw error;
    }
    const { error: locationError } = await admin.from("surveyor_locations").delete().eq("user_id", user.id);
    if (locationError) throw locationError;
    const { error: membershipError } = await admin.from("session_members").delete().eq("user_id", user.id);
    if (membershipError) throw membershipError;
    const { error: deleteUserError } = await admin.auth.admin.deleteUser(user.id);
    if (deleteUserError) throw deleteUserError;
    return new Response(JSON.stringify({ success: true }), { status: 200, headers: cors });
  } catch (error) {
    return new Response(JSON.stringify({ error: error instanceof Error ? error.message : "Penghapusan akun gagal." }), { status: 400, headers: cors });
  }
});