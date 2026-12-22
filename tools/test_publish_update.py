import hashlib
import io
import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

from publish_update import receive


class PublishUpdateTest(unittest.TestCase):
    def test_only_switches_manifest_after_apk_can_be_downloaded(self):
        with TemporaryDirectory() as folder:
            directory = Path(folder)
            latest = directory / "latest.json"
            signer = "a" * 64
            old = {"versionCode": 1, "signerSha256": signer}
            latest.write_text(json.dumps(old))
            apk = b"apk content"
            manifest = {
                "versionCode": 2, "versionName": "0.1.1", "signerSha256": signer,
                "apk": "garment-erp-2.apk", "bytes": len(apk),
                "sha256": hashlib.sha256(apk).hexdigest(),
            }
            url = "https://example.com/android-updates/latest.json"
            with patch("publish_update.verify_download", side_effect=ValueError("bad download")):
                with self.assertRaisesRegex(ValueError, "bad download"):
                    receive(directory, manifest, url, io.BytesIO(apk))
            self.assertEqual(json.loads(latest.read_text()), old)

            with patch("publish_update.verify_download") as verify:
                receive(directory, manifest, url, io.BytesIO(apk))
                verify.assert_called_once_with("https://example.com/android-updates/garment-erp-2.apk", len(apk))
            self.assertEqual(json.loads(latest.read_text()), manifest)
            self.assertEqual((directory / manifest["apk"]).read_bytes(), apk)
            with self.assertRaisesRegex(ValueError, "versionCode must increase"):
                receive(directory, manifest, url, io.BytesIO(apk))
            with self.assertRaisesRegex(ValueError, "signer differs"):
                receive(directory, {**manifest, "versionCode": 3, "apk": "garment-erp-3.apk",
                                    "signerSha256": "b" * 64}, url, io.BytesIO(apk))

    def test_only_successful_publication_prepares_next_patch(self):
        import publish_update

        with TemporaryDirectory() as folder:
            root = Path(folder)
            pubspec = root / "pubspec.yaml"
            original = "name: example\nversion: 0.2.9+119\nenvironment:\n"
            pubspec.write_text(original)
            script = root / "tools" / "publish_update.py"
            script.parent.mkdir()
            script.write_text("")
            manifest = {
                "versionCode": 119, "versionName": "0.2.9", "signerSha256": "a" * 64,
                "apk": "garment-erp-119.apk", "bytes": 3, "sha256": "a" * 64,
            }
            (root / "latest.json").write_text(json.dumps(manifest))
            (root / manifest["apk"]).write_bytes(b"apk")
            args = ["publish_update.py", folder, "test-host", "/updates", "https://example.com/latest.json"]
            with patch.object(publish_update, "__file__", str(script)), patch("sys.argv", args), \
                    patch("publish_update.subprocess.run") as ssh:
                ssh.return_value.returncode = 1
                with self.assertRaises(SystemExit):
                    publish_update.main()
                self.assertEqual(pubspec.read_text(), original)
                ssh.return_value.returncode = 0
                publish_update.main()
                self.assertEqual(pubspec.read_text(), original.replace("0.2.9+119", "0.2.10+120"))

    def test_rejects_repeated_or_lower_version_name_even_if_code_increases(self):
        with TemporaryDirectory() as folder:
            directory = Path(folder)
            latest = directory / "latest.json"
            old = {"versionCode": 119, "versionName": "0.2.10"}
            latest.write_text(json.dumps(old))
            for name in ("0.2.10", "0.2.9"):
                manifest = {
                    "versionCode": 120, "versionName": name, "signerSha256": "a" * 64,
                    "apk": "garment-erp-120.apk", "bytes": 3, "sha256": "a" * 64,
                }
                with self.assertRaisesRegex(ValueError, "versionName must increase"):
                    receive(directory, manifest, "https://example.com/latest.json", io.BytesIO(b"apk"))
                self.assertEqual(json.loads(latest.read_text()), old)
