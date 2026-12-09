-- QUERY 1: JOIN BEFORE FILTERING


EXPLAIN ANALYZE
SELECT c.category_id, c.category_name, SUM(si.quantity * si.unit_price) AS category_revenue
FROM sale AS s
JOIN sale_item AS si
    ON si.sale_id = s.sale_id
JOIN product AS p
    ON p.product_id = si.product_id
JOIN category AS c
    ON c.category_id = p.category_id
WHERE s.sale_date >= '2026-10-01 00:00:00'
  AND s.sale_date <  '2026-11-01 00:00:00'
  AND c.category_id = 1
GROUP BY c.category_id, c.category_name
ORDER BY category_revenue DESC;


/*
QUERY 2: FILTER SALES BEFORE JOINING
*/

EXPLAIN ANALYZE
SELECT c.category_id, c.category_name, SUM(si.quantity * si.unit_price) AS category_revenue
FROM (
    SELECT sale_id
    FROM sale
    WHERE sale_date >= '2026-10-01 00:00:00'
      AND sale_date <  '2026-11-01 00:00:00'
) AS filtered_sale
JOIN sale_item AS si
    ON si.sale_id = filtered_sale.sale_id
JOIN product AS p
    ON p.product_id = si.product_id
JOIN category AS c
    ON c.category_id = p.category_id
WHERE c.category_id = 1
GROUP BY c.category_id, c.category_name
ORDER BY category_revenue DESC;