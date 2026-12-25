-- Случайные демо-данные, чтобы запросы можно было запустить.
-- Исходные данные курса не публикуются.
SELECT setseed(0.42);
DROP TABLE IF EXISTS sales, bonuscheques;
CREATE TABLE sales (dr_apt int, dr_nchk int, dr_dat date, dr_ndrugs text,
                    dr_kol numeric, dr_croz numeric, dr_czak numeric, dr_sdisc numeric);
INSERT INTO sales
SELECT 1 + (c % 3), c, DATE '2022-01-01' + (c % 120), 'Товар ' || lpad(p::text, 2, '0'),
       CASE WHEN p <= 5 THEN 5 ELSE 1 + floor(random() * 6) END,
       50 + p * 20, 30 + p * 14, 0
FROM generate_series(1, 2400) c CROSS JOIN generate_series(1, 30) p
WHERE random() + 0 * c < 1.0 / sqrt(p) - 0.12;

CREATE TABLE bonuscheques (card text, datetime timestamp, doc_id int, summ_with_disc numeric);
INSERT INTO bonuscheques
SELECT lpad((1 + floor(600 * power(random(), 2)))::text, 13, '2'),
       TIMESTAMP '2022-06-30' - random() * INTERVAL '330 days', g, 100 + floor(random() * 1500)
FROM generate_series(1, 2500) g;
