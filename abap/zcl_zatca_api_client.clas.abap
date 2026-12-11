"! <p class="shorttext synchronized">ZATCA Fatoora API client (reference)</p>
"! Reference implementation for learning. Not affiliated with SAP or ZATCA.
"!
"! Calls the Fatoora gateway for the four API groups:
"!   compliance                 request a compliance CSID (CSR + OTP)
"!   compliance/invoices        compliance checks with sample invoices
"!   production/csids           request / renew the production CSID
"!   invoices/clearance/single  standard (B2B) invoices, real-time clearance
"!   invoices/reporting/single  simplified (B2C) invoices, reporting
"!
"! Base URL per environment (configure in SM59 destination, not in code):
"!   https://gw-fatoora.zatca.gov.sa/e-invoicing/developer-portal  (sandbox)
"!   https://gw-fatoora.zatca.gov.sa/e-invoicing/simulation        (simulation)
"!   https://gw-fatoora.zatca.gov.sa/e-invoicing/core              (production)
"!
"! Signing (ECDSA secp256k1 / XAdES) is NOT done here. The XML passed in must
"! already be signed by SAP Document and Reporting Compliance, middleware or
"! ZATCA's SDK.
CLASS zcl_zatca_api_client DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_response,
        http_status TYPE i,
        body        TYPE string,
      END OF ty_response.

    "! @parameter iv_destination | SM59 HTTP destination pointing at the base URL
    "! @parameter iv_token       | binarySecurityToken of the CSID
    "! @parameter iv_secret      | secret of the CSID
    METHODS constructor
      IMPORTING iv_destination TYPE rfcdest
                iv_token       TYPE string
                iv_secret      TYPE string.

    "! Standard (B2B) invoice: ZATCA validates and returns the cleared, stamped XML
    METHODS clear_invoice
      IMPORTING iv_uuid             TYPE string
                iv_invoice_hash     TYPE string
                iv_signed_xml_b64   TYPE string
      RETURNING VALUE(rs_response)  TYPE ty_response
      RAISING   cx_static_check.

    "! Simplified (B2C) invoice: reported to ZATCA after issue to the customer
    METHODS report_invoice
      IMPORTING iv_uuid             TYPE string
                iv_invoice_hash     TYPE string
                iv_signed_xml_b64   TYPE string
      RETURNING VALUE(rs_response)  TYPE ty_response
      RAISING   cx_static_check.

  PRIVATE SECTION.
    DATA mv_destination TYPE rfcdest.
    DATA mv_auth        TYPE string.

    METHODS post
      IMPORTING iv_path            TYPE string
                iv_clearance       TYPE string
                iv_uuid            TYPE string
                iv_invoice_hash    TYPE string
                iv_signed_xml_b64  TYPE string
      RETURNING VALUE(rs_response) TYPE ty_response
      RAISING   cx_static_check.
ENDCLASS.


CLASS zcl_zatca_api_client IMPLEMENTATION.

  METHOD constructor.
    mv_destination = iv_destination.
    " Authorization: Basic base64( binarySecurityToken : secret )
    mv_auth = |Basic { cl_http_utility=>encode_base64( |{ iv_token }:{ iv_secret }| ) }|.
  ENDMETHOD.


  METHOD clear_invoice.
    rs_response = post( iv_path           = `/invoices/clearance/single`
                        iv_clearance      = `1`
                        iv_uuid           = iv_uuid
                        iv_invoice_hash   = iv_invoice_hash
                        iv_signed_xml_b64 = iv_signed_xml_b64 ).
  ENDMETHOD.


  METHOD report_invoice.
    rs_response = post( iv_path           = `/invoices/reporting/single`
                        iv_clearance      = `0`
                        iv_uuid           = iv_uuid
                        iv_invoice_hash   = iv_invoice_hash
                        iv_signed_xml_b64 = iv_signed_xml_b64 ).
  ENDMETHOD.


  METHOD post.
    DATA lo_client TYPE REF TO if_http_client.

    cl_http_client=>create_by_destination(
      EXPORTING  destination = mv_destination
      IMPORTING  client      = lo_client
      EXCEPTIONS OTHERS      = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE cx_rest_client_exception.
    ENDIF.

    " Path is appended to the destination's base path
    cl_http_utility=>set_request_uri( request = lo_client->request
                                      uri     = iv_path ).
    lo_client->request->set_method( if_http_request=>co_request_method_post ).
    lo_client->request->set_header_field( name = `Accept-Version`   value = `V2` ).
    lo_client->request->set_header_field( name = `Accept-Language`  value = `en` ).
    lo_client->request->set_header_field( name = `Clearance-Status` value = iv_clearance ).
    lo_client->request->set_header_field( name = `Authorization`    value = mv_auth ).
    lo_client->request->set_content_type( `application/json` ).

    " Body: { "invoiceHash": ..., "uuid": ..., "invoice": <Base64 signed XML> }
    DATA(lv_body) = |\{"invoiceHash":"{ iv_invoice_hash }",| &&
                    |"uuid":"{ iv_uuid }",| &&
                    |"invoice":"{ iv_signed_xml_b64 }"\}|.
    lo_client->request->set_cdata( lv_body ).

    lo_client->send( EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc = 0.
      lo_client->receive( EXCEPTIONS OTHERS = 1 ).
    ENDIF.
    IF sy-subrc <> 0.
      lo_client->close( ).
      RAISE EXCEPTION TYPE cx_rest_client_exception.
    ENDIF.

    lo_client->response->get_status( IMPORTING code = rs_response-http_status ).
    rs_response-body = lo_client->response->get_cdata( ).
    lo_client->close( ).

    " Interpretation (check ZATCA's current API documentation):
    "   2xx with warnings  -> accepted, but fix the warnings in your mapping
    "   4xx with errors    -> rejected: correct, re-sign and resubmit
    " Always store the full response body with the eDocument for audit.
  ENDMETHOD.

ENDCLASS.
