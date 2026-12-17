-- Rollback of K142 (D341). Refuses when a split paragraph exists: dropping `continues` would show its two parts as
-- two paragraphs. Context columns only steer ElevenLabs and are dropped freely.
do $$
begin
  if exists (select 1 from public.drill_items where continues) then
    raise exception 'K142 rollback refused: drill_items has split paragraphs (continues = true)';
  end if;
end $$;
alter table public.drill_items drop column if exists continues;
alter table public.drill_audio_files drop column if exists context_prev;
alter table public.drill_audio_files drop column if exists context_next;
