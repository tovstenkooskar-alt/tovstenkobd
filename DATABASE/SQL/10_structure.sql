SELECT c.relname AS таблица,
count(*) FILTER(WHERE contype='p') AS pk,
count(*) FILTER(WHERE contype='f') AS fk,
count(*) FILTER(WHERE contype='u') AS uq,
count(*) FILTER(WHERE contype='c') AS ck,
(SELECT count(*) FROM pg_index i WHERE i.indrelid=c.oid AND NOT i.indisunique) AS индексы
FROM pg_class c JOIN pg_constraint x ON x.conrelid=c.oid
WHERE c.relnamespace='ads'::regnamespace AND c.relkind='r'
GROUP BY c.oid, c.relname ORDER BY c.relname;
