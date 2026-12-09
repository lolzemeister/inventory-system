-- insertion



-- receive 10 more Ice Cream Sandwiches
INSERT INTO stock_receipt (stock_receipt_id, receipt_date, supplier_id, total_cost)
VALUES (16, '2026-09-29 08:00:00', 3, 29.90);

INSERT INTO stock_receipt_item (stock_receipt_item_id, stock_receipt_id, product_id, quantity, unit_cost)
VALUES (41, 16, 12, 10, 2.99);


-- -- remove product without stock or sales
-- DELETE FROM product
-- WHERE product_id = 20;