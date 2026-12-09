-- K137: the product rows, old and new (read only).
select json_agg(json_build_object('id', product_id, 'kind', kind, 'credits', credits) order by product_id) as k137 from public.store_products;
