"! <p class="shorttext synchronized">ZATCA ICV / PIH chain per EGS unit</p>
"! Reference implementation for learning. Not affiliated with SAP or ZATCA.
"!
"! Every EGS unit (e-invoice generating system) keeps:
"!   ICV  Invoice Counter Value, strictly sequential, never reset or skipped
"!   PIH  Previous Invoice Hash, the hash of the last invoice it issued
"!
"! The main risk is two invoices being processed in parallel for the same EGS
"! unit, which breaks the chain. This class serializes access with an
"! enqueue lock on the EGS unit and updates the chain table in one LUW.
"!
"! Expected custom table (example) ZZATCA_CHAIN:
"!   MANDT    CLNT
"!   EGS_ID   CHAR 40   key: one row per EGS unit
"!   LAST_ICV INT8
"!   LAST_PIH STRING    Base64 hash of the last issued invoice
"! Lock object EZZATCA_CHAIN on ZZATCA_CHAIN-EGS_ID.
CLASS zcl_zatca_invoice_chain DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_next,
        icv TYPE int8,
        pih TYPE string,
      END OF ty_next.

    "! PIH for the first invoice: Base64 of the hex SHA-256 of "0"
    CONSTANTS c_initial_pih TYPE string
      VALUE `NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ==`.

    METHODS constructor
      IMPORTING iv_egs_id TYPE csequence.

    "! Locks the EGS unit and returns the ICV / PIH to put in the next invoice
    METHODS reserve_next
      RETURNING VALUE(rs_next) TYPE ty_next
      RAISING   cx_abap_lock_failure.

    "! After the invoice is final (cleared or reported): store its hash, release the lock.
    "! Decide and document how rejected documents affect the chain, per ZATCA guidance.
    METHODS confirm
      IMPORTING iv_icv          TYPE int8
                iv_invoice_hash TYPE string.

    "! On failure before submission: release the lock without moving the chain
    METHODS release.

  PRIVATE SECTION.
    DATA mv_egs_id TYPE c LENGTH 40.
ENDCLASS.


CLASS zcl_zatca_invoice_chain IMPLEMENTATION.

  METHOD constructor.
    mv_egs_id = iv_egs_id.
  ENDMETHOD.


  METHOD reserve_next.
    CALL FUNCTION 'ENQUEUE_EZZATCA_CHAIN'
      EXPORTING
        egs_id         = mv_egs_id
        _wait          = abap_true
      EXCEPTIONS
        foreign_lock   = 1
        system_failure = 2
        OTHERS         = 3.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE cx_abap_lock_failure.
    ENDIF.

    SELECT SINGLE last_icv, last_pih
      FROM zzatca_chain
      WHERE egs_id = @mv_egs_id
      INTO @DATA(ls_chain).

    IF sy-subrc <> 0.
      rs_next = VALUE #( icv = 1 pih = c_initial_pih ).
    ELSE.
      rs_next = VALUE #( icv = ls_chain-last_icv + 1 pih = ls_chain-last_pih ).
    ENDIF.
  ENDMETHOD.


  METHOD confirm.
    MODIFY zzatca_chain FROM @( VALUE #( egs_id   = mv_egs_id
                                         last_icv = iv_icv
                                         last_pih = iv_invoice_hash ) ).
    COMMIT WORK AND WAIT.
    release( ).
  ENDMETHOD.


  METHOD release.
    CALL FUNCTION 'DEQUEUE_EZZATCA_CHAIN'
      EXPORTING
        egs_id = mv_egs_id.
  ENDMETHOD.

ENDCLASS.
