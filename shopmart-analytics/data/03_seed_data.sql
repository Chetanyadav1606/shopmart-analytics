-- ============================================================
-- SEED DATA — Realistic Indian E-Commerce Dataset
-- Run AFTER 01_create_tables.sql + 02_indexes.sql
-- ============================================================

-- ── 1. CATEGORIES ──────────────────────────────────────────
INSERT INTO categories (id, name, slug, parent_id, description) VALUES
(1,  'Electronics',           'electronics',          NULL, 'All electronic gadgets and devices'),
(2,  'Smartphones',           'smartphones',          1,    'Latest mobile phones'),
(3,  'Laptops',               'laptops',              1,    'Laptops and notebooks'),
(4,  'Tablets',               'tablets',              1,    'Tablets and iPads'),
(5,  'Audio & Accessories',   'audio-accessories',    1,    'Headphones, earbuds, and accessories'),
(6,  'Clothing',              'clothing',             NULL, 'Fashion for everyone'),
(7,  'Men''s Fashion',        'mens-fashion',         6,    'Men''s clothing and footwear'),
(8,  'Women''s Fashion',      'womens-fashion',       6,    'Women''s clothing and ethnic wear'),
(9,  'Sports & Fitness',      'sports-fitness',       6,    'Sportswear and fitness gear'),
(10, 'Home & Kitchen',        'home-kitchen',         NULL, 'Home essentials and appliances'),
(11, 'Kitchen Appliances',    'kitchen-appliances',   10,   'Cooking and kitchen tools'),
(12, 'Furniture & Decor',     'furniture-decor',      10,   'Home furniture and decoration'),
(13, 'Books',                 'books',                NULL, 'All genres of books'),
(14, 'Technology Books',      'technology-books',     13,   'Programming and tech books'),
(15, 'Business & Finance',    'business-finance',     13,   'Business strategy and finance'),
(16, 'Beauty & Personal Care','beauty-personal-care', NULL, 'Skincare, haircare and beauty');

SELECT SETVAL('categories_id_seq', 16);

-- ── 2. PRODUCTS (50 products) ──────────────────────────────
INSERT INTO products (name, slug, description, price, cost_price, stock_quantity, category_id, brand, sku, weight_kg) VALUES
('Apple iPhone 15 Pro 256GB',        'apple-iphone-15-pro-256',       'Latest iPhone with A17 Pro chip and titanium design', 129900, 95000, 45,  2,  'Apple',           'APPL-IP15P-256',      0.19),
('Samsung Galaxy S24 Ultra 256GB',   'samsung-galaxy-s24-ultra',      'AI-powered flagship with S Pen',                     129999, 90000, 38,  2,  'Samsung',         'SAMS-GS24U-256',      0.23),
('OnePlus 12 256GB',                 'oneplus-12-256',                 'Hasselblad camera + Snapdragon 8 Gen 3',             64999,  45000, 80,  2,  'OnePlus',         'OP-12-256',           0.22),
('Realme GT 5 Pro 256GB',            'realme-gt5-pro-256',            'Snapdragon 8 Gen 3 on a budget',                     39999,  28000, 120, 2,  'Realme',          'RLME-GT5P-256',       0.22),
('iQOO 12 256GB',                    'iqoo-12-256',                   'Gaming beast with 144Hz AMOLED',                     52999,  37000, 60,  2,  'iQOO',            'IQOO-12-256',         0.21),
('Apple MacBook Air M2 8GB 512GB',   'apple-macbook-air-m2-512',      'Supercharged by M2 chip, fanless design',            114900, 85000, 25,  3,  'Apple',           'APPL-MBA-M2-512',     1.24),
('Dell XPS 15 Core i7 RTX 4060',     'dell-xps-15-i7-rtx4060',        '15.6" OLED, 16GB RAM, 512GB SSD',                   149990, 110000,15,  3,  'Dell',            'DELL-XPS15-I7',       1.86),
('HP Spectre x360 14 i7',            'hp-spectre-x360-14-i7',         'Premium 2-in-1 convertible laptop',                  134999, 100000,20,  3,  'HP',              'HP-SPCTR-X360-I7',    1.34),
('ASUS ROG Zephyrus G14 Ryzen 9',   'asus-rog-zephyrus-g14-r9',      'Ultra-slim gaming laptop, RTX 4060',                 129990, 95000, 18,  3,  'ASUS',            'ASUS-ROG-G14-R9',     1.72),
('Lenovo ThinkPad X1 Carbon i7',     'lenovo-thinkpad-x1c-i7',        'Business ultrabook, 16GB RAM',                       139990, 103000,12,  3,  'Lenovo',          'LEN-X1C-I7',          1.12),
('Apple iPad Air M1 256GB Wi-Fi',    'apple-ipad-air-m1-256-wifi',    'Powerful M1 chip in a slim iPad',                    59900,  43000, 40,  4,  'Apple',           'APPL-IPAD-AIR-M1',   0.46),
('Samsung Galaxy Tab S9 256GB',      'samsung-galaxy-tab-s9-256',     'AMOLED tablet with S Pen included',                  72999,  53000, 30,  4,  'Samsung',         'SAMS-TAB-S9-256',     0.50),
('OnePlus Pad 2 256GB',              'oneplus-pad-2-256',             '12.1" display tablet with 9510 mAh battery',         37999,  27000, 55,  4,  'OnePlus',         'OP-PAD2-256',         0.58),
('Sony WH-1000XM5 Headphones',       'sony-wh1000xm5',                'Industry-leading noise cancellation',                29990,  21000, 70,  5,  'Sony',            'SONY-WH1KXM5-BLK',   0.25),
('Bose QuietComfort 45',             'bose-quietcomfort-45',          'Premium ANC headphones with 24h battery',            28000,  19000, 50,  5,  'Bose',            'BOSE-QC45-BLK',       0.24),
('JBL Quantum 910 Wireless',         'jbl-quantum-910',               'Gaming headset with spatial audio',                  17999,  12000, 85,  5,  'JBL',             'JBL-QN910-BLK',       0.30),
('Apple AirPods Pro 2nd Gen',        'apple-airpods-pro-2',           'H2 chip, ANC, adaptive transparency',                24900,  17000, 95,  5,  'Apple',           'APPL-AIRPDPRO2',      0.06),
('Sennheiser Momentum 4 Wireless',   'sennheiser-momentum-4',         '60h battery, adaptive ANC headphones',               31990,  22000, 35,  5,  'Sennheiser',      'SENN-MOM4-BLK',       0.29),
('Levi''s Men''s 511 Slim Fit Jeans','levis-511-slim-32-blue',        'Classic slim jeans, mid-rise, 32x32',                3499,   1800,  200, 7,  'Levi''s',         'LEVI-511-32-BLU',     0.60),
('Nike Air Max 270 Size 10',         'nike-air-max-270-10',           'Lifestyle sneaker with Air unit heel',               10795,  6000,  90,  7,  'Nike',            'NIKE-AM270-10-BLK',   0.55),
('Allen Solly Formal Shirt L White', 'allen-solly-formal-l-white',    'Regular fit formal shirt for office',                1799,   900,   300, 7,  'Allen Solly',     'ALLS-FRML-L-WHT',     0.25),
('H&M Basic Crew-Neck T-Shirt M',    'hm-basic-tshirt-m-white',       'Soft cotton everyday T-shirt',                       699,    350,   500, 7,  'H&M',             'HM-BASIC-M-WHT',      0.15),
('Adidas Ultraboost 23 Size 10',     'adidas-ultraboost-23-10',       'Running shoe with BOOST midsole',                    17999,  11000, 75,  9,  'Adidas',          'ADID-ULB23-10-BLK',   0.60),
('Puma Men''s Sports T-Shirt L',     'puma-sports-tshirt-l',          'Dri-FIT sports tee for training',                    999,    500,   400, 9,  'Puma',            'PUMA-SPRT-L-BLK',     0.18),
('W Women''s Printed Kurta M',       'w-women-kurta-m-green',         'Casual daily wear kurta, 100% cotton',               2499,   1200,  250, 8,  'W',               'W-KURT-M-GRN',        0.30),
('Libas Women''s Anarkali Suit M',   'libas-anarkali-m-pink',         'Festive Anarkali with dupatta',                      1799,   900,   180, 8,  'Libas',           'LIBAS-ANK-M-PNK',     0.40),
('Biba Women''s Salwar Suit L',      'biba-salwar-l-blue',            'Premium cotton salwar suit set',                     2999,   1500,  160, 8,  'Biba',            'BIBA-SAL-L-BLU',      0.45),
('Reebok Men''s Running Shorts L',   'reebok-shorts-l-black',         'Lightweight training shorts',                        1299,   650,   320, 9,  'Reebok',          'RBCK-SHRT-L-BLK',     0.20),
('Nike Women''s Leggings M',         'nike-women-leggings-m-black',   'High-waist training leggings',                       3499,   1800,  220, 9,  'Nike',            'NIKE-LEG-M-BLK',      0.22),
('Under Armour Gym Gloves M',        'ua-gym-gloves-m-black',         'Full-palm padding training gloves',                  1299,   650,   180, 9,  'Under Armour',    'UA-GLVS-M-BLK',       0.12),
('Instant Pot Duo 7-in-1 6Qt',       'instant-pot-duo-7in1-6qt',      'Electric pressure cooker, rice cooker & more',       8999,   5500,  60,  11, 'Instant Pot',     'IP-DUO-6QT',          5.40),
('Philips Digital Air Fryer 4.2L',   'philips-air-fryer-4.2l',        'Rapid Air Technology, 2000W',                        7499,   4500,  75,  11, 'Philips',         'PHIL-AF-4.2L-BLK',    3.00),
('Prestige 1.7L Electric Kettle',    'prestige-kettle-1.7l',          '1500W fast-boil electric kettle',                    999,    550,   400, 11, 'Prestige',        'PRES-EK-1.7L',        0.90),
('Bosch 750W Mixer Grinder',         'bosch-mixer-grinder-750w',      '3 stainless steel jars, ISI mark',                   4499,   2800,  110, 11, 'Bosch',           'BOSC-MG750-SS',       3.20),
('IFB 25L Convection Microwave',     'ifb-25l-convection-microwave',  'Stainless steel cavity, 200+ auto cook menus',       12990,  8500,  45,  11, 'IFB',             'IFB-MW-25L-CVN',      13.80),
('Wakefit Ortho Memory Foam QN',     'wakefit-mattress-queen-6in',    '6-inch orthopaedic mattress, Queen size',             14999,  9000,  30,  12, 'Wakefit',         'WKFT-MTR-QN-6IN',     22.00),
('Pepperfry Solid Wood Coffee Table','pepperfry-coffee-table-oak',    'Hand-crafted oak coffee table, 3ft x 2ft',            8999,   5500,  20,  12, 'Pepperfry',       'PPF-CT-OAK-3FT',      18.50),
('IKEA KALLAX Shelf Unit White',     'ikea-kallax-shelf-white',       '4-cube shelf unit, easy assembly',                   4999,   3000,  50,  12, 'IKEA',            'IKEA-KLLX-4C-WHT',    22.00),
('Bombay Dyeing Microfibre Bedsheet','bombay-dyeing-bedsheet-q-white','Queen size bedsheet with 2 pillow covers',            1499,   750,   350, 12, 'Bombay Dyeing',   'BD-BDS-Q-WHT',        0.80),
('Urban Ladder Fabric 3-Seater Sofa','urban-ladder-sofa-3s-grey',     'Premium fabric sofa with solid wood legs',            35999,  22000, 12,  12, 'Urban Ladder',    'UL-SFA-3S-GRY',       52.00),
('Clean Code — Robert C. Martin',    'book-clean-code-martin',        'A handbook of agile software craftsmanship',          599,    280,   500, 14, 'Pearson',         'BOOK-CC-RMARTIN',     0.55),
('Designing Data-Intensive Apps',    'book-ddia-kleppmann',           'Martin Kleppmann — O Reilly',                         999,    480,   400, 14, 'O''Reilly',       'BOOK-DDIA-KLEP',      0.90),
('System Design Interview Vol 1',    'book-sdi-volume1',              'Alex Xu — ByteByteGo',                                799,    370,   350, 14, 'ByteByteGo',      'BOOK-SDI-V1',         0.40),
('The Pragmatic Programmer',         'book-pragmatic-programmer',     'Andrew Hunt & David Thomas — 20th anniversary ed',   699,    330,   300, 14, 'Addison-Wesley',  'BOOK-TPP-HUNT',       0.50),
('Atomic Habits — James Clear',      'book-atomic-habits',            'Tiny changes, remarkable results',                    449,    210,   800, 15, 'Penguin',         'BOOK-AH-JCLEAR',      0.30),
('The Lean Startup — Eric Ries',     'book-lean-startup',             'How today''s entrepreneurs build companies that last',399,    190,   600, 15, 'Currency',        'BOOK-LS-ERIES',       0.32),
('Zero to One — Peter Thiel',        'book-zero-to-one',              'Notes on startups, or how to build the future',       349,    165,   550, 15, 'Crown',           'BOOK-ZO1-PTHIEL',     0.22),
('Mamaearth Vitamin C Face Wash',    'mamaearth-vitc-facewash-100ml', 'Brightening face wash with vitamin C & turmeric',    299,    140,   600, 16, 'Mamaearth',       'MAMA-VCW-100ML',      0.15),
('WOW Skin Science Onion Shampoo',   'wow-onion-shampoo-300ml',       'Anti-hairfall shampoo with red onion extract',        349,    165,   500, 16, 'WOW',             'WOW-SHP-300ML',       0.35),
('Forest Essentials Night Cream',    'forest-essentials-night-cream', 'Luxury ayurvedic night cream, 50g',                   1695,   900,   150, 16, 'Forest Essentials','FE-NC-50G',          0.10);

-- ── 3. COUPONS ─────────────────────────────────────────────
INSERT INTO coupons (code, description, discount_type, discount_value, min_order_amount, max_discount, max_uses, valid_from, valid_until) VALUES
('WELCOME10',  'New user 10% off',              'percentage', 10,   500,   500,  10000, NOW()-INTERVAL '1 year', NOW()+INTERVAL '1 year'),
('DIWALI20',   'Diwali Mega Sale 20% off',      'percentage', 20,   2000,  3000, 5000,  '2024-10-15', '2024-11-10'),
('FLAT500',    'Flat ₹500 off on ₹3000+',       'fixed',      500,  3000,  NULL, 2000,  NOW()-INTERVAL '6 months', NOW()+INTERVAL '6 months'),
('GADGET15',   '15% off on electronics',        'percentage', 15,   5000,  5000, 1000,  NOW()-INTERVAL '3 months', NOW()+INTERVAL '3 months'),
('BOOKWORM',   '₹100 off on books',             'fixed',      100,  300,   NULL, 5000,  NOW()-INTERVAL '1 year',  NOW()+INTERVAL '1 year');

-- ── 4. CUSTOMERS (200 rows via generate_series) ────────────
INSERT INTO customers (first_name, last_name, email, phone, city, state, country, postal_code, segment, created_at)
SELECT
    (ARRAY['Aarav','Vivaan','Aditya','Vihaan','Arjun','Sai','Atharva','Dhruv','Kabir','Ishaan',
           'Shaurya','Advait','Pranav','Ananya','Saanvi','Diya','Pihu','Avni','Aarohi','Myra',
           'Pari','Ishita','Riya','Naina','Pooja','Kavya','Shruti','Rahul','Vikram','Priya',
           'Neha','Amit','Suresh','Ramesh','Deepa','Sunita','Mohan','Rajesh','Anjali','Meena'])[1 + (n % 40)],
    (ARRAY['Sharma','Gupta','Singh','Kumar','Patel','Mehta','Shah','Verma','Joshi','Yadav',
           'Reddy','Nair','Iyer','Pillai','Menon','Das','Roy','Bose','Sen','Ghosh'])[1 + (n % 20)],
    'user' || n || '@shopmart.in',
    '9' || LPAD(CAST(ABS(CAST(n * 9876543 AS BIGINT) % 1000000000) AS TEXT), 9, '0'),
    (ARRAY['Mumbai','Delhi','Bangalore','Chennai','Hyderabad','Pune','Kolkata','Ahmedabad',
           'Jaipur','Lucknow','Surat','Nagpur','Indore','Bhopal','Chandigarh'])[1 + (n % 15)],
    (ARRAY['Maharashtra','Delhi','Karnataka','Tamil Nadu','Telangana','Maharashtra','West Bengal',
           'Gujarat','Rajasthan','UP','Gujarat','Maharashtra','MP','MP','Punjab'])[1 + (n % 15)],
    'India',
    LPAD(CAST(100000 + n * 317 % 900000 AS TEXT), 6, '0'),
    (ARRAY['bronze','bronze','silver','silver','gold','platinum'])[1 + (n % 6)],
    NOW() - (INTERVAL '1 day' * (730 - n * 3))
FROM generate_series(1, 200) AS n;

-- ── 5. ORDERS (800 rows) ───────────────────────────────────
INSERT INTO orders (customer_id, status, subtotal, discount_amount, tax_amount, shipping_amount, total_amount, shipping_city, created_at, updated_at)
SELECT
    1 + (n % 200),
    (ARRAY['delivered','delivered','delivered','delivered',
           'shipped','confirmed','processing','cancelled','refunded'])[1 + (n % 9)],
    ROUND(CAST(800 + (n * 12347 % 79200) AS NUMERIC), 2),
    ROUND(CAST((n * 3571 % 1500) AS NUMERIC), 2),
    ROUND(CAST((800 + (n * 12347 % 79200)) * 0.18 AS NUMERIC), 2),
    CASE WHEN (n * 12347 % 79200) < 5000 THEN 99 ELSE 0 END,
    ROUND(CAST(
        (800 + (n * 12347 % 79200)) * 1.18
        - (n * 3571 % 1500)
        + CASE WHEN (n * 12347 % 79200) < 5000 THEN 99 ELSE 0 END
    AS NUMERIC), 2),
    (ARRAY['Mumbai','Delhi','Bangalore','Chennai','Hyderabad','Pune','Kolkata',
           'Ahmedabad','Jaipur','Lucknow','Surat','Nagpur','Indore','Bhopal','Chandigarh'])[1 + (n % 15)],
    -- Spread across 24 months (Jan 2023 – Dec 2024) with Diwali/Oct peak
    TIMESTAMP '2023-01-01' + (INTERVAL '1 day' * FLOOR(n::FLOAT / 800 * 730))
        + (INTERVAL '1 hour' * (n % 24)),
    TIMESTAMP '2023-01-01' + (INTERVAL '1 day' * FLOOR(n::FLOAT / 800 * 730))
        + (INTERVAL '2 hour' * (n % 24))
FROM generate_series(1, 800) AS n;

-- ── 6. ORDER ITEMS (~2400 rows, 3 per order) ───────────────
INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount)
SELECT
    1 + (n % 800)                                        AS order_id,
    1 + ((n / 800 * 17 + n % 50) % 50)                  AS product_id,
    1 + (n % 4)                                          AS quantity,
    p.price                                              AS unit_price,
    CASE WHEN n % 8 = 0 THEN ROUND((p.price * 0.1)::NUMERIC, 2) ELSE 0 END AS discount
FROM generate_series(0, 2399) AS n
JOIN products p ON p.id = 1 + ((n / 800 * 17 + n % 50) % 50);

-- ── 7. PAYMENTS (1 per order) ──────────────────────────────
INSERT INTO payments (order_id, payment_method, status, amount, transaction_id, gateway, processed_at)
SELECT
    o.id,
    (ARRAY['upi','upi','credit_card','debit_card','net_banking','cod','wallet','emi'])[1 + (o.id % 8)],
    CASE o.status
        WHEN 'cancelled' THEN 'failed'
        WHEN 'refunded'  THEN 'refunded'
        ELSE 'completed'
    END,
    o.total_amount,
    'TXN' || LPAD(o.id::TEXT, 8, '0') || LPAD(CAST(o.id * 9871 % 99999 AS TEXT), 5, '0'),
    (ARRAY['Razorpay','Razorpay','Paytm','PhonePe','Stripe','COD','Paytm','Razorpay'])[1 + (o.id % 8)],
    o.created_at + INTERVAL '5 minutes'
FROM orders o;

-- ── 8. PRODUCT VIEWS (5000 rows) ───────────────────────────
INSERT INTO product_views (customer_id, product_id, session_id, source, viewed_at)
SELECT
    1 + (n % 200),
    1 + (n % 50),
    'sess-' || LPAD(CAST(n * 7 % 1000 AS TEXT), 4, '0'),
    (ARRAY['search','search','recommendation','category','direct'])[1 + (n % 5)],
    NOW() - (INTERVAL '1 minute' * (n * 47 % 525600))
FROM generate_series(1, 5000) AS n;

-- ── 9. REVIEWS (~400 rows) ─────────────────────────────────
INSERT INTO reviews (customer_id, product_id, order_id, rating, title, comment, is_verified_purchase)
SELECT
    1 + (n % 200),
    1 + (n % 50),
    1 + (n % 800),
    (ARRAY[5,5,5,4,4,4,3,2,1])[1 + (n % 9)],
    (ARRAY[
        'Excellent product!', 'Great value for money', 'Highly recommended',
        'Good quality', 'Satisfied with purchase', 'Average product',
        'Could be better', 'Not as expected', 'Disappointed'
    ])[1 + (n % 9)],
    (ARRAY[
        'Absolutely love this product. Best purchase ever!',
        'Great quality at this price point. Totally worth it.',
        'Works exactly as described. Fast delivery too.',
        'Good product overall. Packaging could be improved.',
        'Happy with the purchase. Would buy again.',
        'Decent but expected better build quality.',
        'Product is okay. Not impressed.',
        'Delivery was late and packaging was damaged.',
        'Does not match the description. Very disappointed.'
    ])[1 + (n % 9)],
    (n % 3) != 0
FROM generate_series(1, 400) AS n
ON CONFLICT (customer_id, product_id) DO NOTHING;
