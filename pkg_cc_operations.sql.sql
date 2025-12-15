set serveroutput on;

--PACKAGE SPECIFICATION
CREATE OR REPLACE PACKAGE pkg_cc_operations AS

    PROCEDURE make_transaction (
        p_card_id     IN NUMBER,
        p_merchant_id IN NUMBER,
        p_amount      IN NUMBER,
        p_txn_type    IN VARCHAR2
    );

    PROCEDURE generate_monthly_bill (
        p_card_id IN NUMBER,
        p_month   IN VARCHAR2
    );

    PROCEDURE make_payment (
        p_bill_id IN NUMBER,
        p_amount  IN NUMBER,
        p_mode    IN VARCHAR2
    );

    PROCEDURE update_card_status (
        p_card_id IN NUMBER,
        p_status  IN VARCHAR2,
        p_reason  IN VARCHAR2
    );

END pkg_cc_operations;
/

--PACKAGE BODY
CREATE OR REPLACE PACKAGE BODY pkg_cc_operations AS

    ---------------------------------------------------
    -- PROCEDURE: MAKE TRANSACTION
    ---------------------------------------------------
    PROCEDURE make_transaction (
        p_card_id     IN NUMBER,
        p_merchant_id IN NUMBER,
        p_amount      IN NUMBER,
        p_txn_type    IN VARCHAR2
    ) IS
        v_status    cc_card.card_status%TYPE;
        v_error_msg VARCHAR2(4000);
    BEGIN
        SELECT card_status
        INTO v_status
        FROM cc_card
        WHERE card_id = p_card_id;

        IF v_status <> 'ACTIVE' THEN
            RAISE_APPLICATION_ERROR(-20001, 'Card is not active');
        END IF;

        INSERT INTO cc_transaction
        VALUES (
            seq_txn_id.NEXTVAL,
            p_card_id,
            p_merchant_id,
            SYSDATE,
            p_amount,
            p_txn_type,
            'SUCCESS',
            'NO'
        );

        COMMIT;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20002, 'Invalid Card ID');

        WHEN OTHERS THEN
            v_error_msg := SQLERRM;

            INSERT INTO cc_error_log
            VALUES (
                seq_alert_id.NEXTVAL,
                'PKG_CC_OPERATIONS.make_transaction',
                v_error_msg,
                SYSDATE
            );
            ROLLBACK;
    END make_transaction;

    ---------------------------------------------------
    -- PROCEDURE: GENERATE MONTHLY BILL
    ---------------------------------------------------
    PROCEDURE generate_monthly_bill (
        p_card_id IN NUMBER,
        p_month   IN VARCHAR2
    ) IS
        v_total     NUMBER;
        v_error_msg VARCHAR2(4000);
    BEGIN
        SELECT NVL(SUM(transaction_amount), 0)
        INTO v_total
        FROM cc_transaction
        WHERE card_id = p_card_id;

        INSERT INTO cc_billing
        VALUES (
            seq_statement_id.NEXTVAL,
            p_card_id,
            p_month,
            v_total,
            v_total * 0.10,
            ADD_MONTHS(TRUNC(SYSDATE), 1),
            'UNPAID'
        );

        COMMIT;

    EXCEPTION
        WHEN OTHERS THEN
            v_error_msg := SQLERRM;

            INSERT INTO cc_error_log
            VALUES (
                seq_alert_id.NEXTVAL,
                'PKG_CC_OPERATIONS.generate_monthly_bill',
                v_error_msg,
                SYSDATE
            );
            ROLLBACK;
    END generate_monthly_bill;

    ---------------------------------------------------
    -- PROCEDURE: MAKE PAYMENT
    ---------------------------------------------------
    PROCEDURE make_payment (
        p_bill_id IN NUMBER,
        p_amount  IN NUMBER,
        p_mode    IN VARCHAR2
    ) IS
        v_error_msg VARCHAR2(4000);
    BEGIN
        INSERT INTO cc_payment
        VALUES (
            seq_payment_id.NEXTVAL,
            p_bill_id,
            SYSDATE,
            p_amount,
            p_mode,
            'SUCCESS'
        );

        UPDATE cc_billing
        SET bill_status =
            CASE
                WHEN p_amount >= minimum_due THEN 'PAID'
                ELSE 'PARTIAL'
            END
        WHERE bill_id = p_bill_id;

        COMMIT;

    EXCEPTION
        WHEN OTHERS THEN
            v_error_msg := SQLERRM;

            INSERT INTO cc_error_log
            VALUES (
                seq_alert_id.NEXTVAL,
                'PKG_CC_OPERATIONS.make_payment',
                v_error_msg,
                SYSDATE
            );
            ROLLBACK;
    END make_payment;

    ---------------------------------------------------
    -- PROCEDURE: BLOCK / UNBLOCK CARD
    ---------------------------------------------------
    PROCEDURE update_card_status (
        p_card_id IN NUMBER,
        p_status  IN VARCHAR2,
        p_reason  IN VARCHAR2
    ) IS
        v_error_msg VARCHAR2(4000);
    BEGIN
        UPDATE cc_card
        SET card_status = p_status
        WHERE card_id = p_card_id;

        INSERT INTO cc_card_audit
        VALUES (
            seq_alert_id.NEXTVAL,
            p_card_id,
            p_status,
            p_reason,
            SYSDATE
        );

        COMMIT;

    EXCEPTION
        WHEN OTHERS THEN
            v_error_msg := SQLERRM;

            INSERT INTO cc_error_log
            VALUES (
                seq_alert_id.NEXTVAL,
                'PKG_CC_OPERATIONS.update_card_status',
                v_error_msg,
                SYSDATE
            );
            ROLLBACK;
    END update_card_status;

END pkg_cc_operations;
/


----Test 
BEGIN
    pkg_cc_operations.make_transaction(50001, 1, 10000, 'ONLINE');
END;
/

BEGIN
    pkg_cc_operations.generate_monthly_bill(50001, 'SEP-2025');
END;
/

BEGIN
    pkg_cc_operations.make_payment(900001, 6000, 'UPI');
END;
/

BEGIN
    pkg_cc_operations.update_card_status(
        50002,
        'BLOCKED',
        'Manual block due to suspicious activity'
    );
END;
/
