-- Представление: клиентская аналитика
CREATE OR REPLACE VIEW client_dashboard AS
WITH client_agg AS (
    SELECT
        c.client_id,
        c.full_name,
        c.current_segment,
        COUNT(t.transaction_id) AS transaction_count,
        SUM(t.amount) AS total_spent,
        AVG(t.amount) AS avg_transaction
    FROM clients c
    JOIN cards ca ON c.client_id = ca.client_id
    JOIN transactions t ON ca.card_id = t.card_id
    GROUP BY c.client_id, c.full_name, c.current_segment
)
SELECT
    client_id,
    full_name,
    current_segment,
    transaction_count,
    total_spent,
    ROUND(avg_transaction::numeric, 2) AS avg_transaction,
    RANK() OVER (ORDER BY total_spent DESC) AS rank_by_spent
FROM client_agg
ORDER BY rank_by_spent;