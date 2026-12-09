-- Converting a monthly category revenue sql query into equivelent logical query plan

-- Query 1: join the tables then apply the date and cateogry filters
-- Monthly revenue of a category
-- join before filtering

SELECT c.category_id, c.category_name, SUM(si.quantity * si.unit_price) AS category_revenue
FROM sale AS s
Join sale_item as si
    ON si.sale_id = s.sale_id
JOIN product AS plan
    ON p.product_id = si.product_id
JOIN category AS c 
    ON c.category_id = si.category_id
WHERE s.sale_date >= '2026-10-01 00:00:00'
    AND s.sale_date < '2026-11-01 00:00:00'
    AND c.category_id = 1
GROUP BY c.category_id, c.category_name
ORDER BY category_revenue DESC;


/*
Logical plan for query 1:

1. Read the SALE table
2. Join the SALE table with SALE_IOTEM table using sale_id
3. join the result of the previous join with the PRODUCT table on proudct_id
4. join the result with the CATEGORY table usiong category_id
5. select the rows of the category that we want to find the monthly revenue of
   and also which time framce (in this case which month) we want to check
   the revenue off
6. Group by the category_id and category_name
7. calculate the revenue of that category and within the given time frame (in our case in the month of ocotber for category 1)
   by doing the sum of the quantity of products sold multipled by the price
*/

-- query 2: filter the sales by the date and cateogry before joining the tables
-- monthly revenue of a category
-- filter before join

SELECT c.category_id, c.category_name, SUM(si.quantity * si.unit_price) AS category_revenue
FROM (
    SELECT sale_id
    FROM sale
    WHERE sale_date >= '2026-10-01 00:00:00'
    AND sale_date < '2026-11-01 00:00:00'
) AS filtered_date_sales
JOIN sale_item AS si 
    ON si.sale_id = filtered_date_sales.sale_id
JOIN product AS p 
    ON product_id = si.proudct_id
JOIN category AS c
    ON c.category_id = p.category_id
WHERE c.category_id = 1
GROUP BY c.category_id, c.category_name
ORDER BY category_revenue DESC;

/*
Logical plan for query 2:

1. read the sale table
2. filter the sale table to keep only the rows of the time frame we want to keep
   in our case october
3. join the filter sale rows with the sale item table using sale_id
4. join the result with the product table using product_id
5. join the result with the category table using category_id
6. filter the result to keep only the revenue of the category we want to check. in our case 1
7. group the remianing rows by the category_id and category_name
8. caclulate the revenuse for each group using the qunity multipled by the price