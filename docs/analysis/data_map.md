# Карта данных и предметная область

Банк обслуживает счета клиентов в разных районах Чехии. Один клиент может распоряжаться несколькими счетами, а на одном счёте могут действовать несколько держателей. Заёмщиком считаем владельца с признаком OWNER. Распорядитель с признаком DISPONENT может пользоваться счётом, но его присутствие не увеличивает кредитную нагрузку владельца. Карта закрепляется за конкретным правом доступа к счёту. Система хранит движения средств, постоянные поручения и договоры. Оператор проверяет допустимость выдачи, комитет оценивает долговую нагрузку, аналитик изучает группы клиентов, аудитор восстанавливает историю изменений.

Идентификаторы Berka помещаются в integer. Ссылочные реквизиты сторонних банков оставлены текстом для сохранения ведущих нулей. Для денег применяется точный numeric, для календарных дат — date, для времени событий — timestamptz. JSONB позволяет хранить снимки строк разной структуры. PK означает первичный ключ, FK указывает родительскую таблицу. Уникальность указана для одного поля. В financials уникальна пара клиента и года, в account_holder — пара клиента и счёта. Частичный уникальный индекс разрешает максимум одного владельца на счёт.

## Районы обслуживания (district)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| district.asc / A1 | district | district_id | integer | 1 | Да | Да | Открытые · PK |
| district.asc / A2 | district | name | text | Hl.m. Praha | Да | Нет | Открытые |
| district.asc / A3 | district | region | text | Prague | Да | Нет | Открытые |

## Клиенты банка (client)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| client.asc / client_id | client | client_id | integer | 1 | Да | Да | ПДн / внутренние · PK |
| client.asc / district_id | client | district_id | integer | 18 | Да | Нет | ПДн / внутренние · FK → district |

## Банковские счета (account)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| account.asc / account_id | account | account_id | integer | 576 | Да | Да | ПДн / внутренние · PK |
| account.asc / district_id | account | district_id | integer | 55 | Да | Нет | ПДн / внутренние · FK → district |
| account.asc / frequency | account | statement_frequency | text | POPLATEK MESICNE | Да | Нет | ПДн / внутренние |
| account.asc / date | account | opened_on | date | 1993-01-01 | Да | Нет | ПДн / внутренние |

## Права клиентов на счета (account_holder)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| disp.asc / disp_id | account_holder | holder_id | integer | 1 | Да | Да | ПДн / внутренние · PK |
| disp.asc / client_id | account_holder | client_id | integer | 1 | Да | Нет | ПДн / внутренние · FK → client |
| disp.asc / account_id | account_holder | account_id | integer | 1 | Да | Нет | ПДн / внутренние · FK → account |
| disp.asc / type | account_holder | holder_type | text | OWNER | Да | Нет | ПДн / внутренние |

## Кредитные договоры (loan)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| loan.asc / loan_id | loan | loan_id | integer | 5314 | Да | Да | ПДн / внутренние · PK |
| loan.asc / account_id | loan | account_id | integer | 1787 | Да | Нет | ПДн / внутренние · FK → account |
| loan.asc / date | loan | issued_on | date | 1993-07-05 | Да | Нет | ПДн / внутренние |
| loan.asc / amount | loan | amount | numeric | 96396 | Да | Нет | ПДн / внутренние |
| loan.asc / duration | loan | term_months | integer | 12 | Да | Нет | ПДн / внутренние |
| loan.asc / payments | loan | monthly_payment | numeric | 8033.00 | Да | Нет | ПДн / внутренние |
| loan.asc / status | loan | status | text | B | Да | Нет | ПДн / внутренние |

## Выпущенные карты (card)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| card.asc / card_id | card | card_id | integer | 1005 | Да | Да | ПДн / внутренние · PK |
| card.asc / disp_id | card | holder_id | integer | 9285 | Да | Нет | ПДн / внутренние · FK → account_holder |
| card.asc / type | card | card_type | text | classic | Да | Нет | ПДн / внутренние |
| card.asc / issued | card | issued_on | date | 1993-11-07 | Да | Нет | ПДн / внутренние |

## Постоянные поручения (payment_order)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| order.asc / order_id | payment_order | order_id | integer | 29401 | Да | Да | ПДн / внутренние · PK |
| order.asc / account_id | payment_order | account_id | integer | 1 | Да | Нет | ПДн / внутренние · FK → account |
| order.asc / bank_to | payment_order | recipient_bank | text | YZ | Да | Нет | ПДн / внутренние |
| order.asc / account_to | payment_order | recipient_account | text | 87144583 | Да | Нет | ПДн / внутренние |
| order.asc / amount | payment_order | amount | numeric | 2452.00 | Да | Нет | ПДн / внутренние |
| order.asc / k_symbol | payment_order | purpose | text | SIPO | Нет | Нет | ПДн / внутренние |

## Операции и остатки (account_transaction)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| trans.asc / trans_id | account_transaction | transaction_id | integer | 695247 | Да | Да | ПДн / внутренние · PK |
| trans.asc / account_id | account_transaction | account_id | integer | 2378 | Да | Нет | ПДн / внутренние · FK → account |
| trans.asc / date | account_transaction | booked_on | date | 1993-01-01 | Да | Нет | ПДн / внутренние |
| trans.asc / type | account_transaction | direction | text | PRIJEM | Да | Нет | ПДн / внутренние |
| trans.asc / operation | account_transaction | operation | text | VKLAD | Нет | Нет | ПДн / внутренние |
| trans.asc / amount | account_transaction | amount | numeric | 700.00 | Да | Нет | ПДн / внутренние |
| trans.asc / balance | account_transaction | balance_after | numeric | 700.00 | Да | Нет | ПДн / внутренние |
| trans.asc / k_symbol | account_transaction | purpose | text | NULL | Нет | Нет | ПДн / внутренние |
| trans.asc / bank | account_transaction | partner_bank | text | NULL | Нет | Нет | ПДн / внутренние |
| trans.asc / account | account_transaction | partner_account | text | NULL | Нет | Нет | ПДн / внутренние |

## Остаток основного долга на дату среза (debt)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| seed.sql | debt | loan_id | integer | 5314 | Да | Да | Условная КТ · FK → loan · PK |
| seed.sql | debt | principal | numeric(18,2) | 86756.40 | Да | Нет | Условная КТ |

## Оценки отдельных предметов залога (collateral)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| seed.sql | collateral | pledge_id | bigint | 1 | Да | Да | Условная КТ · PK |
| seed.sql | collateral | loan_id | integer | 5314 | Да | Нет | Условная КТ · FK → loan |
| seed.sql | collateral | valuation | numeric(18,2) | 62657.40 | Да | Нет | Условная КТ |

## Годовая отчётность заёмщика (financials)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| seed.sql | financials | client_id | integer | 2 | Да | Нет | Условная КТ · FK → client · PK |
| seed.sql | financials | fiscal_year | integer | 1992 | Да | Нет | Условная КТ · PK |
| seed.sql | financials | revenue | numeric(18,2) | 186189.60 | Да | Нет | Условная КТ |
| seed.sql | financials | net_profit | numeric(18,2) | 31652.23 | Да | Нет | Условная КТ |

## События аудита (audit_log)

| Источник | Сущность | Атрибут | Тип | Пример | Обяз. | Уник. | Категория и связи |
|---|---|---|---|---|---|---|---|
| триггер | audit_log | event_id | bigint | 1 | Да | Да | ПДн / внутренние · PK |
| триггер | audit_log | happened_at | timestamp with time zone | 2026-01-01 10:00+03 | Да | Нет | ПДн / внутренние |
| триггер | audit_log | login_name | text | postgres | Да | Нет | ПДн / внутренние |
| триггер | audit_log | active_role | text | berka_operator | Да | Нет | ПДн / внутренние |
| триггер | audit_log | relation_name | text | loan | Да | Нет | ПДн / внутренние |
| триггер | audit_log | action | text | UPDATE | Да | Нет | ПДн / внутренние |
| триггер | audit_log | old_data | jsonb | {"amount":100} | Нет | Нет | ПДн / внутренние |
| триггер | audit_log | new_data | jsonb | {"amount":90} | Нет | Нет | ПДн / внутренние |

Примеры audit_log иллюстративные. Журнал связан с объектами логически через relation_name и JSONB. Физических FK на удаляемые строки нет. В справочнике районов используются только A1–A3, а в client только ключ и район. Поле birth_number в БД не загружается.
