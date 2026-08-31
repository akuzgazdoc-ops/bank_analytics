-- ============================================================
-- Запрос №1: 5 последних транзакций
-- ============================================================
SELECT
    c.full_name AS Клиент,
    m.merchant_name AS Магазин,
    t.amount AS Сумма,
    t.transaction_date AS Дата
FROM transactions t
INNER JOIN cards ca ON t.card_id = ca.card_id
INNER JOIN clients c ON ca.client_id = c.client_id
INNER JOIN merchants m ON t.merchant_id = m.merchant_id
ORDER BY t.transaction_date DESC
LIMIT 5;

-- ============================================================
-- Запрос №2: Категории с суммой трат > 5000
-- ============================================================
SELECT
    cat.category_name AS Категория,
    SUM(t.amount) AS Общая_сумма
FROM transactions t
JOIN merchants m ON t.merchant_id = m.merchant_id
JOIN categories cat ON m.category_id = cat.category_id
GROUP BY cat.category_name
HAVING SUM(t.amount) > 5000
ORDER BY Общая_сумма DESC;

-- ============================================================
-- Запрос №3: Клиенты, их карты и сумма трат
-- ============================================================
SELECT
    c.client_id,
    c.full_name,
    COUNT(DISTINCT ca.card_id) AS Количество_карт,
    COALESCE(SUM(t.amount), 0) AS Общая_сумма_трат
FROM clients c
LEFT JOIN cards ca ON c.client_id = ca.client_id
LEFT JOIN transactions t ON ca.card_id = t.card_id
GROUP BY c.client_id, c.full_name
ORDER BY Общая_сумма_трат DESC NULLS LAST;

-- ============================================================
-- Запрос №4: Клиенты с транзакциями в ресторанах и их общие траты
-- ============================================================
SELECT
    c.full_name,
    (SELECT SUM(t2.amount)
     FROM transactions t2
     JOIN cards ca2 ON t2.card_id = ca2.card_id
     WHERE ca2.client_id = c.client_id) AS Общие_траты
FROM clients c
WHERE c.client_id IN (
    SELECT DISTINCT ca.client_id
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
    JOIN merchants m ON t.merchant_id = m.merchant_id
    WHERE m.category_id = 2
)
ORDER BY Общие_траты DESC;

-- ============================================================
-- Запрос №5: Топ-3 клиента по сумме трат в каждой категории
-- ============================================================
WITH client_category_spend AS (
    SELECT
        c.client_id,
        c.full_name,
        cat.category_name,
        SUM(t.amount) AS total_spent,
        RANK() OVER (PARTITION BY cat.category_id ORDER BY SUM(t.amount) DESC) AS rank
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
    JOIN clients c ON ca.client_id = c.client_id
    JOIN merchants m ON t.merchant_id = m.merchant_id
    JOIN categories cat ON m.category_id = cat.category_id
    GROUP BY c.client_id, c.full_name, cat.category_id, cat.category_name
)
SELECT
    client_id,
    full_name,
    category_name,
    total_spent,
    rank
FROM client_category_spend
WHERE rank <= 3
ORDER BY category_name, rank;

-- ============================================================
-- Запрос №6: Ежедневные суммы и скользящее среднее за 3 дня
-- ============================================================
WITH daily_sums AS (
    SELECT
        DATE(transaction_date) AS day,
        SUM(amount) AS daily_amount
    FROM transactions
    GROUP BY DATE(transaction_date)
)
SELECT
    day,
    daily_amount,
    AVG(daily_amount) OVER (ORDER BY day ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS moving_avg_3days
FROM daily_sums
ORDER BY day;

-- ============================================================
-- Запрос №7: Клиенты с транзакцией выше средней
-- ============================================================
SELECT
    c.client_id,
    c.full_name,
    c.current_segment
FROM clients c
WHERE EXISTS (
    SELECT 1
    FROM cards ca
    JOIN transactions t ON ca.card_id = t.card_id
    WHERE ca.client_id = c.client_id
      AND t.amount > (SELECT AVG(amount) FROM transactions)
)
ORDER BY c.client_id;

-- ============================================================
-- Запрос №8: Клиенты Mass/Premium, чьи траты больше, чем у какого-либо VIP
-- ============================================================
WITH client_total AS (
    SELECT
        ca.client_id,
        SUM(t.amount) AS total_spent
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
    GROUP BY ca.client_id
)
SELECT
    c.client_id,
    c.full_name,
    c.current_segment,
    ct.total_spent
FROM clients c
JOIN client_total ct ON c.client_id = ct.client_id
WHERE c.current_segment IN ('Mass', 'Premium')
  AND ct.total_spent > ANY (
      SELECT SUM(t.amount)
      FROM transactions t
      JOIN cards ca ON t.card_id = ca.card_id
      JOIN clients c2 ON ca.client_id = c2.client_id
      WHERE c2.current_segment = 'VIP'
      GROUP BY c2.client_id
  )
ORDER BY ct.total_spent DESC;

-- ============================================================
-- Запрос №9: Пары клиентов, которые были в одном мерчанте в один день
-- ============================================================
SELECT
    c1.full_name AS Клиент1,
    c2.full_name AS Клиент2,
    m.merchant_name AS Магазин,
    DATE(t1.transaction_date) AS Дата
FROM transactions t1
JOIN cards ca1 ON t1.card_id = ca1.card_id
JOIN clients c1 ON ca1.client_id = c1.client_id
JOIN transactions t2 ON t1.merchant_id = t2.merchant_id
                    AND DATE(t1.transaction_date) = DATE(t2.transaction_date)
                    AND t1.transaction_id < t2.transaction_id
JOIN cards ca2 ON t2.card_id = ca2.card_id
JOIN clients c2 ON ca2.client_id = c2.client_id
JOIN merchants m ON t1.merchant_id = m.merchant_id
WHERE c1.client_id < c2.client_id
ORDER BY Дата, Магазин
LIMIT 20;

-- ============================================================
-- Запрос №10: Предыдущая транзакция клиента и разница
-- ============================================================
WITH client_transactions AS (
    SELECT
        c.client_id,
        c.full_name,
        t.transaction_id,
        t.amount,
        t.transaction_date,
        LAG(t.amount) OVER (PARTITION BY c.client_id ORDER BY t.transaction_date) AS prev_amount
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
    JOIN clients c ON ca.client_id = c.client_id
)
SELECT
    client_id,
    full_name,
    transaction_date,
    amount,
    prev_amount,
    COALESCE(amount - prev_amount, 0) AS difference
FROM client_transactions
ORDER BY client_id, transaction_date
LIMIT 30;

-- ============================================================
-- Запрос №11: Доля транзакции в общих тратах клиента
-- ============================================================
WITH client_total AS (
    SELECT
        ca.client_id,
        SUM(t.amount) AS total_spent
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
    GROUP BY ca.client_id
)
SELECT
    c.client_id,
    c.full_name,
    t.transaction_id,
    t.amount,
    ct.total_spent,
    ROUND(100.0 * t.amount / NULLIF(ct.total_spent, 0), 2) AS share_percent
FROM transactions t
JOIN cards ca ON t.card_id = ca.card_id
JOIN clients c ON ca.client_id = c.client_id
JOIN client_total ct ON c.client_id = ct.client_id
ORDER BY c.client_id, t.transaction_date
LIMIT 30;

-- ============================================================
-- Запрос №12: Рекурсивный запрос - кумулятивная сумма по клиенту
-- ============================================================
WITH RECURSIVE cumul AS (
    SELECT
        ca.client_id,
        t.transaction_id,
        t.amount,
        t.transaction_date,
        t.amount::numeric(12,2) AS cum_sum
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
    WHERE t.transaction_date = (
        SELECT MIN(t2.transaction_date)
        FROM transactions t2
        JOIN cards ca2 ON t2.card_id = ca2.card_id
        WHERE ca2.client_id = ca.client_id
    )
    UNION ALL
    SELECT
        ca.client_id,
        t.transaction_id,
        t.amount,
        t.transaction_date,
        (c.cum_sum + t.amount)::numeric(12,2)
    FROM cumul c
    JOIN cards ca ON c.client_id = ca.client_id
    JOIN transactions t ON ca.card_id = t.card_id
    WHERE t.transaction_date = (
        SELECT MIN(t2.transaction_date)
        FROM transactions t2
        JOIN cards ca2 ON t2.card_id = ca2.card_id
        WHERE ca2.client_id = c.client_id
          AND t2.transaction_date > c.transaction_date
    )
)
SELECT
    client_id,
    transaction_date,
    amount,
    cum_sum AS cumulative_sum
FROM cumul
ORDER BY client_id, transaction_date
LIMIT 40;

-- ============================================================
-- Запрос №13: FULL JOIN клиентов с картами и с транзакциями
-- ============================================================
WITH clients_with_cards AS (
    SELECT DISTINCT client_id FROM cards
),
clients_with_transactions AS (
    SELECT DISTINCT ca.client_id
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
)
SELECT
    COALESCE(cc.client_id, ct.client_id) AS client_id,
    c.full_name,
    CASE WHEN cc.client_id IS NOT NULL THEN 'Есть карта' ELSE 'Нет карты' END AS has_card,
    CASE WHEN ct.client_id IS NOT NULL THEN 'Есть транзакции' ELSE 'Нет транзакций' END AS has_transactions
FROM clients_with_cards cc
FULL JOIN clients_with_transactions ct ON cc.client_id = ct.client_id
JOIN clients c ON COALESCE(cc.client_id, ct.client_id) = c.client_id
ORDER BY client_id;

-- ============================================================
-- Запрос №14: Клиенты, чьи траты больше всех Mass-клиентов
-- ============================================================
WITH client_total AS (
    SELECT
        ca.client_id,
        SUM(t.amount) AS total_spent
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
    GROUP BY ca.client_id
)
SELECT
    c.client_id,
    c.full_name,
    c.current_segment,
    ct.total_spent
FROM clients c
JOIN client_total ct ON c.client_id = ct.client_id
WHERE ct.total_spent > ALL (
    SELECT SUM(t.amount)
    FROM transactions t
    JOIN cards ca ON t.card_id = ca.card_id
    JOIN clients c2 ON ca.client_id = c2.client_id
    WHERE c2.current_segment = 'Mass'
    GROUP BY c2.client_id
)
ORDER BY ct.total_spent DESC;

-- ============================================================
-- Запрос №15: Профиль клиента с несколькими оконными функциями
-- ============================================================
WITH client_stats AS (
    SELECT
        c.client_id,
        c.full_name,
        c.current_segment,
        COUNT(DISTINCT t.transaction_id) AS transaction_count,
        SUM(t.amount) AS total_spent,
        AVG(t.amount) AS avg_transaction_amount
    FROM clients c
    JOIN cards ca ON c.client_id = ca.client_id
    JOIN transactions t ON ca.card_id = t.card_id
    GROUP BY c.client_id, c.full_name, c.current_segment
)
SELECT
    client_id,
    full_name,
    current_segment,
    total_spent,
    transaction_count,
    ROUND(avg_transaction_amount::numeric, 2) AS avg_transaction,
    RANK() OVER (ORDER BY total_spent DESC) AS rank_by_total,
    ROUND( (total_spent - AVG(total_spent) OVER ())::numeric, 2 ) AS deviation_from_avg,
    ROUND( (total_spent / SUM(total_spent) OVER ())::numeric * 100, 2 ) AS share_of_total
FROM client_stats
ORDER BY rank_by_total;