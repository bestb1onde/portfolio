-- В Metabase на месте этого условия стоит фильтр {{date_range}}
WITH rfm_base AS (
    SELECT
        card,
        ((SELECT MAX(datetime) FROM bonuscheques WHERE LENGTH(card)=13)::date 
         - MAX(datetime)::date) AS recency_days,
        COUNT(DISTINCT doc_id) AS frequency,
        SUM(summ_with_disc) AS monetary
    FROM bonuscheques
    WHERE LENGTH(card) = 13
      AND TRUE
    GROUP BY card
),
scored AS (
    SELECT card, recency_days, frequency, monetary,
        CASE WHEN recency_days <= 48 THEN 3
             WHEN recency_days <= 143 THEN 2 ELSE 1 END AS r,
        CASE WHEN frequency >= 4 THEN 3
             WHEN frequency >= 2 THEN 2 ELSE 1 END AS f,
        CASE WHEN monetary > 2393 THEN 3
             WHEN monetary > 920 THEN 2 ELSE 1 END AS m
    FROM rfm_base
),
grouped AS (
    SELECT *,
        CASE
            WHEN r=3 AND f=3 AND m=3 THEN '1. Чемпионы'
            WHEN r=3 AND f>=2 AND m>=2 THEN '2. Лояльные'
            WHEN r=3 AND (f=1 OR m=1) THEN '3. Новички'
            WHEN r=2 AND f>=2 THEN '4. Потенциальные лояльные'
            WHEN r=2 AND f=1 THEN '5. На грани риска'
            WHEN r=1 AND (f>=2 OR m>=2) THEN '6. Спящие крупные'
            WHEN r=1 AND f=1 AND m=1 THEN '7. Потерянные'
        END AS marketing_group
    FROM scored
)
SELECT
    marketing_group       AS "Группа",
    COUNT(*)              AS "Клиентов",
    SUM(monetary)::int    AS "Выручка, ₽",
    ROUND(AVG(monetary))::int AS "Средний LTV, ₽",
    ROUND(AVG(frequency), 1)  AS "Средняя частота",
    ROUND(AVG(recency_days))::int AS "Средний Recency"
FROM grouped
WHERE marketing_group IS NOT NULL
GROUP BY marketing_group
ORDER BY marketing_group;
