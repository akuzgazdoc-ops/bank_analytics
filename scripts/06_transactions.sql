-- Таблица для хранения начислений кэшбэка (если ещё не создана)
CREATE TABLE IF NOT EXISTS cashback_earned (
    earn_id SERIAL PRIMARY KEY,
    client_id INTEGER REFERENCES clients(client_id),
    amount DECIMAL(12,2),
    earned_date DATE DEFAULT CURRENT_DATE
);

-- Транзакция: начисление кэшбэка клиенту с ID = 1 за последние 30 дней
BEGIN;

INSERT INTO cashback_earned (client_id, amount)
SELECT
    ca.client_id,
    SUM(t.amount) * 0.01 AS cashback_amount
FROM transactions t
JOIN cards ca ON t.card_id = ca.card_id
WHERE ca.client_id = 1
  AND t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY ca.client_id;

SELECT 'Начислено кэшбэка клиенту 1 за последние 30 дней' AS message;

COMMIT;