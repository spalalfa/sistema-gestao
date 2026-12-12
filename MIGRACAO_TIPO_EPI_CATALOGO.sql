-- Execute no SQL Editor do Supabase antes de usar o novo campo no Catálogo de EPI's.
ALTER TABLE public.cad_epis
ADD COLUMN IF NOT EXISTS tipo_epi text;
