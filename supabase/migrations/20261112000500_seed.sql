-- AFEST - 0005 - Seed de catálogo (sem dados pessoais ou credenciais)
-- Não cria usuários, organizadores, eventos, pedidos ou pagamentos fictícios.

insert into public.categorias (nome, icone, ordem)
values
  ('Show ao Vivo', 'music_note', 1),
  ('Exposição de Arte', 'palette', 2),
  ('Workshop', 'school', 3),
  ('Torneio', 'emoji_events', 4),
  ('Festa', 'celebration', 5),
  ('Teatro', 'theater_comedy', 6),
  ('Cinema', 'movie', 7),
  ('Gastronomia', 'restaurant', 8)
on conflict (nome) do nothing;

insert into public.cidades (nome, estado, uf)
values
  ('São Paulo', 'São Paulo', 'SP'),
  ('Rio de Janeiro', 'Rio de Janeiro', 'RJ'),
  ('Belo Horizonte', 'Minas Gerais', 'MG'),
  ('Salvador', 'Bahia', 'BA'),
  ('Fortaleza', 'Ceará', 'CE'),
  ('Curitiba', 'Paraná', 'PR'),
  ('Recife', 'Pernambuco', 'PE'),
  ('Porto Alegre', 'Rio Grande do Sul', 'RS'),
  ('Brasília', 'Distrito Federal', 'DF'),
  ('Manaus', 'Amazonas', 'AM')
on conflict (nome, uf) do nothing;
