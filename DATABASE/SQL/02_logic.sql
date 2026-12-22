-- Этап 5. Правила публикации и отчёты.
BEGIN;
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
COMMIT;
