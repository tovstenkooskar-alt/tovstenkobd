-- Каталог запросов. Выполнять после загрузки данных.
SET search_path = ads, pg_catalog;
SET TIME ZONE 'Europe/Moscow';

-- З01. Поиск смартфонов в Москве
SELECT id_объявления AS номер, заголовок, цена, продавец
FROM v_catalog
WHERE город = 'Москва' AND категория = 'Телефоны'
  AND заголовок ILIKE '%смартфон%' AND цена BETWEEN 10000 AND 25000
ORDER BY дата_публикации DESC, номер LIMIT 10;

-- З02. Карточка объявления и галерея
SELECT a.заголовок, a.описание, a.продавец, a.цена,
       count(p.id_фото) AS фото
FROM v_catalog a LEFT JOIN photo p
  ON p.объявление = a.id_объявления
WHERE a.id_объявления = 1
GROUP BY a.id_объявления, a.заголовок, a.описание, a.продавец, a.цена;

-- З03. Переписка по объявлению № 1
SELECT to_char(m.дата_отправки,'HH24:MI') AS время,
       u.имя AS отправитель, m.текст
FROM message m JOIN app_user u ON u.id_пользователя = m.отправитель
WHERE m.объявление = 1 AND
  ((m.отправитель = 4 AND m.получатель = 1)
   OR (m.отправитель = 1 AND m.получатель = 4))
ORDER BY m.дата_отправки, m.id_сообщения;

-- З04. Три продавца с лучшим рейтингом
SELECT имя, отзывов, рейтинг FROM v_rating
WHERE отзывов >= 2
ORDER BY рейтинг DESC, отзывов DESC, id_пользователя LIMIT 3;

-- З05. Стоимость предложений по городам
SELECT город, count(*) AS объявлений, sum(цена) AS сумма,
       round(avg(цена),2) AS средняя
FROM v_catalog GROUP BY город HAVING count(*) >= 2
ORDER BY объявлений DESC, город;

-- З06. Открытые жалобы модератора
SELECT id_жалобы AS номер, заголовок, причина, отправитель
FROM v_cases ORDER BY id_жалобы;

-- З07. Объявления без снимков в очереди модерации
SELECT l.id_объявления AS номер, l.заголовок, u.имя AS продавец
FROM listing l JOIN app_user u ON u.id_пользователя = l.пользователь
WHERE l.статус = 'на модерации' AND NOT EXISTS
  (SELECT 1 FROM photo p WHERE p.объявление = l.id_объявления)
ORDER BY l.id_объявления;

-- З08. Собеседники Анны
WITH contacts AS (
  SELECT отправитель AS id FROM message WHERE получатель = 1
  UNION
  SELECT получатель FROM message WHERE отправитель = 1
)
SELECT id, имя FROM contacts
JOIN app_user ON id_пользователя = id ORDER BY id;

-- З09. Сроки снятия с публикации
SELECT id_объявления AS номер, заголовок,
       CURRENT_DATE - дата_публикации AS дней,
       CASE WHEN дата_публикации <= CURRENT_DATE - 30
            THEN 'снять' ELSE 'оставить' END AS действие
FROM listing WHERE статус = 'активно'
  AND дата_публикации <= CURRENT_DATE - 29
ORDER BY дней DESC, номер;

-- З10. Объявления продавца по статусам
SELECT статус, count(*) AS количество, sum(цена) AS сумма
FROM listing WHERE пользователь = 1
GROUP BY статус ORDER BY количество DESC, статус;

-- З11. Продавцы без отзывов
SELECT u.имя, r.отзывов, r.рейтинг
FROM app_user u JOIN v_rating r USING (id_пользователя)
WHERE r.отзывов = 0 AND EXISTS
  (SELECT 1 FROM listing l WHERE l.пользователь = u.id_пользователя)
ORDER BY u.id_пользователя;

-- З12. Подкатегории электроники
SELECT p.название AS раздел, c.название AS подкатегория,
       count(a.id_объявления) AS объявлений
FROM category c JOIN category p
  ON p.id_категории = c.родительская_категория
LEFT JOIN v_catalog a ON a.категория = c.название
WHERE p.название = 'Электроника'
GROUP BY p.название, c.название ORDER BY объявлений DESC, c.название;
