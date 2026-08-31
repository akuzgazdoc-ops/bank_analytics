-- Процедура обновления ставки кэшбэка (SCD2)
CREATE OR REPLACE PROCEDURE update_cashback_rate(
    p_category_id INTEGER,
    p_new_rate DECIMAL(5,2),
    p_start_date DATE DEFAULT CURRENT_DATE
)
LANGUAGE plpgsql AS $$
DECLARE
    v_old_end_date DATE;
BEGIN
    -- Завершаем текущую активную ставку
    UPDATE cashback_rates
    SET end_date = p_start_date - INTERVAL '1 day',
        is_current = FALSE
    WHERE category_id = p_category_id
      AND is_current = TRUE;

    -- Вставляем новую запись
    INSERT INTO cashback_rates (category_id, rate_percent, start_date, end_date, is_current)
    VALUES (p_category_id, p_new_rate, p_start_date, NULL, TRUE);
END;
$$;