-- Atualiza o formulário de Abastecimentos de Equipamentos para usar os mesmos campos da Frota.
-- Execute no SQL Editor do Supabase antes de publicar o app.js atualizado.
alter table public.equipamentos_abastecimentos add column if not exists propriedade text;
alter table public.equipamentos_abastecimentos add column if not exists km_inicial text;
alter table public.equipamentos_abastecimentos add column if not exists km_atual text;
alter table public.equipamentos_abastecimentos add column if not exists km_rodado text;
alter table public.equipamentos_abastecimentos add column if not exists tanque_cheio text;
alter table public.equipamentos_abastecimentos add column if not exists media text;
