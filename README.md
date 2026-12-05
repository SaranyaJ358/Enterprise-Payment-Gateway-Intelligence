# Enterprise Payment Gateway, SLA & Fraud Risk Intelligence Platform

## Business Problem
Digital payment platforms, banks, and enterprise merchants lose millions annually due to gateway timeouts, bank declines, and undetected chargeback fraud. This project builds an end-to-end operational and risk analytics warehouse—simulating **120,000 multi-gateway transactions** in Python, modeling a relational **Star Schema** and SLA diagnostic views in PostgreSQL, and delivering an interactive **Power BI** executive suite.

## Architecture & Tech Stack
`Python (Synthetic Gateway & Risk Simulation)` ➔ `PostgreSQL (Star Schema & SLA/Risk Views)` ➔ `Power BI (DAX & Executive Dashboards)`

* **Python (`01_generate_payment_data.ipynb`):** Generated a 120,000-transaction relational dataset (`merchants`, `customers`, `payment_transactions`) incorporating multi-gateway routing, API latency distributions, bank decline codes, and chargeback events.
* **PostgreSQL (`01_payment_intelligence.sql`):** Architected `fact_payments`, `dim_merchants`, and `dim_customers` with primary keys, indexes, and analytical SQL views (`vw_gateway_sla_diagnostics`, `vw_merchant_risk_scorecard`) using `DENSE_RANK()` and conditional aggregations.
* **Power BI (`Enterprise_Payment_Intelligence.pbix`):** Built a 2-page Corporate FinTech dashboard tracking **Settled GMV ($25.82M)**, **Authorization Success Rate (86.01%)**, **Gateway Latency**, **Failed Revenue Leakage ($3.62M)**, and **Fraud & Chargeback Loss ($865.73K)**.

---

## Executive Dashboard Preview

### 1. Payment Operations & Revenue Leakage
![Payment Operations](01_payment_operations.png)

### 2. Fraud Prevention & Merchant Chargeback Monitor
![Fraud & Merchant Risk](02_fraud_chargeback_monitor.png)

---

## Key Business Insights & Recommendations
1. **Gateway Timeout Recovery:** Technical timeouts and bank declines account for **$3.62M in failed revenue leakage**. **Action:** Implement automated smart-routing failover to backup gateways when primary API latency exceeds 2,000 ms.
2. **Merchant Chargeback Compliance:** High-risk merchants in *Travel & Hospitality* and *Telecom & Utilities* drive the highest chargeback losses (**$865.73K total exposure**). **Action:** Enforce velocity limits and 3DS verification for merchants exceeding a 1.5% chargeback rate.

