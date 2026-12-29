"""Testes do tool/altsource.py (#201). Rodam no CI:

    python3 -m unittest discover -s tool -p '*_test.py'
"""

import json
import tempfile
import unittest
from pathlib import Path

import altsource


class SemverTest(unittest.TestCase):
    def test_ordem(self):
        versions = ["1.0.10", "1.1.0", "1.1.0-beta.2", "1.1.0-beta.10", "1.0.9"]
        versions.sort(key=altsource.semver_key, reverse=True)
        self.assertEqual(
            versions, ["1.1.0", "1.1.0-beta.10", "1.1.0-beta.2", "1.0.10", "1.0.9"]
        )

    def test_fora_do_semver(self):
        with self.assertRaises(ValueError):
            altsource.semver_key("main")


class BuildTest(unittest.TestCase):
    def versions(self, source):
        (app,) = source["apps"]
        return [v["version"] for v in app["versions"]]

    def test_primeira_fonte(self):
        source = altsource.build(None, "v1.1.1", 9025826, "2026-12-29T00:00:00Z")
        (app,) = source["apps"]
        self.assertEqual(app["bundleIdentifier"], "dev.nunesvictor.brewdex")
        self.assertTrue(app["iconURL"].endswith("Icon-App-1024x1024@1x.png"))
        (version,) = app["versions"]
        self.assertEqual(version["version"], "1.1.1")
        self.assertEqual(version["size"], 9025826)
        self.assertEqual(version["minOSVersion"], "15.0")
        self.assertEqual(
            version["downloadURL"],
            "https://github.com/nunesvictor/brewdex/releases/download/"
            "v1.1.1/brewdex-v1.1.1-ios.ipa",
        )

    def test_a_mais_nova_primeiro_e_gerar_de_novo_nao_duplica(self):
        source = altsource.build(None, "v1.1.1", 1, "2026-12-29T00:00:00Z")
        source = altsource.build(source, "v1.2.0", 2, "2027-01-05T00:00:00Z")
        # O .ipa de uma tag antiga, gerado de novo: troca, não vai à frente.
        source = altsource.build(source, "v1.1.1", 3, "2027-01-06T00:00:00Z")
        self.assertEqual(self.versions(source), ["1.2.0", "1.1.1"])
        self.assertEqual(source["apps"][0]["versions"][1]["size"], 3)

    def test_guarda_as_dez_mais_novas(self):
        source = None
        for patch in range(12):
            source = altsource.build(source, f"v1.0.{patch}", 1, "2026-12-29T00:00:00Z")
        self.assertEqual(len(self.versions(source)), 10)
        self.assertEqual(self.versions(source)[0], "1.0.11")
        self.assertEqual(self.versions(source)[-1], "1.0.2")

    def test_linha_de_comando(self):
        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder) / "altsource.json"
            self.assertEqual(
                altsource.main(
                    ["--tag", "v1.1.1", "--size", "5", "--previous", str(out),
                     "--out", str(out), "--date", "2026-12-29T00:00:00Z"]
                ),
                0,
            )
            self.assertEqual(
                altsource.main(["--tag", "v1.2.0", "--size", "6",
                                "--previous", str(out), "--out", str(out)]),
                0,
            )
            source = json.loads(out.read_text(encoding="utf-8"))
            self.assertEqual(self.versions(source), ["1.2.0", "1.1.1"])
            self.assertEqual(altsource.main(["--tag", "main", "--size", "1",
                                             "--out", str(out)]), 1)


if __name__ == "__main__":
    unittest.main()
