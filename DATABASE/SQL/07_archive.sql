-- Б6. Для ежедневного задания. Сначала демонстрация с откатом.
-- Для сохранения изменений замените последнее слово ROLLBACK на COMMIT.
BEGIN;
SET LOCAL search_path = ads, pg_catalog;
SELECT id_объявления, заголовок, дата_публикации FROM listing
WHERE статус = 'активно' AND дата_публикации <= CURRENT_DATE - 30
FOR UPDATE;
UPDATE listing SET статус = 'снято с публикации'
WHERE статус = 'активно' AND дата_публикации <= CURRENT_DATE - 30
RETURNING id_объявления, статус;
ROLLBACK;
