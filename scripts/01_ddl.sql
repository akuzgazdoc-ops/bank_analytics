-- ============================================================
-- 1. Таблица клиентов
-- ============================================================
CREATE TABLE IF NOT EXISTS clients (
    client_id         SERIAL PRIMARY KEY,
    full_name         VARCHAR(150) NOT NULL,
    birth_date        DATE NOT NULL,
    gender            CHAR(1) CHECK (gender IN ('M', 'F')),
    registration_date DATE NOT NULL DEFAULT CURRENT_DATE,
    email             VARCHAR(100) UNIQUE,
    phone             VARCHAR(20) UNIQUE,
    current_segment   VARCHAR(20) DEFAULT 'Mass' CHECK (current_segment IN ('Mass', 'Premium', 'VIP'))
);

-- ============================================================
-- 2. Таблица карт
-- ============================================================
CREATE TABLE IF NOT EXISTS cards (
    card_id         SERIAL PRIMARY KEY,
    client_id       INTEGER NOT NULL REFERENCES clients(client_id) ON DELETE CASCADE,
    card_number     VARCHAR(19) UNIQUE NOT NULL,
    card_type       VARCHAR(10) NOT NULL CHECK (card_type IN ('Debit', 'Credit')),
    status          VARCHAR(10) NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Blocked', 'Expired')),
    issue_date      DATE NOT NULL DEFAULT CURRENT_DATE,
    expiration_date DATE NOT NULL,
    CONSTRAINT chk_expiration CHECK (expiration_date > issue_date)
);

-- ============================================================
-- 3. Таблица категорий
-- ============================================================
CREATE TABLE IF NOT EXISTS categories (
    category_id   SERIAL PRIMARY KEY,
    mcc_code      VARCHAR(10) UNIQUE NOT NULL,
    category_name VARCHAR(100) NOT NULL,
    group_name    VARCHAR(50) NOT NULL
);

-- ============================================================
-- 4. Таблица торговых точек
-- ============================================================
CREATE TABLE IF NOT EXISTS merchants (
    merchant_id   SERIAL PRIMARY KEY,
    merchant_name VARCHAR(200) NOT NULL,
    city          VARCHAR(100),
    address       VARCHAR(200),
    category_id   INTEGER NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT
);

-- ============================================================
-- 5. Таблица транзакций
-- ============================================================
CREATE TABLE IF NOT EXISTS transactions (
    transaction_id   SERIAL PRIMARY KEY,
    card_id          INTEGER NOT NULL REFERENCES cards(card_id) ON DELETE CASCADE,
    merchant_id      INTEGER NOT NULL REFERENCES merchants(merchant_id) ON DELETE RESTRICT,
    amount           DECIMAL(12,2) NOT NULL CHECK (amount > 0),
    currency         CHAR(3) NOT NULL DEFAULT 'RUB',
    transaction_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    description      VARCHAR(255)
);

-- ============================================================
-- 6. Версионная таблица: история ставок кэшбэка (SCD2)
-- ============================================================
CREATE TABLE IF NOT EXISTS cashback_rates (
    rate_id        SERIAL PRIMARY KEY,
    category_id    INTEGER NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    rate_percent   DECIMAL(5,2) NOT NULL CHECK (rate_percent >= 0 AND rate_percent <= 100),
    start_date     DATE NOT NULL,
    end_date       DATE,
    is_current     BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_current CHECK ( (is_current = TRUE AND end_date IS NULL) OR (is_current = FALSE AND end_date IS NOT NULL) )
);

-- ============================================================
-- 7. История сегментов клиентов
-- ============================================================
CREATE TABLE IF NOT EXISTS client_segments_history (
    history_id    SERIAL PRIMARY KEY,
    client_id     INTEGER NOT NULL REFERENCES clients(client_id) ON DELETE CASCADE,
    segment       VARCHAR(20) NOT NULL CHECK (segment IN ('Mass', 'Premium', 'VIP')),
    changed_at    DATE NOT NULL DEFAULT CURRENT_DATE,
    reason        VARCHAR(100)
);