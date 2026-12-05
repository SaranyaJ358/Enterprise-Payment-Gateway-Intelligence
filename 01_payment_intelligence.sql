-- 1. Build Clean Dimension & Fact Tables
DROP TABLE IF EXISTS fact_payments CASCADE;
DROP TABLE IF EXISTS dim_merchants CASCADE;
DROP TABLE IF EXISTS dim_customers CASCADE;

CREATE TABLE dim_merchants AS SELECT * FROM raw_merchants;
ALTER TABLE dim_merchants ADD PRIMARY KEY (merchant_id);

CREATE TABLE dim_customers AS SELECT * FROM raw_customers;
ALTER TABLE dim_customers ADD PRIMARY KEY (customer_id);

CREATE TABLE fact_payments AS
SELECT 
    transaction_id,
    tx_timestamp,
    DATE(tx_timestamp) AS tx_date,
    EXTRACT(HOUR FROM tx_timestamp)::INT AS tx_hour,
    merchant_id,
    customer_id,
    payment_method,
    payment_gateway,
    tx_amount::NUMERIC(12,2),
    tx_status,
    CASE WHEN tx_status = 'Success' THEN 1 ELSE 0 END AS is_success,
    CASE WHEN tx_status LIKE 'Failed%' THEN 1 ELSE 0 END AS is_technical_or_bank_failure,
    CASE WHEN tx_status = 'Blocked - Fraud Rule' THEN 1 ELSE 0 END AS is_fraud_blocked,
    gateway_latency_ms,
    CASE WHEN gateway_latency_ms > 2000 THEN 'SLA Breach (>2s)' ELSE 'Within SLA' END AS latency_sla_status,
    is_chargeback,
    CASE WHEN is_chargeback = 1 THEN tx_amount ELSE 0 END AS chargeback_loss_amount
FROM raw_payment_transactions;

ALTER TABLE fact_payments ADD PRIMARY KEY (transaction_id);
CREATE INDEX idx_pay_merchant ON fact_payments(merchant_id);
CREATE INDEX idx_pay_customer ON fact_payments(customer_id);
CREATE INDEX idx_pay_date ON fact_payments(tx_date);

-- 2. Analytical View: Gateway SLA & Revenue Leakage Diagnostics (IT + Ops View)
CREATE OR REPLACE VIEW vw_gateway_sla_diagnostics AS
SELECT 
    payment_gateway,
    payment_method,
    COUNT(*) AS total_attempts,
    SUM(is_success) AS successful_txns,
    ROUND((SUM(is_success)::NUMERIC / COUNT(*)) * 100, 2) AS auth_success_rate_pct,
    ROUND(AVG(gateway_latency_ms)::NUMERIC, 0) AS avg_latency_ms,
    SUM(CASE WHEN tx_status = 'Failed - Gateway Timeout' THEN tx_amount ELSE 0 END)::NUMERIC(14,2) AS revenue_lost_to_timeouts,
    SUM(CASE WHEN tx_status = 'Failed - Bank Decline' THEN tx_amount ELSE 0 END)::NUMERIC(14,2) AS revenue_lost_to_bank_declines
FROM fact_payments
GROUP BY payment_gateway, payment_method
ORDER BY auth_success_rate_pct ASC;

-- 3. Analytical View: Merchant Risk, Fraud & Chargeback Scorecard (Banking + Risk View)
CREATE OR REPLACE VIEW vw_merchant_risk_scorecard AS
SELECT 
    m.merchant_id,
    m.merchant_name,
    m.industry_vertical,
    m.merchant_tier,
    m.region,
    COUNT(f.transaction_id) AS total_txns,
    SUM(CASE WHEN f.is_success = 1 THEN f.tx_amount ELSE 0 END)::NUMERIC(14,2) AS settled_gmv,
    SUM(f.is_fraud_blocked) AS fraud_blocks,
    SUM(f.is_chargeback) AS chargeback_count,
    ROUND((SUM(f.is_chargeback)::NUMERIC / NULLIF(SUM(f.is_success), 0)) * 100, 2) AS chargeback_rate_pct,
    SUM(f.chargeback_loss_amount)::NUMERIC(14,2) AS total_chargeback_loss,
    DENSE_RANK() OVER (ORDER BY SUM(f.chargeback_loss_amount) DESC) AS risk_rank
FROM fact_payments f
JOIN dim_merchants m ON f.merchant_id = m.merchant_id
GROUP BY m.merchant_id, m.merchant_name, m.industry_vertical, m.merchant_tier, m.region;
