WITH sales_agg AS (
    -- Шаг 1: Агрегация по товарам для ABC
    SELECT
        dr_ndrugs AS product,
        SUM(dr_kol) AS total_quantity,
        SUM(dr_kol * dr_croz - dr_sdisc) AS total_revenue,
        SUM(dr_kol * (dr_croz - dr_czak) - dr_sdisc) AS total_profit
    FROM sales
    GROUP BY dr_ndrugs
),
ranked AS (
    -- Шаг 2: Ранжирование для ABC (кумулятивные суммы)
    SELECT
        product,
        total_quantity,
        total_revenue,
        total_profit,
        SUM(total_quantity) OVER () AS sum_quantity,
        SUM(total_quantity) OVER (ORDER BY total_quantity DESC) AS cum_quantity,
        SUM(total_revenue) OVER () AS sum_revenue,
        SUM(total_revenue) OVER (ORDER BY total_revenue DESC) AS cum_revenue,
        SUM(total_profit) OVER () AS sum_profit,
        SUM(total_profit) OVER (ORDER BY total_profit DESC) AS cum_profit
    FROM sales_agg
),
abc_result AS (
    -- Шаг 3: Присвоение ABC-категорий
    SELECT
        product,
        CASE
            WHEN cum_quantity <= 0.8 * sum_quantity THEN 'A'
            WHEN cum_quantity <= 0.95 * sum_quantity THEN 'B'
            ELSE 'C'
        END AS amount_abc,
        CASE
            WHEN cum_profit <= 0.8 * sum_profit THEN 'A'
            WHEN cum_profit <= 0.95 * sum_profit THEN 'B'
            ELSE 'C'
        END AS profit_abc,
        CASE
            WHEN cum_revenue <= 0.8 * sum_revenue THEN 'A'
            WHEN cum_revenue <= 0.95 * sum_revenue THEN 'B'
            ELSE 'C'
        END AS revenue_abc
    FROM ranked
),
weekly_sales AS (
    -- Шаг 4: Недельные продажи.
    -- Неделя считается от 1-го дня года: дни 1-7 = неделя 1, 8-14 = неделя 2 и т.д.
    SELECT
        dr_ndrugs AS product,
        EXTRACT(YEAR FROM dr_dat) AS year,
        FLOOR((EXTRACT(DOY FROM dr_dat) - 1) / 7) + 1 AS week_number,
        SUM(dr_kol) AS weekly_quantity
    FROM sales
    GROUP BY
        dr_ndrugs,
        EXTRACT(YEAR FROM dr_dat),
        FLOOR((EXTRACT(DOY FROM dr_dat) - 1) / 7) + 1
),
xyz_stats AS (
    -- Шаг 5: Считаем коэффициент вариации по недельным продажам
    SELECT
        product,
        COUNT(*) AS weeks_with_sales,
        CASE
            WHEN AVG(weekly_quantity) = 0 THEN NULL
            ELSE (STDDEV_SAMP(weekly_quantity) / AVG(weekly_quantity)) * 100
        END AS coefficient_of_variation
    FROM weekly_sales
    GROUP BY product
),
xyz_result AS (
    -- Шаг 6: Присвоение XYZ-категорий
    SELECT
        product,
        CASE
            WHEN weeks_with_sales < 4 THEN NULL
            WHEN coefficient_of_variation <= 10 THEN 'X'
            WHEN coefficient_of_variation > 25 THEN 'Z'
            ELSE 'Y'
        END AS xyz_sales
    FROM xyz_stats
)
-- Шаг 7: Объединяем ABC и XYZ
SELECT
    COALESCE(a.product, x.product) AS product,
    a.amount_abc,
    a.profit_abc,
    a.revenue_abc,
    x.xyz_sales
FROM abc_result a
FULL OUTER JOIN xyz_result x ON a.product = x.product
ORDER BY product;
