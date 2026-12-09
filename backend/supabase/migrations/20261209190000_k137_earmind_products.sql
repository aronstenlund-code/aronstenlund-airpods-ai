-- K137 (D312): the purchases' product ids without the company: se.earmind.<name>, same name, kind and credits as the old
-- com.rsolutions.lumen.<name>. The old rows stay: they are allowed until TestFlight (no real purchase exists), nothing is
-- removed. The launch packs (.launch) are read from their base product in code (K119).
insert into public.store_products (product_id, kind, credits) values
  ('se.earmind.credits.100', 'credits', 100), ('se.earmind.credits.500', 'credits', 500),
  ('se.earmind.credits.2000', 'credits', 2000), ('se.earmind.sub.week', 'subscription', 0)
on conflict (product_id) do nothing;
