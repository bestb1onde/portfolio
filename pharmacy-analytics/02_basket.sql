WITH unique_items AS (
    SELECT DISTINCT
        dr_apt,
        dr_nchk,
        dr_dat,
        dr_ndrugs
    FROM sales
)
SELECT
    a.dr_ndrugs AS product1,
    b.dr_ndrugs AS product2,
    COUNT(*) AS cnt
FROM unique_items a
JOIN unique_items b
    ON a.dr_apt = b.dr_apt
    AND a.dr_nchk = b.dr_nchk
    AND a.dr_dat = b.dr_dat
    AND a.dr_ndrugs < b.dr_ndrugs
GROUP BY a.dr_ndrugs, b.dr_ndrugs
ORDER BY cnt DESC;
