-- Демонстрационные операции. Изменения отменяются.
BEGIN;
SET LOCAL search_path = ads, pg_catalog;

-- 1. Модератор публикует объявление из очереди.
SELECT id_объявления, статус FROM listing
WHERE id_объявления = 9 AND статус = 'на модерации' FOR UPDATE;
UPDATE listing SET статус = 'активно', дата_публикации = CURRENT_DATE
WHERE id_объявления = 9 AND статус = 'на модерации'
RETURNING id_объявления, статус;

-- 2. После редактирования нужна повторная проверка.
SELECT id_объявления, цена FROM listing WHERE id_объявления = 9;
UPDATE listing SET цена = 2500 WHERE id_объявления = 9
RETURNING id_объявления, цена, статус, дата_публикации;

-- 3. Закрытие только открытой жалобы.
SELECT id_жалобы, статус FROM complaint
WHERE id_жалобы = 3 AND статус = 'открыта' FOR UPDATE;
UPDATE complaint SET статус = 'закрыта'
WHERE id_жалобы = 3 AND статус = 'открыта'
RETURNING id_жалобы, статус;

-- 4. Отправка сообщения и получение истории.
INSERT INTO message (id_сообщения, текст, отправитель,
                    получатель, объявление)
OVERRIDING SYSTEM VALUE VALUES (-1,'Я на месте.',4,1,1);
SELECT отправитель, получатель, текст FROM message
WHERE объявление = 1 AND (отправитель,получатель) IN ((1,4),(4,1))
ORDER BY дата_отправки, id_сообщения;

-- 5. Проверка каскадного удаления на отдельной карточке.
INSERT INTO listing (id_объявления, заголовок, описание, цена,
                     пользователь, категория, город)
OVERRIDING SYSTEM VALUE VALUES (-1,'Проба','Проба',0,1,2,1);
INSERT INTO photo OVERRIDING SYSTEM VALUE VALUES (-1,'test.jpg',-1);
SELECT id_объявления, id_фото FROM listing JOIN photo
  ON объявление = id_объявления WHERE id_объявления = -1;
DELETE FROM listing WHERE id_объявления = -1;
SELECT count(*) AS осталось_фото FROM photo WHERE объявление = -1;
ROLLBACK;
