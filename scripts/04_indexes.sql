-- Индексы для ускорения JOIN и фильтрации
CREATE INDEX idx_transactions_card_id ON transactions(card_id);
CREATE INDEX idx_transactions_date ON transactions(transaction_date);
CREATE INDEX idx_transactions_merchant_id ON transactions(merchant_id);
CREATE INDEX idx_cards_client_id ON cards(client_id);
CREATE INDEX idx_cards_client_date ON cards(client_id, issue_date);