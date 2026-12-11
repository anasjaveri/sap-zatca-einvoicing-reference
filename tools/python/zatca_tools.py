"""
zatca_tools.py - small, dependency-light helpers for testing a ZATCA Phase 2
(Fatoora) integration built on SAP or any other ERP.

What it does:
  * Encode / decode the TLV QR payload (tags 1-9) and print it tag by tag
  * Compute the invoice hash the way ZATCA describes it
      (remove UBLExtensions, Signature and the QR AdditionalDocumentReference,
       canonicalize, SHA-256, Base64)
  * Return the initial Previous Invoice Hash (PIH) used for the first invoice
  * Build the HTTP Basic auth header from a CSID binarySecurityToken and secret

What it does NOT do:
  * Signing (ECDSA secp256k1 / XAdES). Use your middleware, SAP Document and
    Reporting Compliance, or ZATCA's SDK for that.

This is reference code for learning and testing. It is not affiliated with SAP
or ZATCA. Always validate against ZATCA's current specifications and SDK.
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import sys
from typing import Dict, List, Tuple

# --------------------------------------------------------------------------
# TLV QR code
# --------------------------------------------------------------------------

TAG_NAMES = {
    1: "Seller name",
    2: "VAT registration number",
    3: "Invoice timestamp",
    4: "Invoice total (with VAT)",
    5: "VAT total",
    6: "Invoice hash",
    7: "ECDSA signature",
    8: "ECDSA public key",
    9: "ZATCA signature of the stamp's public key (simplified invoices)",
}


def tlv_encode(fields: Dict[int, bytes | str]) -> bytes:
    """Encode {tag: value} as ZATCA TLV bytes. Tags are written in ascending order.

    Text values are UTF-8 encoded. Binary values (e.g. a DER public key) are
    passed as bytes. A value longer than 255 bytes cannot be encoded with the
    single-byte length field and raises ValueError.
    """
    out = bytearray()
    for tag in sorted(fields):
        value = fields[tag]
        raw = value.encode("utf-8") if isinstance(value, str) else bytes(value)
        if not 1 <= tag <= 255:
            raise ValueError(f"invalid tag {tag}")
        if len(raw) > 255:
            raise ValueError(f"tag {tag}: value is {len(raw)} bytes, max 255")
        out += bytes([tag, len(raw)]) + raw
    return bytes(out)


def tlv_decode(data: bytes) -> List[Tuple[int, bytes]]:
    """Decode TLV bytes into a list of (tag, value) pairs."""
    items: List[Tuple[int, bytes]] = []
    i = 0
    while i < len(data):
        if i + 2 > len(data):
            raise ValueError("truncated TLV header")
        tag, length = data[i], data[i + 1]
        value = data[i + 2 : i + 2 + length]
        if len(value) != length:
            raise ValueError(f"tag {tag}: truncated value")
        items.append((tag, value))
        i += 2 + length
    return items


def qr_base64(fields: Dict[int, bytes | str]) -> str:
    """Return the Base64 string that goes into the QR code."""
    return base64.b64encode(tlv_encode(fields)).decode("ascii")


def explain_qr(qr_b64: str) -> str:
    """Human-readable, tag-by-tag view of a Base64 QR payload."""
    lines = []
    for tag, value in tlv_decode(base64.b64decode(qr_b64)):
        name = TAG_NAMES.get(tag, "unknown")
        try:
            shown = value.decode("utf-8")
            if not shown.isprintable():
                raise UnicodeDecodeError("utf-8", value, 0, 1, "binary")
        except UnicodeDecodeError:
            shown = "<binary, base64> " + base64.b64encode(value).decode()
        lines.append(f"Tag {tag:>2} ({name}), {len(value)} bytes: {shown}")
    return "\n".join(lines)


# --------------------------------------------------------------------------
# Invoice hash and PIH
# --------------------------------------------------------------------------

def initial_pih() -> str:
    """PIH for the first invoice of an EGS unit: Base64 of the hex SHA-256 of "0"."""
    hex_digest = hashlib.sha256(b"0").hexdigest()
    return base64.b64encode(hex_digest.encode("ascii")).decode("ascii")


def invoice_hash(xml_bytes: bytes) -> str:
    """Compute the invoice hash as described in ZATCA's technical guideline.

    Removes ext:UBLExtensions, cac:Signature and the AdditionalDocumentReference
    whose ID is "QR", canonicalizes, then returns Base64(SHA-256).

    Note: ZATCA specifies C14N 1.1. lxml offers C14N 1.0, which gives the same
    result for ordinary invoices (no xml:id / xml:base attributes). Confirm your
    hashes against ZATCA's SDK before relying on them.
    """
    from lxml import etree  # imported here so TLV helpers work without lxml

    ns = {
        "ext": "urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2",
        "cac": "urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2",
        "cbc": "urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2",
    }
    parser = etree.XMLParser(remove_blank_text=False)
    root = etree.fromstring(xml_bytes, parser)
    for xpath in (
        "./ext:UBLExtensions",
        "./cac:Signature",
        "./cac:AdditionalDocumentReference[cbc:ID='QR']",
    ):
        for node in root.xpath(xpath, namespaces=ns):
            node.getparent().remove(node)
    canonical = etree.tostring(root, method="c14n")
    return base64.b64encode(hashlib.sha256(canonical).digest()).decode("ascii")


def basic_auth(binary_security_token: str, secret: str) -> str:
    """Authorization header value for compliance, clearance and reporting calls."""
    token = f"{binary_security_token}:{secret}".encode("utf-8")
    return "Basic " + base64.b64encode(token).decode("ascii")


# --------------------------------------------------------------------------
# Command line
# --------------------------------------------------------------------------

def main(argv: List[str] | None = None) -> int:
    p = argparse.ArgumentParser(description="ZATCA Phase 2 test helpers")
    sub = p.add_subparsers(dest="cmd", required=True)

    q = sub.add_parser("qr-explain", help="decode a Base64 QR payload tag by tag")
    q.add_argument("qr_base64")

    h = sub.add_parser("hash", help="compute the invoice hash of a UBL XML file")
    h.add_argument("xml_file")

    sub.add_parser("initial-pih", help="print the PIH for an EGS unit's first invoice")

    args = p.parse_args(argv)
    if args.cmd == "qr-explain":
        print(explain_qr(args.qr_base64))
    elif args.cmd == "hash":
        with open(args.xml_file, "rb") as f:
            print(invoice_hash(f.read()))
    elif args.cmd == "initial-pih":
        print(initial_pih())
    return 0


if __name__ == "__main__":
    sys.exit(main())
