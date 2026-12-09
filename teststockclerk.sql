

USE store;

INSERT INTO stock_receipt (stock_receipt_id, receipt_date, supplier_id, total_cost)
VALUES (21, '2020-09-29 08:00:00', 5, 20.00);
INSERT INTO stock_receipt_item (stock_receipt_item_id, stock_receipt_id, product_id, quantity, unit_cost)
VALUES (40, 21, 17, 4, 5.00);


