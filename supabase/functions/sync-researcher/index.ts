import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers: { ...corsHeaders, "Content-Type": "application/json" } });

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return new Response(JSON.stringify({ error: "Authorization required" }), { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) return new Response(JSON.stringify({ error: "Server configuration missing" }), { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } });

  const supabase = createClient(supabaseUrl, serviceRoleKey);
  try {
    const body = await req.json();
    const { source_code, researcher_id } = body ?? {};
    if (!source_code || !researcher_id) return new Response(JSON.stringify({ error: "source_code and researcher_id are required" }), { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } });

    const { data: job, error: jobError } = await supabase.from("sync_jobs").insert({ source_code, status: "queued" }).select().single();
    if (jobError) throw jobError;
    // Source-specific connectors must be implemented only with permitted APIs/exports.
    await supabase.from("sync_jobs").update({ status: "failed", finished_at: new Date().toISOString(), error_message: "No authorized connector configured for this source yet." }).eq("id", job.id);
    return new Response(JSON.stringify({ status: "connector_pending", job_id: job.id, source_code, researcher_id }), { status: 202, headers: { ...corsHeaders, "Content-Type": "application/json" } });
  } catch (error) {
    const message = error instanceof Error ? error.message : "Unknown error";
    return new Response(JSON.stringify({ error: message }), { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } });
  }
});
