insert into public.courts (
  id,
  name,
  city,
  latitude,
  longitude,
  image_url,
  address,
  description,
  is_active
)
values
  (
    '11111111-1111-1111-1111-111111111111',
    'Montcalm - Panier A',
    'Montpellier',
    43.6024,
    3.8730,
    'https://images.unsplash.com/photo-1546519638-68e109498ffc?auto=format&fit=crop&w=1400&q=80',
    'Rue des Chasseurs, Complexe Montcalm',
    'Demi-terrain exterieur tres frequente, ideal pour du 3v3 en soiree.',
    true
  ),
  (
    '22222222-2222-2222-2222-222222222222',
    'Jean Scialo - Panier 1',
    'Montpellier',
    43.6101,
    3.8843,
    'https://images.unsplash.com/photo-1518063319789-7217e6706b04?auto=format&fit=crop&w=1400&q=80',
    'Avenue du Pere Soulas, Complexe Jean Scialo',
    'Terrain recent avec bonne luminosite et rotation rapide des matchs.',
    true
  ),
  (
    '33333333-3333-3333-3333-333333333333',
    'Cavalade - Panier Test',
    'Montpellier',
    43.6013304,
    3.9120952,
    'https://images.unsplash.com/photo-1461896836934-ffe607ba8211?auto=format&fit=crop&w=1400&q=80',
    '349 Rue de la Cavalade, 34000 Montpellier',
    'Terrain de test pour validation locale des files d attente et du flux match.',
    true
  )
on conflict (id) do update
set
  name = excluded.name,
  city = excluded.city,
  latitude = excluded.latitude,
  longitude = excluded.longitude,
  image_url = excluded.image_url,
  address = excluded.address,
  description = excluded.description,
  is_active = excluded.is_active;
