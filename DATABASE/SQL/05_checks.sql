-- Ожидаемые ошибки перехватываются внутри отдельных блоков.
-- Неверный код, имя ограничения или отсутствие ошибки прерывают тест.
BEGIN;
SET LOCAL search_path = ads, pg_catalog;
DO $checks$
DECLARE actual text;
BEGIN
  -- К01. PK города
  BEGIN
    INSERT INTO city (id_города, название)
    OVERRIDING SYSTEM VALUE VALUES (1,'Тест');
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К01. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'pk_city' THEN RAISE; END IF;
    RAISE NOTICE 'К01 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К02. FK фотографии
  BEGIN
    INSERT INTO photo OVERRIDING SYSTEM VALUE
    VALUES (-1,'bad.jpg',99999);
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К02. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23503' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'fk_photo_ad' THEN RAISE; END IF;
    RAISE NOTICE 'К02 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К03. Email · Б5
  BEGIN
    PERFORM 1 FROM app_user WHERE id_пользователя = 2;
    UPDATE app_user SET email = 'u1@example.org'
    WHERE id_пользователя = 2;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К03. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'uq_email' THEN RAISE; END IF;
    RAISE NOTICE 'К03 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К04. Телефон
  BEGIN
    PERFORM 1 FROM app_user WHERE id_пользователя = 2;
    UPDATE app_user SET телефон = '+70000000001'
    WHERE id_пользователя = 2;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К04. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'uq_phone' THEN RAISE; END IF;
    RAISE NOTICE 'К04 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К05. Категория
  BEGIN
    PERFORM 1 FROM category WHERE id_категории = 3;
    UPDATE category SET название = 'Дом'
    WHERE id_категории = 3;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К05. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'uq_category' THEN RAISE; END IF;
    RAISE NOTICE 'К05 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К06. Адрес фото
  BEGIN
    PERFORM 1 FROM photo WHERE id_фото = 2;
    UPDATE photo SET url_файла =
    'https://example.org/img/1/1.jpg' WHERE id_фото = 2;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К06. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'uq_photo_url' THEN RAISE; END IF;
    RAISE NOTICE 'К06 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К07. Повтор жалобы
  BEGIN
    INSERT INTO complaint OVERRIDING SYSTEM VALUE
    VALUES (-1,'Повтор','открыта',6,10);
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К07. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'uq_report' THEN RAISE; END IF;
    RAISE NOTICE 'К07 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К08. Статус профиля
  BEGIN
    PERFORM 1 FROM app_user WHERE id_пользователя = 4;
    UPDATE app_user SET статус = 'гость'
    WHERE id_пользователя = 4;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К08. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'ck_user_status' THEN RAISE; END IF;
    RAISE NOTICE 'К08 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К09. Цена · Б3
  BEGIN
    PERFORM 1 FROM listing WHERE id_объявления = 2;
    UPDATE listing SET цена = -1
    WHERE id_объявления = 2;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К09. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'ck_price' THEN RAISE; END IF;
    RAISE NOTICE 'К09 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К10. Статус лота
  BEGIN
    PERFORM 1 FROM listing WHERE id_объявления = 9;
    UPDATE listing SET статус = 'продано'
    WHERE id_объявления = 9;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К10. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'ck_listing_status' THEN RAISE; END IF;
    RAISE NOTICE 'К10 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К11. Дата публикации
  BEGIN
    PERFORM 1 FROM listing WHERE id_объявления = 9;
    UPDATE listing SET статус = 'активно'
    WHERE id_объявления = 9;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К11. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'ck_pub_date' THEN RAISE; END IF;
    RAISE NOTICE 'К11 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К12. Оценка · Б4
  BEGIN
    PERFORM 1 FROM review WHERE id_отзыва = 1;
    UPDATE review SET оценка = 6
    WHERE id_отзыва = 1;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К12. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'ck_grade' THEN RAISE; END IF;
    RAISE NOTICE 'К12 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К13. Самоотзыв · Б2
  BEGIN
    PERFORM 1 FROM review WHERE id_отзыва = 1;
    UPDATE review SET автор = получатель
    WHERE id_отзыва = 1;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К13. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'ck_not_self' THEN RAISE; END IF;
    RAISE NOTICE 'К13 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К14. Статус жалобы
  BEGIN
    PERFORM 1 FROM complaint WHERE id_жалобы = 1;
    UPDATE complaint SET статус = 'проверка'
    WHERE id_жалобы = 1;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К14. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'ck_case_status' THEN RAISE; END IF;
    RAISE NOTICE 'К14 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К15. Обязательное имя
  BEGIN
    PERFORM 1 FROM app_user WHERE id_пользователя = 1;
    UPDATE app_user SET имя = NULL
    WHERE id_пользователя = 1;
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К15. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE '23502' THEN
    GET STACKED DIAGNOSTICS actual = COLUMN_NAME;
    IF actual IS DISTINCT FROM 'имя' THEN RAISE; END IF;
    RAISE NOTICE 'К15 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К16. Публикация · Б1
  BEGIN
    INSERT INTO listing OVERRIDING SYSTEM VALUE
    VALUES (-1,'Тест','Тест',1,'активно',CURRENT_DATE,1,6,1);
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К16. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    GET STACKED DIAGNOSTICS actual = MESSAGE_TEXT;
    IF actual IS DISTINCT FROM 'Сначала отправьте объявление на модерацию' THEN RAISE; END IF;
    RAISE NOTICE 'К16 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К17. Фото № 11 · Б7
  BEGIN
    INSERT INTO photo OVERRIDING SYSTEM VALUE
    VALUES (-1,'extra.jpg',6);
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К17. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    GET STACKED DIAGNOSTICS actual = MESSAGE_TEXT;
    IF actual IS DISTINCT FROM 'К объявлению уже прикреплено 10 фотографий' THEN RAISE; END IF;
    RAISE NOTICE 'К17 OK [%] %', SQLSTATE, SQLERRM;
  END;
  -- К18. Чат · Б8
  BEGIN
    INSERT INTO message OVERRIDING SYSTEM VALUE
    VALUES (-1,'Тест',4,11,12,DEFAULT);
    RAISE EXCEPTION USING ERRCODE = 'P0099',
      MESSAGE = 'К18. Некорректная запись принята';
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    GET STACKED DIAGNOSTICS actual = MESSAGE_TEXT;
    IF actual IS DISTINCT FROM 'Нельзя писать заблокированному пользователю' THEN RAISE; END IF;
    RAISE NOTICE 'К18 OK [%] %', SQLSTATE, SQLERRM;
  END;
END $checks$;
SELECT 'Пройдено 18 проверок' AS результат;
ROLLBACK;
