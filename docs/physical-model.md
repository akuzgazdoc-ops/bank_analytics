# Физическая модель базы данных

## Таблица clients (Клиенты)
| Колонка | Тип | Ограничения | Описание |
|---------|-----|-------------|----------|
| client_id | SERIAL | PRIMARY KEY | Уникальный идентификатор |
| full_name | VARCHAR(150) | NOT NULL | Полное имя |
| birth_date | DATE | NOT NULL | Дата рождения |
| gender | CHAR(1) | CHECK (gender IN ('M','F')) | Пол |
| registration_date | DATE | NOT NULL DEFAULT CURRENT_DATE | Дата регистрации |
| email | VARCHAR(100) | UNIQUE | Email |
| phone | VARCHAR(20) | UNIQUE | Телефон |
| current_segment | VARCHAR(20) | DEFAULT 'Mass' CHECK (...)| Текущий сегмент |

## Таблица cards (Карты)
| Колонка | Тип | Ограничения | Описание |
|---------|-----|-------------|----------|
| card_id | SERIAL | PRIMARY KEY | ID карты |
| client_id | INTEGER | FOREIGN KEY (clients) | Владелец |
| card_number | VARCHAR(19) | UNIQUE NOT NULL | Номер карты (маскированный) |
| card_type | VARCHAR(10) | CHECK (Debit/Credit) | Тип карты |
| status | VARCHAR(10) | DEFAULT 'Active' CHECK | Статус |
| issue_date | DATE | NOT NULL | Дата выпуска |
| expiration_date | DATE | NOT NULL, > issue_date | Срок действия |

## Таблица categories (Категории)
| Колонка | Тип | Ограничения | Описание |
|---------|-----|-------------|----------|
| category_id | SERIAL | PRIMARY KEY | ID категории |
| mcc_code | VARCHAR(10) | UNIQUE NOT NULL | MCC-код |
| category_name | VARCHAR(100) | NOT NULL | Название категории |
| group_name | VARCHAR(50) | NOT NULL | Группа (Питание, Транспорт и т.д.) |

## Таблица merchants (Торговые точки)
| Колонка | Тип | Ограничения | Описание |
|---------|-----|-------------|----------|
| merchant_id | SERIAL | PRIMARY KEY | ID мерчанта |
| merchant_name | VARCHAR(200) | NOT NULL | Название |
| city | VARCHAR(100) | - | Город |
| address | VARCHAR(200) | - | Адрес |
| category_id | INTEGER | FOREIGN KEY (categories) | Категория |

## Таблица transactions (Транзакции)
| Колонка | Тип | Ограничения | Описание |
|---------|-----|-------------|----------|
| transaction_id | SERIAL | PRIMARY KEY | ID транзакции |
| card_id | INTEGER | FOREIGN KEY (cards) | Карта |
| merchant_id | INTEGER | FOREIGN KEY (merchants) | Мерчант |
| amount | DECIMAL(12,2) | NOT NULL >0 | Сумма |
| currency | CHAR(3) | DEFAULT 'RUB' | Валюта |
| transaction_date | TIMESTAMP | NOT NULL DEFAULT NOW() | Дата/время |
| description | VARCHAR(255) | - | Описание |

## Таблица cashback_rates (История ставок кэшбэка, SCD2)
| Колонка | Тип | Ограничения | Описание |
|---------|-----|-------------|----------|
| rate_id | SERIAL | PRIMARY KEY | ID записи |
| category_id | INTEGER | FOREIGN KEY (categories) | Категория |
| rate_percent | DECIMAL(5,2) | CHECK (0-100) | Ставка в % |
| start_date | DATE | NOT NULL | Начало действия |
| end_date | DATE | NULL | Окончание (NULL=текущая) |
| is_current | BOOLEAN | DEFAULT TRUE | Флаг текущей записи |

## Таблица client_segments_history (История сегментов клиентов)
| Колонка | Тип | Ограничения | Описание |
|---------|-----|-------------|----------|
| history_id | SERIAL | PRIMARY KEY | ID записи |
| client_id | INTEGER | FOREIGN KEY (clients) | Клиент |
| segment | VARCHAR(20) | CHECK (Mass/Premium/VIP) | Сегмент |
| changed_at | DATE | NOT NULL DEFAULT NOW() | Дата изменения |
| reason | VARCHAR(100) | - | Причина изменения |