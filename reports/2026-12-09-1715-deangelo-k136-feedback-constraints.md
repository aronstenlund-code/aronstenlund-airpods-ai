# K136: kontroller på public.feedback (Deangelo körde Kevins läsfråga, 2026-12-09 17:15)

Fråga: `select conname, pg_get_constraintdef(oid) from pg_constraint where conrelid='public.feedback'::regclass and contype='c';`

| conname | def |
|---|---|
| feedback_answer_check | CHECK (char_length(answer) <= 4000) |
| feedback_app_version_check | CHECK (char_length(app_version) <= 32) |
| feedback_comment_check | CHECK (char_length(comment) <= 2000) |
| feedback_fragment_check | CHECK (char_length(fragment) <= 1000) |
| feedback_install_id_check | CHECK (install_id ~ '^[A-Za-z0-9_-]{8,64}$') |
| feedback_mode_check | CHECK (char_length(mode) <= 32) |
| feedback_persona_check | CHECK (char_length(persona) <= 32) |
| feedback_status_check | CHECK (status = ANY (ARRAY['new','processed'])) |
| feedback_type_check | CHECK (type = ANY (ARRAY['report','app','suggestion'])) |

`type` tillåter inte `contact` i dag – migrationen behöver lägga till det.
