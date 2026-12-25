import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface PushRequest {
  user_id: string;
  title: string;
  body: string;
  data?: Record<string, unknown>;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const payload: PushRequest = await req.json();
    if (!payload.user_id || !payload.title || !payload.body) {
      return new Response(JSON.stringify({ error: "Missing user_id, title, or body" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const adminClient = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    // 1. Persist in-app notification
    await adminClient.from("notifications").insert({
      user_id: payload.user_id,
      title: payload.title,
      body: payload.body,
      data: payload.data ?? {},
    });

    // 2. Fetch registered FCM device tokens
    const { data: tokens } = await adminClient
      .from("device_tokens")
      .select("fcm_token, platform")
      .eq("user_id", payload.user_id);

    const fcmServerKey = Deno.env.get("FCM_SERVER_KEY");
    let sent = 0;

    if (fcmServerKey && tokens?.length) {
      for (const row of tokens) {
        const res = await fetch("https://fcm.googleapis.com/fcm/send", {
          method: "POST",
          headers: {
            Authorization: `key=${fcmServerKey}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            to: row.fcm_token,
            notification: { title: payload.title, body: payload.body },
            data: payload.data ?? {},
          }),
        });
        if (res.ok) sent++;
      }
    }

    return new Response(JSON.stringify({ saved: true, fcm_sent: sent }), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: (err as Error).message }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
