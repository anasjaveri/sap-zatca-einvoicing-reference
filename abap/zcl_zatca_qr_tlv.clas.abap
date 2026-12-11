"! <p class="shorttext synchronized">ZATCA QR code: TLV encoding (tags 1-9)</p>
"! Reference implementation for learning. Not affiliated with SAP or ZATCA.
"! Builds the Base64 TLV payload for the e-invoice QR code.
"! Tags 1-5 are text (UTF-8). Tags 6-9 come from the signing step:
"!   6 invoice hash, 7 ECDSA signature, 8 public key (binary),
"!   9 ZATCA's signature of the stamp public key (simplified invoices).
CLASS zcl_zatca_qr_tlv DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_qr_input,
        seller_name   TYPE string,
        vat_number    TYPE string,
        timestamp     TYPE string,   "e.g. 2026-01-15T10:30:00
        total_with_vat TYPE string,  "e.g. 115.00
        vat_total     TYPE string,   "e.g. 15.00
        invoice_hash  TYPE string,   "Base64 text, from the signing step
        signature     TYPE string,   "Base64 text, from the signing step
        public_key    TYPE xstring,  "binary DER public key
        zatca_stamp_sig TYPE xstring, "binary, simplified invoices only
      END OF ty_qr_input.

    "! Returns the Base64 TLV string to place in the QR code
    METHODS build
      IMPORTING is_input      TYPE ty_qr_input
      RETURNING VALUE(rv_b64) TYPE string.

  PRIVATE SECTION.
    METHODS append_text
      IMPORTING iv_tag  TYPE i
                iv_text TYPE string
      CHANGING  cv_tlv  TYPE xstring.

    METHODS append_raw
      IMPORTING iv_tag   TYPE i
                iv_value TYPE xstring
      CHANGING  cv_tlv   TYPE xstring.
ENDCLASS.


CLASS zcl_zatca_qr_tlv IMPLEMENTATION.

  METHOD build.
    DATA lv_tlv TYPE xstring.

    append_text( EXPORTING iv_tag = 1 iv_text = is_input-seller_name    CHANGING cv_tlv = lv_tlv ).
    append_text( EXPORTING iv_tag = 2 iv_text = is_input-vat_number     CHANGING cv_tlv = lv_tlv ).
    append_text( EXPORTING iv_tag = 3 iv_text = is_input-timestamp      CHANGING cv_tlv = lv_tlv ).
    append_text( EXPORTING iv_tag = 4 iv_text = is_input-total_with_vat CHANGING cv_tlv = lv_tlv ).
    append_text( EXPORTING iv_tag = 5 iv_text = is_input-vat_total      CHANGING cv_tlv = lv_tlv ).

    IF is_input-invoice_hash IS NOT INITIAL.
      append_text( EXPORTING iv_tag = 6 iv_text = is_input-invoice_hash CHANGING cv_tlv = lv_tlv ).
    ENDIF.
    IF is_input-signature IS NOT INITIAL.
      append_text( EXPORTING iv_tag = 7 iv_text = is_input-signature CHANGING cv_tlv = lv_tlv ).
    ENDIF.
    IF is_input-public_key IS NOT INITIAL.
      append_raw( EXPORTING iv_tag = 8 iv_value = is_input-public_key CHANGING cv_tlv = lv_tlv ).
    ENDIF.
    IF is_input-zatca_stamp_sig IS NOT INITIAL.
      append_raw( EXPORTING iv_tag = 9 iv_value = is_input-zatca_stamp_sig CHANGING cv_tlv = lv_tlv ).
    ENDIF.

    rv_b64 = cl_http_utility=>encode_x_base64( lv_tlv ).
  ENDMETHOD.


  METHOD append_text.
    " Length is counted in BYTES of the UTF-8 value, not characters (Arabic names!)
    DATA(lv_value) = cl_abap_codepage=>convert_to( source   = iv_text
                                                   codepage = `UTF-8` ).
    append_raw( EXPORTING iv_tag = iv_tag iv_value = lv_value CHANGING cv_tlv = cv_tlv ).
  ENDMETHOD.


  METHOD append_raw.
    DATA lv_tag TYPE x LENGTH 1.
    DATA lv_len TYPE x LENGTH 1.

    DATA(lv_length) = xstrlen( iv_value ).
    IF lv_length > 255.
      " Single-byte length field: values longer than 255 bytes cannot be encoded
      RAISE EXCEPTION TYPE cx_parameter_invalid_range.
    ENDIF.

    lv_tag = iv_tag.
    lv_len = lv_length.
    CONCATENATE cv_tlv lv_tag lv_len iv_value INTO cv_tlv IN BYTE MODE.
  ENDMETHOD.

ENDCLASS.
