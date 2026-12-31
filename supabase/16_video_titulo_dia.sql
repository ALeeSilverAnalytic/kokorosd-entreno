-- Título opcional para cada grupo (día) de vídeos de clase
alter table public.clase_video add column if not exists titulo_dia text;
