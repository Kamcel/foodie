import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

async function verifyPaystackSignature(bodyText: string, signature: string, secret: string): Promise<boolean> {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-512" },
    false,
    ["sign"],
  );
  const sigBuf = await crypto.subtle.sign("HMAC", key, enc.encode(bodyText));
  const hex = Array.from(new Uint8Array(sigBuf))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
  return hex === signature;
}

Deno.serve(async (req) => {
  try {
    const signature = req.headers.get("x-paystack-signature") ?? "";
    const paystackSecret = Deno.env.get("PAYSTACK_SECRET_KEY")!;
    const rawBody = await req.text();

    const isValid = await verifyPaystackSignature(rawBody, signature, paystackSecret);
    if (!isValid) {
      return new Response(JSON.stringify({ error: "Invalid webhook signature" }), { status: 401 });
    }

    const event = JSON.parse(rawBody);
    if (event.event !== "charge.success") {
      return new Response(JSON.stringify({ received: true }), { status: 200 });
    }

    const reference = event.data?.reference as string | undefined;
    const paidAmountKobo = Number(event.data?.amount ?? 0);
    const channel = event.data?.channel as string | undefined;
    const orderId = event.data?.metadata?.order_id as string | undefined;

    if (!reference || !orderId) {
      return new Response(JSON.stringify({ error: "Missing metadata" }), { status: 400 });
    }

    const adminClient = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data: order } = await adminClient
      .from("orders")
      .select("id, status, payment_status, total_kobo")
      .eq("id", orderId)
      .single();

    if (!order) {
      return new Response(JSON.stringify({ error: "Order not found" }), { status: 404 });
    }

    // Idempotency guard: already paid -> 200 OK
    if (order.payment_status === "paid") {
      return new Response(JSON.stringify({ status: "already_processed" }), { status: 200 });
    }

    if (paidAmountKobo < order.total_kobo) {
      return new Response(JSON.stringify({ error: "Amount mismatch" }), { status: 400 });
    }

    await adminClient
      .from("payments")
      .update({
        channel: channel ?? "card",
        gateway_status: "success",
        paid_at: new Date().toISOString(),
      })
      .eq("order_id", order.id)
      .eq("reference", reference);

    // Transition pending_payment -> placed (fires audit trigger with actor = system)
    if (order.status === "pending_payment") {
      await adminClient
        .from("orders")
        .update({
          status: "placed",
          payment_status: "paid",
          placed_at: new Date().toISOString(),
        })
        .eq("id", order.id);
    }

    return new Response(JSON.stringify({ status: "ok" }), { status: 200 });
  } catch (err) {
    return new Response(JSON.stringify({ error: (err as Error).message }), { status: 500 });
  }
});
