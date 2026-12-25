import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

Deno.serve(async () => {
  try {
    const adminClient = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );
    const paystackSecret = Deno.env.get("PAYSTACK_SECRET_KEY")!;

    const { data: pendingRefunds, error } = await adminClient
      .from("refunds")
      .select("id, order_id, payment_id, amount_kobo, reason, retry_count, payments(reference)")
      .eq("status", "pending")
      .lt("retry_count", 5)
      .limit(20);

    if (error) throw error;

    const results: Array<{ id: string; status: string }> = [];

    for (const refund of pendingRefunds ?? []) {
      await adminClient
        .from("refunds")
        .update({ status: "processing", updated_at: new Date().toISOString() })
        .eq("id", refund.id)
        .eq("status", "pending");

      const reference = (refund as { payments?: { reference?: string } }).payments?.reference;
      if (!reference) {
        await adminClient
          .from("refunds")
          .update({
            status: "failed",
            retry_count: refund.retry_count + 1,
            updated_at: new Date().toISOString(),
          })
          .eq("id", refund.id);
        results.push({ id: refund.id, status: "failed_no_reference" });
        continue;
      }

      const res = await fetch("https://api.paystack.co/refund", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${paystackSecret}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          transaction: reference,
          amount: refund.amount_kobo,
          customer_note: refund.reason,
        }),
      });

      const body = await res.json();
      if (res.ok && body.status) {
        await adminClient
          .from("refunds")
          .update({
            status: "completed",
            gateway_refund_id: String(body.data?.id ?? ""),
            updated_at: new Date().toISOString(),
          })
          .eq("id", refund.id);

        await adminClient
          .from("orders")
          .update({ payment_status: "refunded" })
          .eq("id", refund.order_id);

        results.push({ id: refund.id, status: "completed" });
      } else {
        const nextRetry = refund.retry_count + 1;
        const nextStatus = nextRetry >= 5 ? "failed" : "pending";
        await adminClient
          .from("refunds")
          .update({
            status: nextStatus,
            retry_count: nextRetry,
            updated_at: new Date().toISOString(),
          })
          .eq("id", refund.id);
        results.push({ id: refund.id, status: nextStatus });
      }
    }

    return new Response(JSON.stringify({ processed: results.length, results }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: (err as Error).message }), { status: 500 });
  }
});
