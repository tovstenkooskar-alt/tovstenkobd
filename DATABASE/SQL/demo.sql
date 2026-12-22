-- Платформа объявлений • База platform_ads • Схема ads
-- В Query Tool выделите один запрос целиком и нажмите F5.
-- Все запросы только читают данные.

-- 1. Какие объявления сейчас видят покупатели?
SELECT id_объявления AS номер, заголовок,
       город, цена, продавец
FROM ads.v_catalog
ORDER BY id_объявления;

-- 2. Найдём смартфоны в Москве за 10–25 тысяч рублей.
SELECT заголовок, цена, продавец
FROM ads.v_catalog
WHERE город = 'Москва' AND категория = 'Телефоны'
  AND заголовок ILIKE '%смартфон%'
  AND цена BETWEEN 10000 AND 25000
ORDER BY цена;

-- 3. Как связаны объявление, его автор и город?
-- Здесь видны все объявления, включая снятые с публикации.
SELECT l.заголовок, u.имя AS продавец, c.название AS город,
       l.цена, l.статус
FROM ads.listing AS l
JOIN ads.app_user AS u ON u.id_пользователя = l.пользователь
JOIN ads.city AS c ON c.id_города = l.город
ORDER BY l.id_объявления;

-- 4. Диалог по первому объявлению. Выбираем только двух участников.
SELECT to_char(m.дата_отправки, 'HH24:MI') AS время,
       u.имя AS отправитель, m.текст
FROM ads.message AS m
JOIN ads.app_user AS u ON u.id_пользователя = m.отправитель
WHERE m.объявление = 1
  AND (m.отправитель, m.получатель) IN ((1, 4), (4, 1))
ORDER BY m.дата_отправки, m.id_сообщения;

-- 5. Три лучших продавца среди тех, кто получил хотя бы два отзыва.
SELECT имя, отзывов, рейтинг
FROM ads.v_rating
WHERE отзывов >= 2
ORDER BY рейтинг DESC, отзывов DESC, id_пользователя
LIMIT 3;

-- 6. Сколько объявлений каждого статуса хранится в базе?
SELECT статус, count(*) AS объявлений,
       round(avg(цена), 2) AS средняя_цена
FROM ads.listing
GROUP BY статус
ORDER BY объявлений DESC, статус;

-- 7. Какие жалобы ещё предстоит рассмотреть модератору?
SELECT id_жалобы AS номер, заголовок, причина, отправитель
FROM ads.v_cases
ORDER BY id_жалобы;

-- 8. Сколько записей в каждой таблице и во всей базе?
WITH объёмы(таблица, записей) AS (
    SELECT 'app_user', count(*) FROM ads.app_user
    UNION ALL SELECT 'category', count(*) FROM ads.category
    UNION ALL SELECT 'city', count(*) FROM ads.city
    UNION ALL SELECT 'complaint', count(*) FROM ads.complaint
    UNION ALL SELECT 'listing', count(*) FROM ads.listing
    UNION ALL SELECT 'message', count(*) FROM ads.message
    UNION ALL SELECT 'photo', count(*) FROM ads.photo
    UNION ALL SELECT 'review', count(*) FROM ads.review
)
SELECT coalesce(таблица, 'Итого') AS таблица, sum(записей) AS записей
FROM объёмы
GROUP BY ROLLUP (таблица)
ORDER BY grouping(таблица), таблица;
