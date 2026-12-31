-- Avisos en inglés y portugués (opcionales; si faltan, se muestra el español)
alter table public.aviso add column if not exists titulo_en text, add column if not exists texto_en text,
  add column if not exists titulo_pt text, add column if not exists texto_pt text;
alter table public.aviso drop constraint if exists aviso_texto_en_check, drop constraint if exists aviso_texto_pt_check;
alter table public.aviso add constraint aviso_texto_en_check check (char_length(texto_en) <= 2000),
  add constraint aviso_texto_pt_check check (char_length(texto_pt) <= 2000);
