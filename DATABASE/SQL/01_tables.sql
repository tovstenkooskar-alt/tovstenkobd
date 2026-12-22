-- Этап 4. Создание таблиц и индексов в новой схеме.
BEGIN;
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
COMMIT;
