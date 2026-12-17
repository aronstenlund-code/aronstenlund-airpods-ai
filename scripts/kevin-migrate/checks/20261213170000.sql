-- K142 (D341): the three columns exist; no split paragraph until DRILL_SPLIT_FIRST is on (read only).
select json_build_object(
  'continues', exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'drill_items' and column_name = 'continues'),
  'context_prev', exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'drill_audio_files' and column_name = 'context_prev'),
  'context_next', exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'drill_audio_files' and column_name = 'context_next'),
  'split_paragraphs', (select count(*) from public.drill_items where continues)
) as k142;
