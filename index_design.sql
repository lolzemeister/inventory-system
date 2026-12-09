SHOW INDEX FROM sale;


EXPLAIN
SELECT sale_id, sale_date, total_amount
FROM sale
WHERE sale_date >= '2026-10-01 00:00:00'
  AND sale_date <  '2026-11-01 00:00:00';


START TRANSACTION;


INSERT INTO sale (sale_id, sale_date, total_amount)
VALUES (20001, '2026-12-08 12:00:00', 10.00);


SELECT sale_id, sale_date, total_amount
FROM sale
WHERE sale_id = 20001;


ROLLBACK;


SELECT sale_id, sale_date, total_amount
FROM sale
WHERE sale_id = 20001;