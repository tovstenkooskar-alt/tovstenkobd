-- Платформа объявлений. Запустить один раз в новой БД (UTF-8).
BEGIN;
-- Этап 4. Создание таблиц и индексов в новой схеме.

CREATE SCHEMA ads;
SET LOCAL search_path = ads, pg_catalog;

CREATE TABLE app_user (
  id_пользователя INTEGER GENERATED ALWAYS AS IDENTITY,
  имя VARCHAR(100) NOT NULL,
  email VARCHAR(255) NOT NULL,
  пароль_хеш VARCHAR(255) NOT NULL,
  телефон VARCHAR(20),
  статус VARCHAR(20) NOT NULL DEFAULT 'не подтверждён',
  дата_регистрации DATE NOT NULL DEFAULT CURRENT_DATE,
  CONSTRAINT pk_user PRIMARY KEY (id_пользователя),
  CONSTRAINT uq_email UNIQUE (email),
  CONSTRAINT uq_phone UNIQUE (телефон),
  CONSTRAINT ck_user_status CHECK (статус IN
    ('активен','заблокирован','не подтверждён'))
);

CREATE TABLE category (
  id_категории SMALLINT GENERATED ALWAYS AS IDENTITY,
  название VARCHAR(100) NOT NULL,
  родительская_категория SMALLINT,
  CONSTRAINT pk_category PRIMARY KEY (id_категории),
  CONSTRAINT uq_category UNIQUE (название),
  CONSTRAINT fk_parent FOREIGN KEY (родительская_категория)
    REFERENCES category (id_категории)
    ON UPDATE CASCADE ON DELETE SET NULL
);

CREATE TABLE city (
  id_города SMALLINT GENERATED ALWAYS AS IDENTITY,
  название VARCHAR(100) NOT NULL,
  регион VARCHAR(100),
  CONSTRAINT pk_city PRIMARY KEY (id_города)
);

CREATE TABLE listing (
  id_объявления BIGINT GENERATED ALWAYS AS IDENTITY,
  заголовок VARCHAR(200) NOT NULL,
  описание TEXT NOT NULL,
  цена NUMERIC(12,2) NOT NULL,
  статус VARCHAR(25) NOT NULL DEFAULT 'на модерации',
  дата_публикации DATE,
  пользователь INTEGER NOT NULL,
  категория SMALLINT NOT NULL,
  город SMALLINT NOT NULL,
  CONSTRAINT pk_listing PRIMARY KEY (id_объявления),
  CONSTRAINT ck_price CHECK (цена >= 0 AND цена <> 'NaN'),
  CONSTRAINT ck_listing_status CHECK (статус IN
    ('на модерации','активно','снято с публикации','заблокировано')),
  CONSTRAINT ck_pub_date CHECK
    (статус <> 'активно' OR дата_публикации IS NOT NULL),
  CONSTRAINT fk_owner FOREIGN KEY (пользователь)
    REFERENCES app_user (id_пользователя)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_category FOREIGN KEY (категория)
    REFERENCES category (id_категории)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_city FOREIGN KEY (город)
    REFERENCES city (id_города) ON UPDATE CASCADE ON DELETE RESTRICT
) WITH (fillfactor = 85);

CREATE TABLE photo (
  id_фото BIGINT GENERATED ALWAYS AS IDENTITY,
  url_файла VARCHAR(500) NOT NULL,
  объявление BIGINT NOT NULL,
  CONSTRAINT pk_photo PRIMARY KEY (id_фото),
  CONSTRAINT uq_photo_url UNIQUE (url_файла),
  CONSTRAINT fk_photo_ad FOREIGN KEY (объявление)
    REFERENCES listing (id_объявления)
    ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE review (
  id_отзыва BIGINT GENERATED ALWAYS AS IDENTITY,
  текст TEXT,
  оценка SMALLINT NOT NULL,
  автор INTEGER NOT NULL,
  получатель INTEGER NOT NULL,
  объявление BIGINT NOT NULL,
  дата_создания DATE NOT NULL DEFAULT CURRENT_DATE,
  CONSTRAINT pk_review PRIMARY KEY (id_отзыва),
  CONSTRAINT ck_grade CHECK (оценка BETWEEN 1 AND 5),
  CONSTRAINT ck_not_self CHECK (автор <> получатель),
  CONSTRAINT fk_reviewer FOREIGN KEY (автор)
    REFERENCES app_user (id_пользователя)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_seller FOREIGN KEY (получатель)
    REFERENCES app_user (id_пользователя)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_review_ad FOREIGN KEY (объявление)
    REFERENCES listing (id_объявления)
    ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE message (
  id_сообщения BIGINT GENERATED ALWAYS AS IDENTITY,
  текст TEXT NOT NULL,
  отправитель INTEGER NOT NULL,
  получатель INTEGER NOT NULL,
  объявление BIGINT NOT NULL,
  дата_отправки TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_message PRIMARY KEY (id_сообщения),
  CONSTRAINT fk_sender FOREIGN KEY (отправитель)
    REFERENCES app_user (id_пользователя)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_recipient FOREIGN KEY (получатель)
    REFERENCES app_user (id_пользователя)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_message_ad FOREIGN KEY (объявление)
    REFERENCES listing (id_объявления)
    ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE complaint (
  id_жалобы INTEGER GENERATED ALWAYS AS IDENTITY,
  причина VARCHAR(255) NOT NULL,
  статус VARCHAR(20) NOT NULL DEFAULT 'открыта',
  отправитель INTEGER NOT NULL,
  объявление BIGINT NOT NULL,
  CONSTRAINT pk_complaint PRIMARY KEY (id_жалобы),
  CONSTRAINT uq_report UNIQUE (отправитель, объявление),
  CONSTRAINT ck_case_status CHECK (статус IN ('открыта','закрыта')),
  CONSTRAINT fk_reporter FOREIGN KEY (отправитель)
    REFERENCES app_user (id_пользователя)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_complaint_ad FOREIGN KEY (объявление)
    REFERENCES listing (id_объявления)
    ON UPDATE CASCADE ON DELETE RESTRICT
);

-- Справочники и каталог
CREATE INDEX ix_parent ON category (родительская_категория);
CREATE INDEX ix_city_lower ON city (lower(название));
CREATE INDEX ix_search ON listing
  (город, категория, дата_публикации DESC) WHERE статус = 'активно';
CREATE INDEX ix_owner ON listing (пользователь, статус);
CREATE INDEX ix_expiry ON listing (дата_публикации)
  WHERE статус = 'активно';
CREATE INDEX ix_pending ON listing (id_объявления)
  WHERE статус = 'на модерации';
CREATE INDEX ix_city ON listing (город);
CREATE INDEX ix_category ON listing (категория);
CREATE INDEX ix_gallery ON photo (объявление);

-- Отзывы, переписка и очередь жалоб
CREATE INDEX ix_rating ON review (получатель, дата_создания DESC)
  INCLUDE (оценка);
CREATE INDEX ix_review_ad ON review (объявление);
CREATE INDEX ix_author ON review (автор);
CREATE INDEX ix_thread ON message (объявление, дата_отправки);
CREATE INDEX ix_inbox ON message (получатель, дата_отправки DESC);
CREATE INDEX ix_outbox ON message (отправитель, дата_отправки DESC);
CREATE INDEX ix_open ON complaint (статус) WHERE статус = 'открыта';
CREATE INDEX ix_report_ad ON complaint (объявление);
-- Этап 5. Правила публикации и отчёты.

SET LOCAL search_path = ads, pg_catalog;

-- Б1. Роль модератора проверяет приложение.
CREATE FUNCTION check_listing() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, ads AS $$
DECLARE
  account_state text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.статус <> 'на модерации' THEN
      RAISE EXCEPTION 'Сначала отправьте объявление на модерацию';
    END IF;
    RETURN NEW;
  END IF;
  IF (NEW.цена, NEW.описание, NEW.заголовок, NEW.категория,
      NEW.город, NEW.пользователь) IS DISTINCT FROM
     (OLD.цена, OLD.описание, OLD.заголовок, OLD.категория,
      OLD.город, OLD.пользователь) THEN
    NEW.статус := 'на модерации';
    NEW.дата_публикации := NULL;
  END IF;
  IF NEW.статус = 'активно' AND OLD.статус <> 'активно' THEN
    IF OLD.статус <> 'на модерации' THEN
      RAISE EXCEPTION 'Для публикации нужна повторная модерация';
    END IF;
    SELECT статус INTO account_state FROM app_user
    WHERE id_пользователя = NEW.пользователь FOR NO KEY UPDATE;
    IF account_state = 'заблокирован' OR
       (account_state <> 'активен' AND EXISTS (
         SELECT 1 FROM category WHERE id_категории = NEW.категория
         AND название = 'Недвижимость')) THEN
      RAISE EXCEPTION 'Статус профиля не допускает публикацию';
    END IF;
    IF (SELECT count(*) FROM listing
        WHERE пользователь = NEW.пользователь
          AND статус = 'активно') >= 10 THEN
      RAISE EXCEPTION 'У продавца уже 10 активных объявлений';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tr_listing BEFORE INSERT OR UPDATE ON listing
  FOR EACH ROW EXECUTE FUNCTION check_listing();

-- Б7. Блокируем родительскую строку на время подсчёта.
CREATE FUNCTION check_photos() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, ads AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.объявление = OLD.объявление THEN
    RETURN NEW;
  END IF;
  PERFORM 1 FROM listing WHERE id_объявления = NEW.объявление
    FOR NO KEY UPDATE;
  IF (SELECT count(*) FROM photo
      WHERE объявление = NEW.объявление) >= 10 THEN
    RAISE EXCEPTION 'К объявлению уже прикреплено 10 фотографий';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tr_photos BEFORE INSERT OR UPDATE OF объявление
  ON photo FOR EACH ROW EXECUTE FUNCTION check_photos();

-- Б8. Получатель должен быть доступен для переписки.
CREATE FUNCTION check_recipient() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, ads AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM app_user
      WHERE id_пользователя = NEW.получатель
        AND статус = 'заблокирован') THEN
    RAISE EXCEPTION 'Нельзя писать заблокированному пользователю';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tr_message BEFORE INSERT OR UPDATE OF получатель
  ON message FOR EACH ROW EXECUTE FUNCTION check_recipient();

-- Б6. На 30-й день объявление исчезает из выдачи до запуска архивации.
CREATE VIEW v_catalog AS
SELECT l.id_объявления, l.заголовок, l.цена, l.дата_публикации,
       l.пользователь, u.имя AS продавец, c.название AS город,
       k.название AS категория, l.описание
FROM listing l
JOIN city c ON c.id_города = l.город
JOIN category k ON k.id_категории = l.категория
JOIN app_user u ON u.id_пользователя = l.пользователь
WHERE l.статус = 'активно' AND u.статус <> 'заблокирован'
  AND l.дата_публикации BETWEEN CURRENT_DATE - 29 AND CURRENT_DATE;

CREATE VIEW v_rating AS
SELECT u.id_пользователя, u.имя, count(r.id_отзыва) AS отзывов,
       round(avg(r.оценка), 2) AS рейтинг
FROM app_user u LEFT JOIN review r
  ON r.получатель = u.id_пользователя
GROUP BY u.id_пользователя, u.имя;

CREATE VIEW v_cases AS
SELECT c.id_жалобы, l.id_объявления, l.заголовок,
       c.причина, c.отправитель, l.пользователь AS продавец
FROM complaint c JOIN listing l ON l.id_объявления = c.объявление
WHERE c.статус = 'открыта';
-- Только для пустых таблиц, созданных скриптом 01.

SET LOCAL search_path = ads, pg_catalog;
SET LOCAL TIME ZONE 'Europe/Moscow';

INSERT INTO city (название, регион) VALUES
  ('Москва',NULL), ('Казань','Татарстан'), ('Тула','Тульская область'),
  ('Тверь','Тверская область'), ('Сочи','Краснодарский край'),
  ('Омск','Омская область'), ('Калуга','Калужская область'),
  ('Самара','Самарская область'), ('Пермь','Пермский край'),
  ('Уфа','Башкортостан');

INSERT INTO category (название) VALUES
  ('Электроника'), ('Дом'), ('Спорт'), ('Недвижимость'), ('Хобби');
INSERT INTO category (название, родительская_категория) VALUES
  ('Телефоны',1), ('Ноутбуки',1), ('Мебель',2),
  ('Велосипеды',3), ('Книги',5);

-- Вместо реальных паролей используются учебные заглушки.
INSERT INTO app_user (имя, email, пароль_хеш, телефон, статус,
                      дата_регистрации)
SELECT имя, 'u'||n||'@example.org', 'demo_hash_'||n,
       CASE WHEN n <= 8 THEN '+7000000000'||n END,
       CASE n WHEN 11 THEN 'заблокирован'
              WHEN 12 THEN 'не подтверждён' ELSE 'активен' END,
       CURRENT_DATE - 100 - n
FROM unnest(ARRAY['Анна','Иван','Вера','Павел','Олег','Юлия',
  'Марк','Елена','Илья','Дарья','Роман','Алиса'])
  WITH ORDINALITY AS t(имя, номер)
CROSS JOIN LATERAL (SELECT номер::int AS n) s
ORDER BY n;

-- Новые объявления создаются со статусом по умолчанию.
INSERT INTO listing
  (заголовок, описание, цена, пользователь, категория, город) VALUES
  ('Смартфон 128 ГБ','В комплекте чехол',18000,1,6,1),
  ('Смартфон 64 ГБ','Новый аккумулятор',12500,2,6,1),
  ('Смартфон 256 ГБ','Есть гарантия',26000,3,6,1),
  ('Стол письменный','Дуб, длина 120 см',4500,1,8,2),
  ('Отдам учебники','Комплект по алгебре',0,4,10,1),
  ('Велосипед','Колёса 26 дюймов',9000,5,9,3),
  ('Ноутбук 14 дюймов','Память 16 ГБ',35999.90,6,7,2),
  ('Квартира у парка','Одна комната',5300000,7,4,3),
  ('Стул офисный','Регулируется высота',2700,8,8,1),
  ('Телефон кнопочный','Зарядка в комплекте',700,2,6,1),
  ('Книжный шкаф','Пять полок',3200,4,8,4),
  ('Планшет','Экран 10 дюймов',14000,11,1,1),
  ('Сборник рассказов','Твёрдая обложка',350,3,10,2),
  ('Ноутбук для учёбы','SSD 512 ГБ',30000,6,7,1),
  ('Смартфон с NFC','Две SIM-карты',9900,7,6,2),
  ('Велосипед детский','Рост 110 см',2500,1,9,1);

-- Решение модератора. Строки 9 и 11 остаются в очереди.
SELECT id_объявления, статус FROM listing
WHERE id_объявления NOT IN (9,11) ORDER BY 1;
UPDATE listing SET статус = CASE
    WHEN id_объявления = 12 THEN 'заблокировано'
    WHEN id_объявления IN (13,16) THEN 'снято с публикации'
    ELSE 'активно' END,
  дата_публикации = CURRENT_DATE - CASE id_объявления
    WHEN 10 THEN 30 WHEN 13 THEN 41 WHEN 16 THEN 33
    WHEN 8 THEN 29 WHEN 12 THEN NULL ELSE id_объявления::int END
WHERE статус = 'на модерации' AND id_объявления NOT IN (9,11);

INSERT INTO photo (url_файла, объявление)
SELECT 'https://example.org/img/'||ad||'/'||i||'.jpg', ad
FROM (VALUES (1,2),(2,1),(3,1),(4,1),(6,10),(7,1),(8,1),
             (14,1),(15,1)) AS v(ad, qty)
CROSS JOIN LATERAL generate_series(1, qty) AS g(i)
ORDER BY ad,i;

INSERT INTO review (оценка, автор, получатель, объявление, текст)
VALUES
  (5,4,1,1,'Телефон как в описании'), (4,5,1,4,'Стол забрал сам'),
  (5,8,1,16,NULL), (3,1,2,2,'Пришлось подождать'),
  (1,6,2,10,'Нет зарядки'), (4,7,3,3,NULL),
  (5,9,3,13,'Книга в хорошем состоянии'), (5,10,4,5,'Спасибо!'),
  (4,2,5,6,'Всё работает'), (5,3,6,7,'Быстрая отправка'),
  (5,4,6,14,NULL), (4,1,7,15,'Проверил при встрече');

INSERT INTO message (текст, отправитель, получатель, объявление,
                     дата_отправки)
SELECT текст, от, кому, лот, (CURRENT_DATE - 1) + время
FROM (VALUES
  ('Телефон в продаже?',4,1,1,TIME '10:00'),
  ('Да, можно посмотреть.',1,4,1,TIME '10:03'),
  ('Подойду к 18 часам.',4,1,1,TIME '10:05'),
  ('Есть доставка?',9,1,1,TIME '10:06'),
  ('Только самовывоз.',1,9,1,TIME '10:07'),
  ('Есть торг?',1,2,2,TIME '11:00'),
  ('Цена окончательная.',2,1,2,TIME '11:10'),
  ('Какой размер рамы?',2,5,6,TIME '12:00'),
  ('Рама M.',5,2,6,TIME '12:10'),
  ('Заберу сегодня.',10,4,5,TIME '13:00'),
  ('Покажете вечером?',3,6,7,TIME '14:00'),
  ('Да, после семи.',6,3,7,TIME '14:01')
) AS m(текст, от, кому, лот, время) ORDER BY время;

INSERT INTO complaint (причина, отправитель, объявление, статус)
VALUES
  ('Нет зарядки',6,10,'открыта'), ('Дубликат',3,12,'закрыта'),
  ('Неверная цена',4,3,'открыта'), ('Спам',5,12,'закрыта'),
  ('Другой город',2,4,'закрыта'), ('Неверная площадь',9,8,'открыта'),
  ('Чужое фото',10,6,'закрыта'), ('Спам',8,12,'закрыта'),
  ('Ошибка в описании',3,2,'закрыта'), ('Дубликат',1,12,'закрыта');
COMMIT;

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
