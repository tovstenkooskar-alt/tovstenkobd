# Базы данных · Платформа объявлений

Учебный проект [@tovstenkooskar-alt](https://github.com/tovstenkooskar-alt) по дисциплине «Базы данных». СУБД — PostgreSQL 18, работа с запросами — pgAdmin 4.

[О проекте](DATABASE/README.md) · [Видеодемонстрация](DATABASE/VIDEO-DATABASE/database-ads.mp4) · [Запуск базы](DATABASE/SQL/00_start.sql) · [Запросы для проверки](DATABASE/SQL/demo.sql)

## Что делает платформа

Продавец публикует объявление с фотографиями, ценой и городом. Покупатель находит товар в каталоге и пишет продавцу. Платформа хранит переписку по каждому объявлению, рассчитывает рейтинг продавцов по отзывам и собирает жалобы для модератора.

В учебной базе **8 таблиц, 13 внешних ключей и 101 запись**. Например, из 16 объявлений в день загрузки покупатели видят 10. У остальных истёк срок публикации или статус мешает показу. Правила отбора заданы в представлении [`v_catalog`](DATABASE/SQL/02_logic.sql).

## Этапы проекта

| Этап | Что входит в отчёт | Скачать |
| --- | --- | --- |
| [1. Сбор и анализ требований](DATABASE/STAGES/stages-md/stage-01.md) | Роли, операции, бизнес-правила и оценка нагрузки | [Word](DATABASE/STAGES/stages-docx/Этап_1_Платформа_объявлений.docx) |
| [2. Концептуальное проектирование](DATABASE/STAGES/stages-md/stage-02.md) | Сущности и связи на ER-диаграмме Чена | [Word](DATABASE/STAGES/stages-docx/Этап_2_Платформа_объявлений.docx) |
| [3. Логическое проектирование](DATABASE/STAGES/stages-md/stage-03.md) | Нормализация до 3НФ, ключи и диаграмма Crow’s Foot | [Word](DATABASE/STAGES/stages-docx/Этап_3_Платформа_объявлений.docx) |
| [4. Физическое проектирование](DATABASE/STAGES/stages-md/stage-04.md) | Типы данных, создание таблиц, ограничения и индексы | [Word](DATABASE/STAGES/stages-docx/Этап_4_Платформа_объявлений.docx) |
| [5. Реализация и проверка](DATABASE/STAGES/stages-md/stage-05.md) | Загрузка данных, 12 запросов и 18 проверок целостности | [Word](DATABASE/STAGES/stages-docx/Этап_5_Платформа_объявлений.docx) |

## Демонстрация в pgAdmin

[Скачать запись в MP4, 1 мин 39 с](https://github.com/tovstenkooskar-alt/tovstenkobd/raw/refs/heads/main/DATABASE/VIDEO-DATABASE/database-ads.mp4)

## Домашние задания

1. [Проверка данных о студентах](HOMEWORK/homework_01.md)
2. [Основы баз данных](HOMEWORK/homework_02.md)
3. [Изменение записи по первичному ключу](HOMEWORK/homework_03.md)
4. [СУБД и связи между таблицами](HOMEWORK/homework_04.md)
5. [База данных библиотеки](HOMEWORK/homework_05.md)
