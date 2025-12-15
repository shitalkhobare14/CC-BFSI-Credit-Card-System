--Transaction Trigger – Reduce Available Limit
--1. On successful transaction
--2. Reduce card available limit
--3. If limit < 0 ? block card

CREATE OR REPLACE TRIGGER trg_txn_limit_update
AFTER INSERT ON cc_transaction
FOR EACH ROW
WHEN (NEW.transaction_status = 'SUCCESS')
BEGIN
    UPDATE cc_card
    SET available_limit = available_limit - :NEW.transaction_amount
    WHERE card_id = :NEW.card_id;

    UPDATE cc_card
    SET card_status = 'BLOCKED'
    WHERE card_id = :NEW.card_id
      AND available_limit < 0;
END;
/

--High-Risk Transaction Trigger
--Amount > 50,000 OR merchant risk = HIGH
--Insert into risk monitoring table

CREATE OR REPLACE TRIGGER trg_high_risk_txn
AFTER INSERT ON cc_transaction
FOR EACH ROW
DECLARE
    v_risk cc_merchant.risk_category%TYPE;
BEGIN
    SELECT risk_category
    INTO v_risk
    FROM cc_merchant
    WHERE merchant_id = :NEW.merchant_id;

    IF :NEW.transaction_amount > 50000 OR v_risk = 'HIGH' THEN
        INSERT INTO cc_risk_monitor
        VALUES (
            seq_alert_id.NEXTVAL,
            :NEW.transaction_id,
            'SUSPICIOUS_TRANSACTION',
            90,
            'UNDER_REVIEW',
            SYSDATE
        );
    END IF;
END;
/

--Card Status Audit Trigger
--Track every block/unblock

CREATE OR REPLACE TRIGGER trg_card_audit
AFTER UPDATE OF card_status ON cc_card
FOR EACH ROW
BEGIN
    IF :OLD.card_status <> :NEW.card_status THEN
        INSERT INTO cc_card_audit
        VALUES (
            seq_alert_id.NEXTVAL,
            :NEW.card_id,
            :NEW.card_status,
            'Status changed by system',
            SYSDATE
        );
    END IF;
END;
/
