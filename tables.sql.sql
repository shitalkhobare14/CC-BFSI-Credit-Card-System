--CUSTOMER MASTER
CREATE TABLE cc_customer (
    customer_id        NUMBER PRIMARY KEY,
    first_name         VARCHAR2(50) NOT NULL,
    last_name          VARCHAR2(50),
    email              VARCHAR2(100) UNIQUE,
    mobile_no          VARCHAR2(15),
    dob                DATE,
    pan_no             VARCHAR2(10) UNIQUE,
    kyc_status         VARCHAR2(20) CHECK (kyc_status IN ('PENDING','VERIFIED','REJECTED')),
    created_date       DATE DEFAULT SYSDATE
);

--CREDIT CARD MASTER
CREATE TABLE cc_card (
    card_id             NUMBER PRIMARY KEY,
    customer_id         NUMBER REFERENCES cc_customer(customer_id),
    card_number         VARCHAR2(16) UNIQUE NOT NULL,
    card_type           VARCHAR2(20),
    credit_limit        NUMBER(12,2),
    available_limit     NUMBER(12,2),
    card_status         VARCHAR2(20) CHECK (card_status IN ('ACTIVE','BLOCKED','EXPIRED')),
    issue_date          DATE,
    expiry_date         DATE
);

--? MERCHANT MASTER
CREATE TABLE cc_merchant (
    merchant_id     NUMBER PRIMARY KEY,
    merchant_name   VARCHAR2(100),
    merchant_type   VARCHAR2(50),
    country         VARCHAR2(50),
    risk_category   VARCHAR2(20) CHECK (risk_category IN ('LOW','MEDIUM','HIGH'))
);

--CREDIT CARD TRANSACTIONS
CREATE TABLE cc_transaction (
    transaction_id      NUMBER PRIMARY KEY,
    card_id             NUMBER REFERENCES cc_card(card_id),
    merchant_id         NUMBER REFERENCES cc_merchant(merchant_id),
    transaction_date    DATE DEFAULT SYSDATE,
    transaction_amount  NUMBER(12,2),
    transaction_type    VARCHAR2(20),
    transaction_status  VARCHAR2(20) CHECK (transaction_status IN ('SUCCESS','FAILED','REVERSED')),
    risk_flag           VARCHAR2(10) CHECK (risk_flag IN ('YES','NO'))
);

--BILLING STATEMENT
CREATE TABLE cc_billing (
    bill_id            NUMBER PRIMARY KEY,
    card_id            NUMBER REFERENCES cc_card(card_id),
    billing_month      VARCHAR2(20),
    total_spent        NUMBER(12,2),
    minimum_due        NUMBER(12,2),
    due_date           DATE,
    bill_status        VARCHAR2(20) CHECK (bill_status IN ('PAID','UNPAID','PARTIAL'))
);

--PAYMENT DETAILS
CREATE TABLE cc_payment (
    payment_id       NUMBER PRIMARY KEY,
    bill_id          NUMBER REFERENCES cc_billing(bill_id),
    payment_date     DATE DEFAULT SYSDATE,
    payment_amount   NUMBER(12,2),
    payment_mode     VARCHAR2(20),
    payment_status   VARCHAR2(20) CHECK (payment_status IN ('SUCCESS','FAILED'))
);

--RISK & FRAUD MONITORING
CREATE TABLE cc_risk_monitor (
    risk_id            NUMBER PRIMARY KEY,
    transaction_id     NUMBER REFERENCES cc_transaction(transaction_id),
    risk_type          VARCHAR2(50),
    risk_score         NUMBER(5,2),
    action_taken       VARCHAR2(50),
    created_date       DATE DEFAULT SYSDATE
);

--CARD BLOCK / UNBLOCK HISTORY
CREATE TABLE cc_card_audit (
    audit_id        NUMBER PRIMARY KEY,
    card_id         NUMBER REFERENCES cc_card(card_id),
    action_type     VARCHAR2(20) CHECK (action_type IN ('BLOCK','UNBLOCK')),
    action_reason   VARCHAR2(200),
    action_date     DATE DEFAULT SYSDATE
);

--ERROR LOG TABLE 
CREATE TABLE cc_error_log (
    error_id        NUMBER PRIMARY KEY,
    module_name     VARCHAR2(50),
    error_message   VARCHAR2(4000),
    error_date      DATE DEFAULT SYSDATE
);
