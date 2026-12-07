-- ============================================================================
-- Foodie Seed Data: Onitsha (Anambra), Lagos & Abuja Launch Cities
-- All monetary amounts are strictly in integer kobo (1 NGN = 100 kobo).
-- ============================================================================

-- ── 1. Restaurants across Onitsha, Lagos & Abuja ────────────────────────────
INSERT INTO public.restaurants (
  id, name, slug, description, logo_url, banner_url, phone, email,
  address, city, state, location, delivery_radius_km, cuisine_tags,
  avg_rating, rating_count, order_count, avg_prep_time_min, price_tier,
  is_active, is_open, is_busy, accepts_cod, opening_hours, minimum_order_kobo, commission_rate
) VALUES
  -- Onitsha, Anambra (GRA / Awka Road)
  (
    '11111111-1111-4111-8111-111111111101',
    'Ofe Nsala Kitchen',
    'ofe-nsala-kitchen-onitsha',
    'Authentic Eastern Nigerian soups, pounded yam, and fresh catfish delicacies.',
    'https://images.unsplash.com/photo-1604329760661-e71dc83f8f26?w=200',
    'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800',
    '+2348030001001',
    'kitchen@ofensala.ng',
    '14 Awka Road, GRA, Onitsha',
    'Onitsha',
    'Anambra',
    ST_SetSRID(ST_MakePoint(6.7880, 6.1456), 4326)::geography,
    8.00,
    ARRAY['Nigerian', 'Swallow & Soups', 'Grill'],
    4.80, 142, 620, 25, '₦₦',
    true, true, false, true,
    '{"mon":"09:00-22:00","tue":"09:00-22:00","wed":"09:00-22:00","thu":"09:00-22:00","fri":"09:00-22:30","sat":"09:00-22:30","sun":"11:00-21:00"}'::jsonb,
    250000, 15.00
  ),
  (
    '11111111-1111-4111-8111-111111111102',
    'Nkwo Grill & Shawarma',
    'nkwo-grill-onitsha',
    'Charcoal suya, shawarma wraps, jollof rice bowls, and chilled smoothies.',
    'https://images.unsplash.com/photo-1561758033-d89a9ad46330?w=200',
    'https://images.unsplash.com/photo-1544025162-d76694265947?w=800',
    '+2348030001002',
    'orders@nkwogrill.ng',
    '42 Old Market Road, Onitsha',
    'Onitsha',
    'Anambra',
    ST_SetSRID(ST_MakePoint(6.7795, 6.1492), 4326)::geography,
    7.00,
    ARRAY['Grill', 'Fast Food', 'Shawarma'],
    4.60, 98, 410, 20, '₦',
    true, true, false, true,
    '{"mon":"10:00-22:00","tue":"10:00-22:00","wed":"10:00-22:00","thu":"10:00-22:00","fri":"10:00-23:00","sat":"10:00-23:00","sun":"12:00-22:00"}'::jsonb,
    150000, 15.00
  ),

  -- Lagos (Victoria Island / Lekki Phase 1)
  (
    '11111111-1111-4111-8111-111111111201',
    'Eko Smokehouse & Jollof',
    'eko-smokehouse-vi-lagos',
    'Firewood party jollof, smoky ram suya, and artisan burgers in Victoria Island.',
    'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=200',
    'https://images.unsplash.com/photo-1550547660-d9450f859349?w=800',
    '+2348030002001',
    'hello@ekosmokehouse.ng',
    '22 Adeola Odeku Street, Victoria Island, Lagos',
    'Lagos',
    'Lagos',
    ST_SetSRID(ST_MakePoint(3.4219, 6.4281), 4326)::geography,
    10.00,
    ARRAY['Nigerian', 'Burgers', 'Grill'],
    4.90, 315, 1480, 22, '₦₦₦',
    true, true, false, true,
    '{"mon":"08:30-23:00","tue":"08:30-23:00","wed":"08:30-23:00","thu":"08:30-23:00","fri":"08:30-23:30","sat":"09:00-23:30","sun":"10:00-22:30"}'::jsonb,
    300000, 15.00
  ),
  (
    '11111111-1111-4111-8111-111111111202',
    'Lekki Bowl & Smoothie Co',
    'lekki-bowl-lagos',
    'Fresh grilled chicken bowls, pasta, and cold-pressed juices.',
    'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=200',
    'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=800',
    '+2348030002002',
    'care@lekkibowl.ng',
    '7 Admiralty Way, Lekki Phase 1, Lagos',
    'Lagos',
    'Lagos',
    ST_SetSRID(ST_MakePoint(3.4580, 6.4474), 4326)::geography,
    9.00,
    ARRAY['Healthy', 'Salads', 'Pasta'],
    4.70, 210, 890, 18, '₦₦',
    true, true, false, true,
    '{"mon":"09:00-21:30","tue":"09:00-21:30","wed":"09:00-21:30","thu":"09:00-21:30","fri":"09:00-22:00","sat":"09:00-22:00","sun":"11:00-21:00"}'::jsonb,
    250000, 15.00
  ),

  -- Abuja (Wuse II / Maitama)
  (
    '11111111-1111-4111-8111-111111111301',
    'Zuma Flame & Masa House',
    'zuma-flame-wuse2-abuja',
    'Northern Nigerian masa, kilishi platters, peppered ram, and smokehouse rice.',
    'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=200',
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800',
    '+2348030003001',
    'orders@zumaflame.ng',
    '18 Aminu Kano Crescent, Wuse II, Abuja',
    'Abuja',
    'FCT',
    ST_SetSRID(ST_MakePoint(7.4697, 9.0765), 4326)::geography,
    10.00,
    ARRAY['Nigerian', 'Grill', 'Northern'],
    4.85, 260, 1120, 25, '₦₦',
    true, true, false, true,
    '{"mon":"09:00-22:30","tue":"09:00-22:30","wed":"09:00-22:30","thu":"09:00-22:30","fri":"09:00-23:00","sat":"09:00-23:00","sun":"11:00-22:00"}'::jsonb,
    250000, 15.00
  )
ON CONFLICT (id) DO NOTHING;

-- ── 2. Menu Categories ──────────────────────────────────────────────────────
INSERT INTO public.menu_categories (id, restaurant_id, name, sort_order) VALUES
  ('22222222-2222-4222-8222-222222220101', '11111111-1111-4111-8111-111111111101', 'Signature Soups & Swallow', 1),
  ('22222222-2222-4222-8222-222222220102', '11111111-1111-4111-8111-111111111101', 'Grilled Fish & Sides', 2),
  ('22222222-2222-4222-8222-222222220201', '11111111-1111-4111-8111-111111111102', 'Shawarma & Suya', 1),
  ('22222222-2222-4222-8222-222222220301', '11111111-1111-4111-8111-111111111201', 'Jollof & Smokehouse Bowls', 1),
  ('22222222-2222-4222-8222-222222220302', '11111111-1111-4111-8111-111111111201', 'Smash Burgers', 2),
  ('22222222-2222-4222-8222-222222220401', '11111111-1111-4111-8111-111111111202', 'Signature Bowls', 1),
  ('22222222-2222-4222-8222-222222220501', '11111111-1111-4111-8111-111111111301', 'Masa & Grill Platters', 1)
ON CONFLICT (id) DO NOTHING;

-- ── 3. Menu Items (prices in integer kobo) ──────────────────────────────────
INSERT INTO public.menu_items (id, restaurant_id, category_id, name, description, image_url, base_price_kobo, is_available, sort_order) VALUES
  ('33333333-3333-4333-8333-333333330101', '11111111-1111-4111-8111-111111111101', '22222222-2222-4222-8222-222222220101',
   'Ofe Nsala & Pounded Yam', 'Fresh catfish white soup with uziza leaf and smooth pounded yam.',
   'https://images.unsplash.com/photo-1604329760661-e71dc83f8f26?w=400', 550000, true, 1),
  ('33333333-3333-4333-8333-333333330102', '11111111-1111-4111-8111-111111111101', '22222222-2222-4222-8222-222222220102',
   'Charcoal Catfish & Bole', 'Whole spiced point-and-kill catfish with roasted plantain and pepper sauce.',
   'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=400', 750000, true, 1),
  ('33333333-3333-4333-8333-333333330201', '11111111-1111-4111-8111-111111111102', '22222222-2222-4222-8222-222222220201',
   'Double Sausage Chicken Shawarma', 'Creamy garlic sauce, shredded grilled chicken, cabbage, and two sausages.',
   'https://images.unsplash.com/photo-1561758033-d89a9ad46330?w=400', 350000, true, 1),
  ('33333333-3333-4333-8333-333333330301', '11111111-1111-4111-8111-111111111201', '22222222-2222-4222-8222-222222220301',
   'Firewood Jollof & Peppered Turkey', 'Smoky party jollof rice served with glazed turkey wing, dodo, and coleslaw.',
   'https://images.unsplash.com/photo-1604329760661-e71dc83f8f26?w=400', 620000, true, 1),
  ('33333333-3333-4333-8333-333333330302', '11111111-1111-4111-8111-111111111201', '22222222-2222-4222-8222-222222220302',
   'Eko Classic Smash Burger', 'Double beef smash patty, aged cheddar, caramelized onions, suya aioli.',
   'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400', 580000, true, 1),
  ('33333333-3333-4333-8333-333333330401', '11111111-1111-4111-8111-111111111202', '22222222-2222-4222-8222-222222220401',
   'Grilled Herb Chicken Bowl', 'Herb-marinated chicken breast, quinoa, avocado, sweet corn, honey mustard.',
   'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=400', 540000, true, 1),
  ('33333333-3333-4333-8333-333333330501', '11111111-1111-4111-8111-111111111301', '22222222-2222-4222-8222-222222220501',
   'Wuse Masa & Ram Suya Platter', '6 pieces of fluffy rice masa paired with spiced ram suya and miyan taushe.',
   'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=400', 600000, true, 1)
ON CONFLICT (id) DO NOTHING;

-- ── 4. Option Groups & Options ──────────────────────────────────────────────
INSERT INTO public.option_groups (id, menu_item_id, name, min_selectable, max_selectable, is_required) VALUES
  ('44444444-4444-4444-8444-444444440101', '33333333-3333-4333-8333-333333330101', 'Choose Swallow', 1, 1, true),
  ('44444444-4444-4444-8444-444444440302', '33333333-3333-4333-8333-333333330302', 'Extra Toppings', 0, 3, false)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.options (id, option_group_id, name, price_kobo, is_available) VALUES
  ('55555555-5555-4555-8555-555555550101', '44444444-4444-4444-8444-444444440101', 'Pounded Yam', 0, true),
  ('55555555-5555-4555-8555-555555550102', '44444444-4444-4444-8444-444444440101', 'Garri (Eba)', 0, true),
  ('55555555-5555-4555-8555-555555550103', '44444444-4444-4444-8444-444444440101', 'Extra Wrap of Pounded Yam', 100000, true),
  ('55555555-5555-4555-8555-555555550201', '44444444-4444-4444-8444-444444440302', 'Extra Cheddar Cheese', 50000, true),
  ('55555555-5555-4555-8555-555555550202', '44444444-4444-4444-8444-444444440302', 'Crispy Beef Bacon', 80000, true)
ON CONFLICT (id) DO NOTHING;

-- ── 5. Home Promo Banners & Promo Codes ─────────────────────────────────────
INSERT INTO public.promotions (id, title, subtitle, image_url, action_type, action_value, is_active, sort_order) VALUES
  ('66666666-6666-4666-8666-666666660001',
   'Launch Special: 10% Off First Order',
   'Use code WELCOME10 across Onitsha, Lagos & Abuja',
   'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=800',
   'promo_code', 'WELCOME10', true, 1),
  ('66666666-6666-4666-8666-666666660002',
   'Hot Eastern Delicacies in Onitsha',
   'Fresh Ofe Nsala & Bole delivered in 30 mins',
   'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800',
   'restaurant', '11111111-1111-4111-8111-111111111101', true, 2)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.promo_codes (
  id, code, discount_type, discount_value, min_order_kobo, max_discount_kobo, start_at, expires_at, max_uses, is_active
) VALUES
  (
    '77777777-7777-4777-8777-777777770001',
    'WELCOME10',
    'percentage',
    10,
    200000,
    150000,
    now() - INTERVAL '1 day',
    now() + INTERVAL '180 days',
    10000,
    true
  )
ON CONFLICT (code) DO NOTHING;
