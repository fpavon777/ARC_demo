-- Demo data: 36 customers (codes 1 to 36) spread over Spain (real cities with their coordinates, jittered a few
-- kilometres so no two customers share a point) and 1000 delivery notes with random values.
-- It only loads into empty tables, so running it again never duplicates or overwrites what the
-- user maintains; `make db-reset` rebuilds everything. setseed makes the "random" data the
-- same on every build.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM clientes) OR EXISTS (SELECT 1 FROM albaranes) THEN
    RETURN;
  END IF;
  PERFORM setseed(0.4242);

  INSERT INTO clientes (nombre, nif, direccion, cpostal, ciudad, provincia, pais, telefono,
                        email, tipo, latitud, longitud, observaciones)
  WITH ciudades (n, ciudad, provincia, cp, lat, lon) AS (VALUES
    ( 1, 'Madrid',                   'Madrid',                '28',  40.4168,  -3.7038),
    ( 2, 'Barcelona',                'Barcelona',             '08',  41.3874,   2.1686),
    ( 3, 'Valencia',                 'Valencia',              '46',  39.4699,  -0.3763),
    ( 4, 'Sevilla',                  'Sevilla',               '41',  37.3891,  -5.9845),
    ( 5, 'Zaragoza',                 'Zaragoza',              '50',  41.6488,  -0.8891),
    ( 6, 'Málaga',                   'Málaga',                '29',  36.7213,  -4.4214),
    ( 7, 'Murcia',                   'Murcia',                '30',  37.9922,  -1.1307),
    ( 8, 'Palma',                    'Illes Balears',         '07',  39.5696,   2.6502),
    ( 9, 'Las Palmas de Gran Canaria','Las Palmas',           '35',  28.1235, -15.4363),
    (10, 'Bilbao',                   'Bizkaia',               '48',  43.2630,  -2.9350),
    (11, 'Alicante',                 'Alicante',              '03',  38.3452,  -0.4810),
    (12, 'Córdoba',                  'Córdoba',               '14',  37.8882,  -4.7794),
    (13, 'Valladolid',               'Valladolid',            '47',  41.6523,  -4.7245),
    (14, 'Vigo',                     'Pontevedra',            '36',  42.2406,  -8.7207),
    (15, 'Gijón',                    'Asturias',              '33',  43.5322,  -5.6611),
    (16, 'A Coruña',                 'A Coruña',              '15',  43.3623,  -8.4115),
    (17, 'Granada',                  'Granada',               '18',  37.1773,  -3.5986),
    (18, 'Vitoria-Gasteiz',          'Álava',                 '01',  42.8467,  -2.6716),
    (19, 'Elche',                    'Alicante',              '03',  38.2699,  -0.7126),
    (20, 'Oviedo',                   'Asturias',              '33',  43.3614,  -5.8593),
    (21, 'Santa Cruz de Tenerife',   'Santa Cruz de Tenerife','38',  28.4636, -16.2518),
    (22, 'Pamplona',                 'Navarra',               '31',  42.8125,  -1.6458),
    (23, 'Santander',                'Cantabria',             '39',  43.4623,  -3.8099),
    (24, 'San Sebastián',            'Gipuzkoa',              '20',  43.3183,  -1.9812),
    (25, 'Burgos',                   'Burgos',                '09',  42.3439,  -3.6969),
    (26, 'Albacete',                 'Albacete',              '02',  38.9943,  -1.8585),
    (27, 'Salamanca',                'Salamanca',             '37',  40.9701,  -5.6635),
    (28, 'Logroño',                  'La Rioja',              '26',  42.4627,  -2.4450),
    (29, 'Badajoz',                  'Badajoz',               '06',  38.8794,  -6.9707),
    (30, 'Huelva',                   'Huelva',                '21',  37.2614,  -6.9447),
    (31, 'León',                     'León',                  '24',  42.5987,  -5.5671),
    (32, 'Tarragona',                'Tarragona',             '43',  41.1189,   1.2445),
    (33, 'Cádiz',                    'Cádiz',                 '11',  36.5271,  -6.2886),
    (34, 'Toledo',                   'Toledo',                '45',  39.8628,  -4.0273),
    (35, 'Castellón de la Plana',    'Castellón',             '12',  39.9864,  -0.0513),
    (36, 'Almería',                  'Almería',               '04',  36.8340,  -2.4637)
  ),
  rubros AS (SELECT ARRAY['Ferretería', 'Suministros', 'Distribuciones', 'Talleres', 'Transportes',
                          'Construcciones', 'Electrodomésticos', 'Alimentación', 'Muebles',
                          'Informática', 'Gráficas', 'Hostelería'] AS r),
  apellidos AS (SELECT ARRAY['García', 'Fernández', 'López', 'Martínez', 'Sánchez', 'Pérez', 'Gómez',
                             'Ruiz', 'Díaz', 'Moreno', 'Álvarez', 'Romero', 'Navarro', 'Torres',
                             'Domínguez', 'Vázquez', 'Ramos', 'Gil', 'Serrano', 'Blanco', 'Molina',
                             'Castro', 'Ortega', 'Rubio', 'Marín', 'Sanz', 'Iglesias', 'Núñez',
                             'Medina', 'Garrido', 'Cortés', 'Santos', 'Guerrero', 'Lozano', 'Cano',
                             'Prieto'] AS a),
  calles AS (SELECT ARRAY['Calle Mayor', 'Avenida de la Constitución', 'Calle Real', 'Paseo del Prado',
                          'Calle del Comercio', 'Avenida de Europa', 'Polígono Industrial Norte',
                          'Calle San Fernando', 'Ronda de Circunvalación', 'Calle de la Industria'] AS c),
  notas AS (SELECT ARRAY['Cliente preferente. Pago a 30 días.',
                         'Entregar en horario de mañana.',
                         'Solicita factura electrónica.',
                         'Revisar el riesgo antes de servir pedidos grandes.',
                         'Pago a 60 días, descuento por volumen del 3 %.',
                         'Contactar con el responsable de compras antes de enviar.'] AS n),
  base AS (
    SELECT ci.*, r.r[1 + floor(random() * 12)::int] AS rubro, a.a[ci.n] AS apellido,
           c.c[1 + floor(random() * 10)::int] AS calle,
           CASE WHEN random() < 0.7 THEN 'S.L.' ELSE 'S.A.' END AS forma,
           floor(random() * 2)::int AS tipo_n, random() AS r_nota,
           1 + floor(random() * 150)::int AS num_calle,
           floor(random() * 1000)::int AS sufijo_cp,
           (random() - 0.5) * 0.06 AS dlat, (random() - 0.5) * 0.08 AS dlon,
           floor(random() * 100000000)::int AS nif_n, floor(random() * 100000000)::int AS tel_n,
           1 + floor(random() * 6)::int AS nota_n
    FROM ciudades ci, rubros r, apellidos a, calles c
  )
  SELECT b.rubro || ' ' || b.apellido || ' ' || b.forma,
         'B' || lpad(b.nif_n::text, 8, '0'),
         b.calle || ', ' || b.num_calle,
         b.cp || lpad(b.sufijo_cp::text, 3, '0'),
         b.ciudad, b.provincia, 'ES',
         '+349' || lpad((b.tel_n % 100000000)::text, 8, '0'),
         'contacto@' || lower(translate(b.rubro || b.apellido, 'áéíóúÁÉÍÓÚñÑ ', 'aeiouaeiounn')) || '.es',
         (ARRAY['A', 'N'])[1 + b.tipo_n],
         round((b.lat + b.dlat)::numeric, 6), round((b.lon + b.dlon)::numeric, 6),
         CASE WHEN b.r_nota < 0.5 THEN (SELECT n[b.nota_n] FROM notas) END
  FROM base b
  ORDER BY b.n;

  INSERT INTO albaranes (estado, cliente, fecha, importe, ffacturacion, fanulacion, observaciones)
  WITH notas AS (SELECT ARRAY['Entrega parcial, resto pendiente.',
                              'Mercancía devuelta por embalaje dañado.',
                              'Pedido urgente.',
                              'Pendiente de firma del cliente.',
                              'Cliente recoge en almacén.',
                              'Se ha aplicado descuento comercial.',
                              'Incidencia en el transporte, reclamado al transportista.'] AS n),
  gen AS (
    SELECT g,
           1 + floor(random() * 36)::int AS cliente,
           date '2026-01-01' + floor(random() * 300)::int AS fecha,
           random() AS r_estado,
           round((100 + random() * 4900)::numeric, 2) AS importe,
           random() AS r_nota, 1 + floor(random() * 7)::int AS nota_n
    FROM generate_series(1, 1000) AS g
  )
  SELECT gen.estado, gen.cliente, gen.fecha, gen.importe,
         CASE WHEN gen.estado = 'F' THEN gen.fecha + gen.dias END,
         CASE WHEN gen.estado = 'N' THEN gen.fecha + gen.dias END,
         CASE WHEN gen.r_nota < 0.35 THEN (SELECT n[gen.nota_n] FROM notas) END
  FROM (SELECT g.*,
               CASE WHEN g.r_estado < 0.30 THEN 'A' WHEN g.r_estado < 0.45 THEN 'B'
                    WHEN g.r_estado < 0.90 THEN 'F' ELSE 'N' END AS estado,
               1 + floor(g.r_nota * 100)::int % 25 AS dias
          FROM gen g) gen
  ORDER BY gen.fecha, gen.g;
END
$$;
