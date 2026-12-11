import base64
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import zatca_tools as zt  # noqa: E402

SAMPLE = os.path.join(os.path.dirname(__file__), "..", "..", "..", "samples",
                      "simplified-invoice-sample.xml")


class TlvTests(unittest.TestCase):
    def test_round_trip_phase1_tags(self):
        fields = {
            1: "Demo Trading Co.",
            2: "399999999900003",
            3: "2026-01-15T10:30:00",
            4: "1150.00",
            5: "150.00",
        }
        decoded = zt.tlv_decode(zt.tlv_encode(fields))
        self.assertEqual([t for t, _ in decoded], [1, 2, 3, 4, 5])
        self.assertEqual(decoded[0][1].decode(), "Demo Trading Co.")

    def test_arabic_seller_name_length_is_in_bytes(self):
        name = "شركة تجريبية"
        raw = zt.tlv_encode({1: name})
        self.assertEqual(raw[1], len(name.encode("utf-8")))

    def test_binary_value_supported(self):
        raw = zt.tlv_encode({8: bytes(range(10))})
        self.assertEqual(zt.tlv_decode(raw), [(8, bytes(range(10)))])

    def test_value_over_255_bytes_rejected(self):
        with self.assertRaises(ValueError):
            zt.tlv_encode({1: "x" * 256})

    def test_qr_explain_lists_tags(self):
        out = zt.explain_qr(zt.qr_base64({1: "A", 2: "B"}))
        self.assertIn("Tag  1 (Seller name)", out)


class HashTests(unittest.TestCase):
    def test_initial_pih(self):
        self.assertEqual(
            zt.initial_pih(),
            "NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ==",
        )

    def test_hash_ignores_qr_signature_and_extensions(self):
        with open(SAMPLE, "rb") as f:
            xml = f.read()
        h1 = zt.invoice_hash(xml)
        changed = xml.replace(b"QR_PLACEHOLDER_BASE64", b"SOMETHING_ELSE")
        self.assertEqual(h1, zt.invoice_hash(changed))
        self.assertEqual(len(base64.b64decode(h1)), 32)

    def test_hash_changes_when_amount_changes(self):
        with open(SAMPLE, "rb") as f:
            xml = f.read()
        changed = xml.replace(b">115.00</cbc:PayableAmount>", b">116.00</cbc:PayableAmount>")
        self.assertNotEqual(zt.invoice_hash(xml), zt.invoice_hash(changed))

    def test_basic_auth(self):
        self.assertEqual(zt.basic_auth("abc", "xyz"), "Basic " + base64.b64encode(b"abc:xyz").decode())


if __name__ == "__main__":
    unittest.main()
