BEGIN;
SET LOCAL search_path = ads, pg_catalog;
SET LOCAL TIME ZONE 'Europe/Moscow';
-- П1 · Поиск смартфонов в Москве
EXPLAIN (ANALYZE, BUFFERS)
SELECT id_объявления AS номер, заголовок, цена, продавец
FROM v_catalog
WHERE город = 'Москва' AND категория = 'Телефоны'
  AND заголовок ILIKE '%смартфон%' AND цена BETWEEN 10000 AND 25000
ORDER BY дата_публикации DESC, номер LIMIT 10;
-- П2 · Карточка объявления и галерея
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.заголовок, a.описание, a.продавец, a.цена,
       count(p.id_фото) AS фото
FROM v_catalog a LEFT JOIN photo p
  ON p.объявление = a.id_объявления
WHERE a.id_объявления = 1
GROUP BY a.id_объявления, a.заголовок, a.описание, a.продавец, a.цена;
-- П3 · Переписка по объявлению № 1
EXPLAIN (ANALYZE, BUFFERS)
SELECT to_char(m.дата_отправки,'HH24:MI') AS время,
       u.имя AS отправитель, m.текст
FROM message m JOIN app_user u ON u.id_пользователя = m.отправитель
WHERE m.объявление = 1 AND
  ((m.отправитель = 4 AND m.получатель = 1)
   OR (m.отправитель = 1 AND m.получатель = 4))
ORDER BY m.дата_отправки, m.id_сообщения;
-- П3 · запись сообщения с откатом
EXPLAIN (ANALYZE, BUFFERS)
INSERT INTO message (id_сообщения, текст, отправитель,
                    получатель, объявление)
OVERRIDING SYSTEM VALUE VALUES (-1,'Проверка',4,1,1);
ROLLBACK;
