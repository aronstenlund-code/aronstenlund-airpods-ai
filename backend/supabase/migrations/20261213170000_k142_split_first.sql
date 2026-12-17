-- K142 (D341): the first long paragraph of a text can be two parts (its first sentences, then the rest), so the first
-- sound comes after a short file. Behind DRILL_SPLIT_FIRST (off). Both columns are additive with safe defaults: the code
-- before D341 never reads or writes them. On `next` (1.1); applied with the 1.1 release, not with 1.0.
-- drill_items.continues: this part continues the paragraph of the part before (the app shows them as one).
alter table public.drill_items add column if not exists continues boolean not null default false;
-- drill_audio_files.context_prev/context_next: the text before and after the seam, sent to ElevenLabs as
-- previous_text/next_text so the tone continues (at most 220 characters each; never shown or billed by us).
alter table public.drill_audio_files add column if not exists context_prev text check (context_prev is null or char_length(context_prev) <= 400);
alter table public.drill_audio_files add column if not exists context_next text check (context_next is null or char_length(context_next) <= 400);
