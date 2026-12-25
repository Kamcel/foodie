import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface OrderItemInput {
  menu_item_id: string;
  quantity: number;
  selected_option_ids?: string[];
}

interface PlaceOrderRequest {
  restaurant_id: string;
  address_id: string;
  payment_method: "paystack" | "cod";
  promo_code?: string;
  items: OrderItemInput[];
}

function haversineKm(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const toRad = (d: number) => (d * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Missing Authorization header" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    const { data: { user }, error: userErr } = await userClient.auth.getUser();
    if (userErr || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const body: PlaceOrderRequest = await req.json();
    if (!body.restaurant_id || !body.address_id || !body.items?.length) {
      return new Response(JSON.stringify({ error: "Invalid order payload" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 1. Fetch profile & restaurant
    const [{ data: profile }, { data: restaurant }, { data: address }] = await Promise.all([
      adminClient.from("profiles").select("full_name, phone, is_active").eq("id", user.id).single(),
      adminClient.from("restaurants").select("*").eq("id", body.restaurant_id).single(),
      adminClient.from("addresses").select("*").eq("id", body.address_id).eq("user_id", user.id).single(),
    ]);

    if (!profile?.is_active) {
      return new Response(JSON.stringify({ error: "Account is inactive" }), { status: 403, headers: corsHeaders });
    }
    if (!restaurant || !restaurant.is_active || !restaurant.is_open) {
      return new Response(JSON.stringify({ error: "Restaurant is currently closed or unavailable" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }
    if (!address) {
      return new Response(JSON.stringify({ error: "Delivery address not found" }), { status: 400, headers: corsHeaders });
    }
    if (body.payment_method === "cod" && !restaurant.accepts_cod) {
      return new Response(JSON.stringify({ error: "Restaurant does not accept Cash on Delivery" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 2. Compute distance via SQL helper or GeoJSON coordinates
    const { data: distData } = await adminClient.rpc("calculate_distance_km", {
      p_geo_a: restaurant.location,
      p_geo_b: address.location,
    });
    const distanceKm = Math.max(0.5, Number(distData ?? 3.0));
    if (distanceKm > Number(restaurant.delivery_radius_km)) {
      return new Response(JSON.stringify({ error: "Address is outside restaurant delivery radius" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 3. Authoritative server-side pricing from menu_items & options
    const itemIds = body.items.map((i) => i.menu_item_id);
    const optionIds = body.items.flatMap((i) => i.selected_option_ids ?? []);

    const { data: dbItems } = await adminClient
      .from("menu_items")
      .select("id, name, base_price_kobo, is_available, restaurant_id")
      .in("id", itemIds);

    const { data: dbOptions } = optionIds.length
      ? await adminClient.from("options").select("id, name, price_kobo, is_available").in("id", optionIds)
      : { data: [] };

    const itemMap = new Map((dbItems ?? []).map((i) => [i.id, i]));
    const optMap = new Map((dbOptions ?? []).map((o) => [o.id, o]));

    let subtotalKobo = 0;
    const orderItemsRows: Array<Record<string, unknown>> = [];

    for (const reqItem of body.items) {
      if (reqItem.quantity <= 0) {
        return new Response(JSON.stringify({ error: "Invalid item quantity" }), { status: 400, headers: corsHeaders });
      }
      const dbItem = itemMap.get(reqItem.menu_item_id);
      if (!dbItem || dbItem.restaurant_id !== body.restaurant_id || !dbItem.is_available) {
        return new Response(JSON.stringify({ error: "One or more menu items are unavailable" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      let optionsTotal = 0;
      const selectedSnapshot: Array<{ id: string; name: string; price_kobo: number }> = [];
      for (const optId of reqItem.selected_option_ids ?? []) {
        const opt = optMap.get(optId);
        if (!opt || !opt.is_available) {
          return new Response(JSON.stringify({ error: "Selected option is unavailable" }), { status: 400, headers: corsHeaders });
        }
        optionsTotal += opt.price_kobo;
        selectedSnapshot.push({ id: opt.id, name: opt.name, price_kobo: opt.price_kobo });
      }

      const unitPriceKobo = dbItem.base_price_kobo + optionsTotal;
      const totalPriceKobo = unitPriceKobo * reqItem.quantity;
      subtotalKobo += totalPriceKobo;

      orderItemsRows.push({
        menu_item_id: dbItem.id,
        name_snapshot: dbItem.name,
        quantity: reqItem.quantity,
        unit_price_kobo: unitPriceKobo,
        total_price_kobo: totalPriceKobo,
        selected_options_snapshot: selectedSnapshot,
      });
    }

    if (subtotalKobo < restaurant.minimum_order_kobo) {
      return new Response(JSON.stringify({ error: "Order is below restaurant minimum" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 4. Load app_config fees
    const { data: configs } = await adminClient.from("app_config").select("key, value");
    const cfg = new Map((configs ?? []).map((c) => [c.key, c.value]));
    const feeFormula = cfg.get("delivery_fee_formula") ?? {
      base_fee_kobo: 50000, per_km_fee_kobo: 15000, min_fee_kobo: 50000, max_fee_kobo: 350000,
    };
    const platformFeeKobo = Number(cfg.get("platform_service_fee_kobo")?.amount_kobo ?? 20000);
    const riderFormula = cfg.get("rider_formula") ?? { base_kobo: 40000, per_km_kobo: 12000 };
    const taxBps = Number(cfg.get("tax_rate_bps")?.bps ?? 750);
    const codLimits = cfg.get("cod_limits") ?? { new_customer_max_kobo: 1000000 };

    const rawDelivery = Math.round(feeFormula.base_fee_kobo + distanceKm * feeFormula.per_km_fee_kobo);
    const deliveryFeeKobo = Math.min(feeFormula.max_fee_kobo, Math.max(feeFormula.min_fee_kobo, rawDelivery));
    const riderEarningKobo = Math.round(riderFormula.base_kobo + distanceKm * riderFormula.per_km_kobo);
    const taxKobo = Math.round((subtotalKobo * taxBps) / 10000);

    // 5. Promo code calculation
    let discountKobo = 0;
    let promoId: string | null = null;
    if (body.promo_code) {
      const { data: promo } = await adminClient
        .from("promo_codes")
        .select("*")
        .eq("code", body.promo_code.trim().toUpperCase())
        .eq("is_active", true)
        .single();

      const now = new Date();
      if (
        promo &&
        new Date(promo.start_at) <= now &&
        new Date(promo.expires_at) >= now &&
        subtotalKobo >= promo.min_order_kobo &&
        (promo.max_uses === null || promo.current_uses < promo.max_uses)
      ) {
        promoId = promo.id;
        discountKobo =
          promo.discount_type === "fixed_kobo"
            ? promo.discount_value
            : Math.round((subtotalKobo * promo.discount_value) / 100);
        if (promo.max_discount_kobo !== null) {
          discountKobo = Math.min(discountKobo, promo.max_discount_kobo);
        }
        discountKobo = Math.min(discountKobo, subtotalKobo);
      }
    }

    const totalKobo = subtotalKobo + deliveryFeeKobo + platformFeeKobo + taxKobo - discountKobo;
    const commissionKobo = Math.round((subtotalKobo * Number(restaurant.commission_rate)) / 100);
    const restaurantNetKobo = Math.max(0, subtotalKobo - commissionKobo);

    // 6. COD limit check for new customers
    if (body.payment_method === "cod") {
      const { count } = await adminClient
        .from("orders")
        .select("id", { count: "exact", head: true })
        .eq("customer_id", user.id)
        .eq("status", "delivered");

      if ((count ?? 0) === 0 && totalKobo > Number(codLimits.new_customer_max_kobo ?? 1000000)) {
        return new Response(
          JSON.stringify({ error: "Cash on Delivery is capped at ₦10,000 for first-time customers" }),
          { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }
    }

    // 7. Insert order
    const orderNumber = `FD-${Date.now().toString().slice(-6)}-${Math.floor(100 + Math.random() * 900)}`;
    const initialStatus = body.payment_method === "cod" ? "placed" : "pending_payment";

    const { data: order, error: orderErr } = await adminClient
      .from("orders")
      .insert({
        order_number: orderNumber,
        customer_id: user.id,
        restaurant_id: body.restaurant_id,
        status: initialStatus,
        subtotal_kobo: subtotalKobo,
        delivery_fee_kobo: deliveryFeeKobo,
        platform_fee_kobo: platformFeeKobo,
        tax_kobo: taxKobo,
        discount_kobo: discountKobo,
        total_kobo: totalKobo,
        commission_kobo: commissionKobo,
        restaurant_net_kobo: restaurantNetKobo,
        rider_earning_kobo: riderEarningKobo,
        payment_method: body.payment_method,
        payment_status: "unpaid",
        placed_at: body.payment_method === "cod" ? new Date().toISOString() : null,
      })
      .select()
      .single();

    if (orderErr || !order) {
      throw new Error(orderErr?.message ?? "Failed to create order");
    }

    // 8. Insert items, delivery details, encrypted PIN & promo redemption
    await adminClient.from("order_items").insert(
      orderItemsRows.map((row) => ({ ...row, order_id: order.id })),
    );

    await adminClient.from("order_delivery_details").insert({
      order_id: order.id,
      recipient_name: profile.full_name || "Customer",
      recipient_phone: profile.phone || "",
      street: address.street,
      city: address.city,
      state: address.state,
      location: address.location,
      delivery_instructions: address.delivery_instructions,
      estimated_distance_km: Number(distanceKm.toFixed(2)),
    });

    const pin = String(Math.floor(1000 + Math.random() * 9000));
    await adminClient.rpc("insert_order_delivery_secret", {
      p_order_id: order.id,
      p_pin: pin,
    });

    if (promoId && discountKobo > 0) {
      await adminClient.from("promo_redemptions").insert({
        promo_id: promoId,
        user_id: user.id,
        order_id: order.id,
        discount_applied_kobo: discountKobo,
      });
    }

    return new Response(
      JSON.stringify({
        order_id: order.id,
        order_number: order.order_number,
        status: order.status,
        total_kobo: order.total_kobo,
      }),
      { status: 201, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(JSON.stringify({ error: (err as Error).message }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
